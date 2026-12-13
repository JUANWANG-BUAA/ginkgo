//! CGYY booking options, prepare, captcha submit, and cancel workflows.
use super::{
    protocol::{
        base_form, choices, data, encrypt, fallback_purposes, number, protocol_point, purposes,
        selections, text, trade_matches, validate,
    },
    BookingContext,
};
use crate::{
    adapters::cgyy_http,
    auth::CredentialVault,
    foundation::http::HttpTransport,
    services::{session_service::AccountOwner, SchoolClient},
    AppError, ErrorCode,
};
use ginkgo_domain::features::cgyy_booking::*;
use std::{
    collections::BTreeMap,
    time::{Duration, Instant},
};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(super) async fn booking_options(
        &self,
        owner: &AccountOwner,
        site_id: i64,
        date: &str,
    ) -> Result<CgyyActionResult, AppError> {
        if site_id <= 0 || chrono::NaiveDate::parse_from_str(date, "%Y-%m-%d").is_err() {
            return Err(AppError::invalid());
        }
        let (day, token) = self.load_booking_read(owner, "day", site_id, date).await?;
        let codes = cgyy_http::business(&self.session, "/api/codes", BTreeMap::new(), &token).await;
        self.check_account_owner(owner)?;
        let (purposes, uses_fallback_purposes) = match codes {
            Ok(codes) => match data(&codes) {
                Ok(data) => {
                    let purposes = purposes(data);
                    if purposes.is_empty() {
                        (fallback_purposes(), true)
                    } else {
                        (purposes, false)
                    }
                }
                Err(_) => (fallback_purposes(), true),
            },
            Err(error)
                if matches!(
                    error.code,
                    ErrorCode::SessionExpired
                        | ErrorCode::CaptchaRequired
                        | ErrorCode::InvalidCredentials
                ) =>
            {
                return Err(error);
            }
            Err(_) => (fallback_purposes(), true),
        };
        let mut result = CgyyActionResult::message("options", "请填写用途并选择空闲时段");
        result.options = Some(BookingOptions {
            choices: choices(&day, date)?,
            purposes,
            uses_fallback_purposes,
        });
        Ok(result)
    }

    pub(super) async fn prepare_booking(
        &self,
        owner: &AccountOwner,
        booking: BookingRequest,
    ) -> Result<CgyyActionResult, AppError> {
        validate(&booking)?;
        let token = self.cgyy_token(false).await?;
        self.check_account_owner(owner)?;
        let day = cgyy_http::load(
            &self.session,
            "day",
            booking.site_id,
            &booking.date,
            Some(&token),
        )
        .await?;
        let selected = selections(&day, &booking)?;
        let reservation_token = text(&data(&day)?["token"])
            .ok_or_else(AppError::changed)?
            .to_owned();
        let week_start = crate::codecs::cgyy::week_start(&day).unwrap_or_default();
        self.check_account_owner(owner)?;
        let mut context = BookingContext {
            owner: owner.clone(),
            id: format!("{:032x}", rand::random::<u128>()),
            booking,
            selections: selected,
            reservation_token,
            week_start,
            trade_no: String::new(),
            captcha_token: String::new(),
            secret: String::new(),
            created: Instant::now(),
        };
        // Before the first POST, require review on interruption/unknown result.
        self.set_booking_pending(owner, true)?;
        let draft = cgyy_http::business(
            &self.session,
            "/api/reservation/order/info",
            base_form(&context),
            &token,
        )
        .await;
        let draft = match draft {
            Ok(draft) => draft,
            Err(error) => return Ok(self.booking_failure(owner, error)),
        };
        // The draft response is consumed rather than discarded: its trade
        // number is kept for the submit comparison. Its own `token` must not
        // replace the day order token, which is what the captcha chain binds.
        context.trade_no = text(&data(&draft)?["tradeNo"])
            .unwrap_or_default()
            .to_owned();
        self.check_account_owner(owner)?;
        let timestamp =
            chrono::DateTime::parse_from_rfc3339(&crate::services::cache::now_shanghai())
                .map_err(|_| AppError::unavailable())?
                .timestamp_millis()
                .to_string();
        let captcha = cgyy_http::business(
            &self.session,
            "/api/captcha/get",
            BTreeMap::from([
                ("captchaType".into(), "blockPuzzle".into()),
                ("clientUid".into(), format!("slider-{timestamp}")),
                ("ts".into(), timestamp),
            ]),
            &token,
        )
        .await?;
        let root = data(&captcha)?;
        if root["success"] != true {
            return Err(AppError::new(ErrorCode::CaptchaRequired));
        }
        let rep = &root["repData"];
        context.captcha_token = text(&rep["token"]).ok_or_else(AppError::changed)?.into();
        context.secret = text(&rep["secretKey"])
            .filter(|key| [16, 24, 32].contains(&key.len()))
            .ok_or_else(AppError::changed)?
            .into();
        let challenge = BookingChallenge {
            id: context.id.clone(),
            background: text(&rep["originalImageBase64"])
                .ok_or_else(AppError::changed)?
                .into(),
            jigsaw: text(&rep["jigsawImageBase64"])
                .ok_or_else(AppError::changed)?
                .into(),
        };
        self.with_owner_module_tokens(owner, |tokens| {
            tokens.cgyy_booking = Some(context);
        })?;
        self.set_booking_pending(owner, false)?;
        let mut result = CgyyActionResult::message("challenge", "请手动拖动拼图完成学校验证");
        result.challenge = Some(challenge);
        Ok(result)
    }

    pub(super) async fn submit_booking(
        &self,
        owner: &AccountOwner,
        id: &str,
        x: f64,
        width: Option<f64>,
    ) -> Result<CgyyActionResult, AppError> {
        // Verify owner atomically BEFORE consuming `cgyy_booking`, so a stale
        // caller can never steal or erase another account's pending challenge.
        let context = self
            .with_owner_module_tokens(owner, |tokens| {
                if tokens.cgyy_booking.as_ref().is_some_and(|ctx| {
                    ctx.owner.account == owner.account && ctx.owner.generation == owner.generation
                }) {
                    tokens.cgyy_booking.take()
                } else {
                    None
                }
            })?
            .ok_or_else(AppError::invalid)?;
        if context.id != id || context.created.elapsed() > Duration::from_secs(120) {
            return Err(AppError::invalid());
        }
        // The upstream coordinate is `310 * offset / width`, never raw device
        // pixels. `width` absent means the caller already normalised.
        let x = protocol_point(x, width)?;
        let token = self.cgyy_token(false).await?;
        let point = format!("{{\"x\":{x},\"y\":5}}");
        self.set_booking_pending(owner, true)?;
        let checked = cgyy_http::business(
            &self.session,
            "/api/captcha/check",
            BTreeMap::from([
                ("pointJson".into(), encrypt(&point, &context.secret)?),
                ("token".into(), context.captcha_token.clone()),
            ]),
            &token,
        )
        .await;
        let checked = match checked {
            Ok(v) => v,
            Err(e) => return Ok(self.booking_failure(owner, e)),
        };
        self.check_account_owner(owner)?;
        if data(&checked)?["success"] == false {
            self.set_booking_pending(owner, false)?;
            return Ok(CgyyActionResult::message(
                "rejected",
                "拼图验证未通过，请返回后重新准备；未提交预约",
            ));
        }
        if data(&checked)?["success"] != true {
            return Ok(self.booking_failure(owner, AppError::changed()));
        }
        let latest = cgyy_http::load(
            &self.session,
            "day",
            context.booking.site_id,
            &context.booking.date,
            Some(&token),
        )
        .await?;
        self.check_account_owner(owner)?;
        let selected = match selections(&latest, &context.booking) {
            Ok(selected) => selected,
            Err(error) if error.code == ErrorCode::BusinessRejected => String::new(),
            Err(error) => return Ok(self.booking_failure(owner, error)),
        };
        if selected != context.selections {
            self.set_booking_pending(owner, false)?;
            return Ok(CgyyActionResult::message(
                "notSubmitted",
                "所选空档已变化，请重新选择；未提交预约",
            ));
        }
        // The re-check is kept, but a rotated day order token means the draft,
        // captcha and this read no longer share one chain. Submitting with the
        // old token would be a doomed write and swapping it silently would be
        // unverified, so stop before any POST.
        if text(&data(&latest)?["token"]).is_some_and(|t| t != context.reservation_token) {
            self.set_booking_pending(owner, false)?;
            return Ok(CgyyActionResult::message(
                "notSubmitted",
                "学校已刷新本次预约令牌，请返回后重新准备；未提交预约",
            ));
        }
        let mut form = base_form(&context);
        let b = &context.booking;
        form.extend(BTreeMap::from([
            ("phone".into(), b.phone.clone()),
            ("theme".into(), b.theme.clone()),
            ("purposeType".into(), b.purpose_type.to_string()),
            ("joinerNum".into(), b.joiner_num.to_string()),
            ("activityContent".into(), b.activity_content.clone()),
            ("joiners".into(), b.joiners.clone()),
            (
                "isPhilosophySocialSciences".into(),
                if b.philosophy { "1" } else { "0" }.into(),
            ),
            (
                "isOffSchoolJoiner".into(),
                if b.off_school { "1" } else { "0" }.into(),
            ),
            (
                "captchaVerification".into(),
                encrypt(
                    &format!("{}---{point}", context.captcha_token),
                    &context.secret,
                )?,
            ),
        ]));
        self.set_booking_pending(owner, true)?;
        let response =
            match cgyy_http::business(&self.session, "/api/reservation/order/submit", form, &token)
                .await
            {
                Ok(response) => response,
                Err(error) => return Ok(self.booking_failure(owner, error)),
            };
        self.clear_cgyy_snapshots_for_owner(owner)?;
        let body = data(&response)?;
        let order_id = number(&body["orderInfo"]["id"]);
        let response_trade = text(&body["tradeNo"])
            .or_else(|| text(&body["orderInfo"]["tradeNo"]))
            .unwrap_or_default();
        let readback = cgyy_http::load(&self.session, "orders", 0, "", Some(&token)).await;
        // Identity is checked on the visible row, not inferred from a response id
        // alone: the row must carry the requested reservation date and, when the
        // draft or the response names a trade number, the same one.
        if let (Some(id), Ok(readback)) = (order_id, readback) {
            self.check_account_owner(owner)?;
            let root = data(&readback)?;
            let matched = root["content"]
                .as_array()
                .or_else(|| root["list"].as_array())
                .is_some_and(|rows| {
                    rows.iter().any(|row| {
                        number(&row["id"]) == Some(id)
                            && text(&row["reservationDate"]) == Some(context.booking.date.as_str())
                            && trade_matches(&context.trade_no, response_trade, row)
                    })
                });
            if matched {
                self.set_booking_pending(owner, false)?;
                return Ok(CgyyActionResult::message(
                    "accepted",
                    "已查回本次预约记录，请在我的预约查看审批状态",
                ));
            }
        }
        Ok(CgyyActionResult::message(
            "uncertain",
            "学校已受理，请到我的预约核对，确认前暂停再次提交",
        ))
    }

    pub(super) async fn cancel_booking(
        &self,
        owner: &AccountOwner,
        order_id: i64,
    ) -> Result<CgyyActionResult, AppError> {
        if order_id <= 0 {
            return Err(AppError::invalid());
        }
        let token = self.cgyy_token(false).await?;
        self.check_account_owner(owner)?;
        let value = cgyy_http::load(&self.session, "orders", 0, "", Some(&token)).await?;
        let rows = data(&value)?["content"]
            .as_array()
            .or_else(|| data(&value).ok()?["list"].as_array())
            .ok_or_else(AppError::changed)?;
        let row = rows
            .iter()
            .find(|r| number(&r["id"]) == Some(order_id))
            .ok_or_else(AppError::invalid)?;
        let start = text(&row["reservationStartDate"]);
        let now = chrono::DateTime::parse_from_rfc3339(&crate::services::cache::now_shanghai())
            .map_err(|_| AppError::unavailable())?
            .naive_local();
        if !ginkgo_domain::features::cgyy::can_cancel_order(
            number(&row["orderStatus"]),
            number(&row["checkStatus"]),
            start,
            now,
        ) {
            return Ok(CgyyActionResult::message(
                "notSubmitted",
                "当前订单不可取消或已进入开始前 4 小时，未发送请求",
            ));
        }
        self.set_booking_pending(owner, true)?;
        if let Err(error) = cgyy_http::business(
            &self.session,
            &format!("/api/orders/new/cancel/{order_id}"),
            BTreeMap::new(),
            &token,
        )
        .await
        {
            return Ok(self.booking_failure(owner, error));
        }
        self.clear_cgyy_snapshots_for_owner(owner)?;
        if let Ok(value) = cgyy_http::load(&self.session, "orders", 0, "", Some(&token)).await {
            self.check_account_owner(owner)?;
            let root = data(&value)?;
            if root["content"]
                .as_array()
                .or_else(|| root["list"].as_array())
                .is_some_and(|rows| {
                    rows.iter().any(|r| {
                        number(&r["id"]) == Some(order_id) && number(&r["orderStatus"]) == Some(2)
                    })
                })
            {
                self.set_booking_pending(owner, false)?;
                return Ok(CgyyActionResult::message("accepted", "已查回取消状态"));
            }
        }
        Ok(CgyyActionResult::message(
            "uncertain",
            "取消结果待核实，请在我的预约回查，勿重复提交",
        ))
    }
}
