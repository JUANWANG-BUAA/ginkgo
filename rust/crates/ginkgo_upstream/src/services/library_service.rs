//! booking.lib read-only use cases (API.md §5.2, §5.6).
//!
//! A rejected business token is rebuilt once. A gateway challenge on a read
//! uses the shared WebVPN recovery instead: the gateway did not reject the
//! library token. Failed refreshes retain the previous snapshot.
use super::{cache::now_shanghai, recovery::TrackedOwner, session_service::SchoolClient};
use crate::{
    adapters::library_http,
    auth::{session::RouteMode, CredentialVault},
    codecs::{
        library::{LibraryArea, LibraryBooking, LibrarySeat, LibrarySlot},
        library_qr::{self, ParsedQrInput},
    },
    foundation::{http::HttpTransport, school_time},
    AppError, ErrorCode,
};
use ginkgo_domain::{
    features::library::{
        match_booking_for_seat, pick_default_slot, LibraryQrKind, LibraryQrResolution,
    },
    ports::*,
};

const VENUES_KEY: &str = "venues";
const BOOKINGS_KEY: &str = "bookings";

pub use ginkgo_domain::ports::LibraryVenuesOutcome;

pub use ginkgo_domain::ports::LibraryBookingsOutcome;

pub use ginkgo_domain::ports::LibraryHistoryOutcome;

/// booking.lib answers 200 with its own login-expired message; that only means
/// the business token is stale, not that the school session is gone.
pub(crate) fn is_library_login_error(error: &AppError) -> bool {
    error.code == ErrorCode::SessionExpired && error.detail.as_deref() == Some("library_login")
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(crate) async fn library_token(&self) -> Result<String, AppError> {
        let cached = self.with_module_tokens(|tokens| tokens.library_token.clone());
        if let Some(token) = cached {
            return Ok(token);
        }
        let owner = TrackedOwner::capture(self)?;
        self.library_token_for(&owner).await
    }

    async fn library_token_for(&self, owner: &TrackedOwner) -> Result<String, AppError> {
        if let Some(token) =
            owner.with_module_tokens(self, |tokens| tokens.library_token.clone())?
        {
            return Ok(token);
        }
        // Match UBAA loginMutex: only one CAS exchange may build the token.
        let _login = self.modules.library_login_gate.lock().await;
        if let Some(token) =
            owner.with_module_tokens(self, |tokens| tokens.library_token.clone())?
        {
            return Ok(token);
        }
        let token = self.login_library(owner).await?;
        owner.with_module_tokens(self, |tokens| tokens.library_token = Some(token.clone()))?;
        Ok(token)
    }

    #[cfg(test)]
    fn invalidate_library_token(&self, rejected: &str) {
        self.with_module_tokens(|tokens| {
            // A late failure only invalidates the credential actually used by that
            // request. A peer may already have completed a successful recovery.
            if tokens.library_token.as_deref() == Some(rejected) {
                tokens.library_token = None;
            }
        });
    }

    fn invalidate_library_token_for(&self, owner: &TrackedOwner, rejected: &str) {
        let _ = owner.with_module_tokens(self, |tokens| {
            if tokens.library_token.as_deref() == Some(rejected) {
                tokens.library_token = None;
            }
        });
    }

    async fn login_library(&self, owner: &TrackedOwner) -> Result<String, AppError> {
        let attempt_gen = owner.generation();
        let first = match library_http::login(&self.session).await {
            Ok(token) => return Ok(token),
            Err(error) => error,
        };
        owner.check(self)?;
        let routed_cas_expired =
            is_library_login_error(&first) && self.session.route() == RouteMode::WebVpn;
        if is_library_login_error(&first) && !routed_cas_expired {
            self.recover_silent_login(owner, attempt_gen).await?;
            return library_http::login(&self.session).await;
        }
        if first.detail.as_deref() != Some("webvpn_login_required") && !routed_cas_expired {
            return Err(first);
        }
        self.ensure_webvpn_session().await?;
        owner.check(self)?;
        library_http::login(&self.session).await
    }

    /// Retry only a business read, and only once. A library rejection invalidates
    /// the token used (never a peer's replacement). A gateway challenge leaves
    /// that token alone and recovers the already-selected WebVPN route.
    async fn library_retry<R, F, Fut>(&self, owner: &TrackedOwner, call: F) -> Result<R, AppError>
    where
        F: Fn(String) -> Fut,
        Fut: std::future::Future<Output = Result<R, AppError>>,
    {
        let token = self.library_token_for(owner).await?;
        match call(token.clone()).await {
            Err(error) if is_library_login_error(&error) => {
                self.invalidate_library_token_for(owner, &token);
            }
            Err(error)
                if error.detail.as_deref() == Some("webvpn_login_required")
                    && self.session.route() == RouteMode::WebVpn =>
            {
                owner.check(self)?;
                self.ensure_webvpn_session().await?;
                owner.check(self)?;
            }
            other => return other,
        }
        call(self.library_token_for(owner).await?).await
    }

    async fn resolve_short_seat_code_with_recovery(
        &self,
        owner: &TrackedOwner,
        code: &str,
    ) -> Result<(String, String), AppError> {
        let attempt_gen = owner.generation();
        let first = match library_http::resolve_short_seat_code(&self.session, code).await {
            Ok(ids) => return Ok(ids),
            Err(error) => error,
        };
        owner.check(self)?;
        let routed_cas_expired =
            is_library_login_error(&first) && self.session.route() == RouteMode::WebVpn;
        if is_library_login_error(&first) && !routed_cas_expired {
            self.recover_silent_login(owner, attempt_gen).await?;
            return library_http::resolve_short_seat_code(&self.session, code).await;
        }
        if first.detail.as_deref() == Some("webvpn_login_required") || routed_cas_expired {
            self.ensure_webvpn_session().await?;
            owner.check(self)?;
            return library_http::resolve_short_seat_code(&self.session, code).await;
        }
        Err(first)
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibrarySource for SchoolClient<T, V> {
    async fn load_library_history(
        &self,
        page: i32,
        force_refresh: bool,
    ) -> Result<LibraryHistoryOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if page < 1 {
            return Err(AppError::invalid());
        }
        super::cache::read_with_snapshot_checked(
            &self.modules.snapshots.library_history,
            page,
            force_refresh,
            self.library_retry(&owner, |token| async move {
                library_http::history(&self.session, &token, page, 40).await
            }),
            || owner.check(self),
        )
        .await
    }

    async fn load_library_venues(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryVenuesOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let day = school_time::beijing_day(&now_shanghai())?.local_date;
        super::cache::read_with_snapshot_checked(
            &self.modules.snapshots.library_venues,
            VENUES_KEY.to_owned(),
            force_refresh,
            self.library_retry(&owner, |token| {
                let day = day.clone();
                async move { library_http::venues(&self.session, &token, &day).await }
            }),
            || owner.check(self),
        )
        .await
    }

    async fn load_library_areas(&self, library_id: &str) -> Result<Vec<LibraryArea>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if library_id.trim().is_empty() {
            return Err(AppError::invalid());
        }
        let day = school_time::beijing_day(&now_shanghai())?.local_date;
        let result = self
            .library_retry(&owner, |token| {
                let day = day.clone();
                async move { library_http::areas(&self.session, &token, library_id, &day).await }
            })
            .await;
        owner.check(self)?;
        result
    }

    async fn load_library_slots(&self, area_id: &str) -> Result<Vec<LibrarySlot>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if area_id.trim().is_empty() {
            return Err(AppError::invalid());
        }
        let result = self
            .library_retry(&owner, |token| async move {
                library_http::slots(&self.session, &token, area_id).await
            })
            .await;
        owner.check(self)?;
        result
    }

    async fn load_library_seats(
        &self,
        area_id: &str,
        slot_id: &str,
        day: &str,
        start: &str,
        end: &str,
    ) -> Result<Vec<LibrarySeat>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let slot = LibrarySlot {
            id: slot_id.trim().to_owned(),
            day: day.trim().to_owned(),
            start: start.trim().to_owned(),
            end: end.trim().to_owned(),
        };
        if area_id.trim().is_empty()
            || slot.id.is_empty()
            || slot.start.is_empty()
            || slot.end.is_empty()
            || chrono::NaiveDate::parse_from_str(&slot.day, "%Y-%m-%d").is_err()
        {
            return Err(AppError::invalid());
        }
        let result = self
            .library_retry(&owner, |token| {
                let slot = slot.clone();
                async move { library_http::seats(&self.session, &token, area_id, &slot).await }
            })
            .await;
        owner.check(self)?;
        result
    }

    async fn load_library_bookings(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryBookingsOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        super::cache::read_with_snapshot_checked(
            &self.modules.snapshots.library_bookings,
            BOOKINGS_KEY.to_owned(),
            force_refresh,
            self.library_retry(&owner, |token| async move {
                library_http::bookings(&self.session, &token).await
            }),
            || owner.check(self),
        )
        .await
    }

    async fn resolve_library_qr(&self, raw: &str) -> Result<LibraryQrResolution, AppError> {
        let (area_id, seat_id, owner) = match library_qr::parse_qr_input(raw) {
            ParsedQrInput::BookIsbn(isbn) => return Ok(LibraryQrResolution::isbn(isbn)),
            ParsedQrInput::Unsupported => return Ok(LibraryQrResolution::unsupported()),
            ParsedQrInput::ShortSeatCode(code) => {
                let owner = TrackedOwner::capture(self)?;
                let resolved = self
                    .resolve_short_seat_code_with_recovery(&owner, &code)
                    .await;
                owner.check(self)?;
                let (area_id, seat_id) = resolved?;
                (area_id, seat_id, owner)
            }
            ParsedQrInput::DirectSeat { area_id, seat_id } => {
                (area_id, seat_id, TrackedOwner::capture(self)?)
            }
        };

        let (map_result, bookings_result) = tokio::join!(
            self.library_retry(&owner, |token| {
                let area_id = area_id.clone();
                async move { library_http::area_map(&self.session, &token, &area_id).await }
            }),
            self.library_retry(&owner, |token| async move {
                library_http::bookings(&self.session, &token).await
            }),
        );
        owner.check(self)?;
        let bookings = bookings_result?;

        let now = chrono::DateTime::parse_from_rfc3339(&now_shanghai())
            .map(|dt| dt.naive_local())
            .map_err(|_| AppError::changed())?;
        let active_bookings: Vec<LibraryBooking> = bookings
            .into_iter()
            .filter(|booking| booking.active_at(now))
            .collect();
        let has_exact_booking = active_bookings.iter().any(|booking| {
            booking.seat_id.as_deref() == Some(seat_id.as_str())
                && booking
                    .area_id
                    .as_deref()
                    .is_none_or(|aid| aid == area_id.as_str())
        });
        let (area_name, slots) = match map_result {
            Ok(map) => map,
            Err(err)
                if has_exact_booking
                    && !matches!(
                        err.code,
                        crate::ErrorCode::SessionExpired | crate::ErrorCode::AccessPolicyDenied
                    ) =>
            {
                (None, Vec::new())
            }
            Err(err) => return Err(err),
        };
        let default_slot = pick_default_slot(&slots, now).cloned();
        let seat = if let Some(ref slot) = default_slot {
            let seats = self
                .library_retry(&owner, |token| {
                    let area_id = area_id.clone();
                    let slot = slot.clone();
                    async move { library_http::seats(&self.session, &token, &area_id, &slot).await }
                })
                .await;
            owner.check(self)?;
            match seats {
                Ok(items) => items.into_iter().find(|item| item.id == seat_id),
                Err(err)
                    if has_exact_booking
                        && !matches!(
                            err.code,
                            crate::ErrorCode::SessionExpired | crate::ErrorCode::AccessPolicyDenied
                        ) =>
                {
                    None
                }
                Err(err) => return Err(err),
            }
        } else {
            None
        };
        let matched_booking = match_booking_for_seat(
            &active_bookings,
            &area_id,
            area_name.as_deref(),
            &seat_id,
            seat.as_ref(),
            now,
        );
        let message = if matched_booking.is_some() {
            "已匹配当前座位预约"
        } else if slots.is_empty() {
            "该区域当前暂无可预约时段"
        } else if seat.as_ref().is_some_and(|item| item.available) {
            "该座位当前可预约"
        } else if seat.is_some() {
            "该座位当前不可预约"
        } else {
            "未在当前区域找到该座位信息"
        }
        .to_owned();

        Ok(LibraryQrResolution {
            kind: LibraryQrKind::LibrarySeat,
            isbn: None,
            area_id: Some(area_id),
            area_name,
            seat_id: Some(seat_id),
            seat,
            slots,
            default_slot_id: default_slot.map(|slot| slot.id),
            matched_booking,
            active_bookings,
            message,
        })
    }
}

#[cfg(test)]
mod token_recovery_tests {
    use super::*;
    use crate::{auth::session::Session, auth::vault::MemoryVault, test_support::MockTransport};

    #[tokio::test]
    async fn late_expiry_must_not_erase_a_token_already_replaced_by_another_read() {
        let transport = MockTransport::default();
        let service = SchoolClient::new(Session::new(transport.clone()), MemoryVault::default());
        // Two reads used old-token. The first has already recovered; the late
        // response from the second is only evidence against old-token.
        service.with_module_tokens(|tokens| {
            tokens.library_token = Some("synthetic-new-token".into());
        });
        service.invalidate_library_token("synthetic-old-token");
        let token = service.library_token().await.expect("reuse peer recovery");
        assert_eq!(token, "synthetic-new-token");
        assert_eq!(transport.request_count(), 0);
        service.invalidate_library_token("synthetic-new-token");
        assert!(service.with_module_tokens(|tokens| tokens.library_token.is_none()));
        // An earlier token cannot invalidate the absence of a token either.
        service.invalidate_library_token("synthetic-old-token");
        assert!(service.with_module_tokens(|tokens| tokens.library_token.is_none()));
    }

    #[tokio::test]
    async fn library_token_rejects_a_to_b_to_a_relogin_generation_change() {
        use crate::{
            auth::UserProfile,
            foundation::http::{HttpRequest, HttpResponse, TransportError},
        };
        use std::sync::Arc;

        struct PausingLibraryTransport {
            inner: MockTransport,
            entered: Arc<tokio::sync::Notify>,
            resume: Arc<tokio::sync::Notify>,
        }
        impl HttpTransport for PausingLibraryTransport {
            async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
                if request.url == library_http::LOGIN_USER {
                    self.entered.notify_one();
                    self.resume.notified().await;
                }
                self.inner.send(request).await
            }
        }

        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let service = SchoolClient::new(
            Session::new(PausingLibraryTransport {
                inner: MockTransport::with_responses(vec![
                    HttpResponse::new(302, library_http::LOGIN_START, "").with_header(
                        "Location",
                        "https://booking.lib.buaa.edu.cn/v4/login/cas?cas=tok",
                    ),
                    HttpResponse::new(
                        200,
                        library_http::LOGIN_USER,
                        r#"{"code":0,"data":{"member":{"token":"stale-gen-tok"}}}"#,
                    ),
                ]),
                entered: entered.clone(),
                resume: resume.clone(),
            }),
            MemoryVault::default(),
        );
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "User A".into(),
            },
        );
        let (result, ()) = tokio::join!(service.library_token(), async {
            entered.notified().await;
            service.set_authenticated(
                "sy2501002".into(),
                UserProfile {
                    school_id: "sy2501002".into(),
                    name: "User B".into(),
                },
            );
            service.set_authenticated(
                "sy2501001".into(),
                UserProfile {
                    school_id: "sy2501001".into(),
                    name: "User A".into(),
                },
            );
            resume.notify_one();
        });
        assert_eq!(
            result
                .expect_err("A->B->A generation drift must fail closed")
                .code,
            ErrorCode::SessionExpired
        );
        assert!(service.with_module_tokens(|tokens| tokens.library_token.is_none()));
    }
}
