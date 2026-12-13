//! CGYY writes (API §6B; Swift CgyyClient / UBAA LocalCgyyApi).
//! All POSTs are single-attempt. Captcha is completed manually, not bypassed.
mod booking_flow;
mod protocol;
mod safety;

use super::{session_service::AccountOwner, SchoolClient};
use crate::{auth::CredentialVault, foundation::http::HttpTransport, AppError};
use ginkgo_domain::{features::cgyy_booking::*, ports::CgyyMutationSource};
use std::time::Instant;

pub(crate) use safety::BookingSafety;

pub(crate) struct BookingContext {
    pub(super) id: String,
    pub(super) owner: AccountOwner,
    pub(super) booking: BookingRequest,
    /// Signed `reservationOrderJson` produced from the prepare-day response.
    pub(super) selections: String,
    /// Day `token` (order token) that the draft and captcha were built with.
    pub(super) reservation_token: String,
    /// Draft `weekStartDate` taken from the day response; empty means omit.
    pub(super) week_start: String,
    /// Draft trade number, kept only to compare the submit response.
    pub(super) trade_no: String,
    pub(super) captcha_token: String,
    pub(super) secret: String,
    pub(super) created: Instant,
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CgyyMutationSource for SchoolClient<T, V> {
    async fn execute_cgyy(&self, command: CgyyCommand) -> Result<CgyyActionResult, AppError> {
        // Defensive service single-flight; bridge already serializes writes globally.
        let _gate = self
            .modules
            .cgyy_mutation_gate
            .try_lock()
            .map_err(|_| AppError::invalid())?;
        let owner = self.account_owner()?;
        match command {
            CgyyCommand::Status => {
                return Ok(CgyyActionResult::message(
                    if self.booking_pending(&owner) {
                        "uncertain"
                    } else {
                        "ready"
                    },
                    "预约写入保护状态",
                ))
            }
            CgyyCommand::Review => return self.review_booking(&owner).await,
            CgyyCommand::Acknowledge { review_id } => {
                return self.acknowledge_booking(&owner, &review_id)
            }
            _ => {}
        }
        if self.booking_pending(&owner) && !matches!(command, CgyyCommand::Options { .. }) {
            return Ok(CgyyActionResult::message(
                "uncertain",
                "请先回查上次结果，并手动确认已核对",
            ));
        }
        let result = match command {
            CgyyCommand::Options { site_id, date } => {
                self.booking_options(&owner, site_id, &date).await
            }
            CgyyCommand::Prepare { booking } => self.prepare_booking(&owner, booking).await,
            CgyyCommand::Submit {
                challenge_id,
                x,
                width,
            } => self.submit_booking(&owner, &challenge_id, x, width).await,
            CgyyCommand::Cancel { order_id } => self.cancel_booking(&owner, order_id).await,
            // Statically unreachable today; a future CgyyCommand variant must fail
            // closed instead of aborting the FFI process.
            _ => Err(AppError::changed()),
        };
        // Parse/readback errors after dispatch still preserve pending and invalidate.
        self.check_account_owner(&owner)?;
        match result {
            Err(error) if self.booking_pending(&owner) => Ok(self.booking_failure(&owner, error)),
            result => result,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{session::Session, vault::MemoryVault, UserProfile},
        test_support::MockTransport,
        ErrorCode,
    };
    use protocol::{base_form, choices, encrypt, protocol_point};
    use serde_json::json;

    #[test]
    fn ecb_matches_apple_vector() {
        // AES-128-ECB + PKCS7, independently generated with OpenSSL.
        assert_eq!(
            encrypt("{\"x\":100,\"y\":5}", "1234567890123456").expect("fixture"),
            "Q9KXFiX1zm8xCJfXAD2a+A=="
        );
    }

    #[test]
    fn missing_or_occupied_cells_never_become_choices() {
        let mut value = json!({"code":200,"data":{"spaceTimeInfo":[{"id":1,"beginTime":"08:00","endTime":"09:00"}],"reservationDateSpaceInfo":{"2026-10-20":[{"id":1,"spaceName":"合成空间","1":{"reservationStatus":1}}]}}});
        assert_eq!(choices(&value, "2026-10-20").expect("fixture").len(), 1);
        value["data"]["reservationDateSpaceInfo"]["2026-10-20"][0]["1"]["takeUp"] = json!(true);
        assert!(choices(&value, "2026-10-20").expect("fixture").is_empty());
        assert!(choices(&value, "2026-10-21").is_err());
    }

    fn context(week_start: &str) -> BookingContext {
        BookingContext {
            id: "fixture".into(),
            owner: AccountOwner {
                account: "synthetic".into(),
                generation: 1,
            },
            booking: BookingRequest {
                site_id: 1,
                date: "2026-10-25".into(),
                space_id: 1,
                time_ids: vec![1],
                phone: "13800000000".into(),
                theme: "合成活动".into(),
                purpose_type: 1,
                joiner_num: 2,
                activity_content: "合成测试".into(),
                joiners: "合成人员".into(),
                philosophy: false,
                off_school: false,
            },
            selections: "[{\"spaceId\":1,\"timeId\":1,\"venueSpaceGroupId\":null}]".into(),
            reservation_token: "A".into(),
            week_start: week_start.into(),
            trade_no: String::new(),
            captcha_token: String::new(),
            secret: String::new(),
            created: Instant::now(),
        }
    }

    #[test]
    fn draft_form_omits_a_missing_week_start_instead_of_guessing() {
        let present = base_form(&context("2026-10-19"));
        assert_eq!(
            present.get("weekStartDate").map(String::as_str),
            Some("2026-10-19")
        );
        // The requested date is not a substitute for the day-advertised anchor.
        let missing = base_form(&context(""));
        assert!(!missing.contains_key("weekStartDate"));
        assert_eq!(
            missing.get("reservationDate").map(String::as_str),
            Some("2026-10-25")
        );
        assert_eq!(missing.get("token").map(String::as_str), Some("A"));
    }

    #[test]
    fn captcha_coordinates_are_normalised_to_the_protocol_range() {
        // Official: x = 310 * offset / width, fractional results allowed.
        assert_eq!(protocol_point(165.0, Some(330.0)).expect("half"), "155");
        assert_eq!(protocol_point(100.0, Some(320.0)).expect("scaled"), "96.88");
        // Already normalised values pass through unchanged.
        assert_eq!(protocol_point(155.0, None).expect("protocol"), "155");
        // Out-of-range, zero and non-finite inputs never reach the wire.
        for (offset, width) in [
            (0.0, None),
            (-1.0, None),
            (1.0, Some(0.0)),
            (1.0, Some(-330.0)),
            (f64::NAN, None),
            (f64::INFINITY, None),
            (1000.0, Some(1.0)),
            (310.1, None),
        ] {
            assert!(protocol_point(offset, width).is_err(), "{offset}/{width:?}");
        }
    }

    #[tokio::test]
    async fn stale_owner_never_clears_new_account_snapshots_or_takes_new_account_booking_context() {
        let service = SchoolClient::new(
            Session::new(MockTransport::default()),
            MemoryVault::default(),
        );
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "User A".into(),
            },
        );
        let stale_owner = service.account_owner().expect("owner A");

        service.set_authenticated(
            "sy2501002".into(),
            UserProfile {
                school_id: "sy2501002".into(),
                name: "User B".into(),
            },
        );
        let owner_b = service.account_owner().expect("owner B");
        service.modules.snapshots.cgyy.lock().insert(
            "orders:0:".into(),
            ginkgo_domain::ports::CgyyData::Orders(vec![]),
        );
        let mut ctx_b = context("2026-10-19");
        ctx_b.owner = owner_b.clone();
        ctx_b.id = "challenge-b".into();
        service
            .with_owner_module_tokens(&owner_b, |tokens| tokens.cgyy_booking = Some(ctx_b))
            .expect("seed B context");

        // Stale owner booking_failure must NOT clear User B's snapshot or booking context.
        let _ = service.booking_failure(&stale_owner, AppError::unavailable());
        assert!(
            service
                .modules
                .snapshots
                .cgyy
                .lock()
                .any(&"orders:0:".to_owned())
                .is_some(),
            "stale owner booking_failure must not wipe User B's CGYY snapshot"
        );
        assert!(
            service
                .with_owner_module_tokens(&owner_b, |tokens| tokens.cgyy_booking.is_some())
                .unwrap(),
            "stale owner booking_failure must not wipe User B's booking context"
        );

        // Stale owner submit_booking must fail closed WITHOUT taking User B's booking context.
        let err = match service
            .submit_booking(&stale_owner, "challenge-b", 100.0, None)
            .await
        {
            Err(err) => err,
            Ok(_) => panic!("stale owner submit must fail closed"),
        };
        assert_eq!(err.code, ErrorCode::SessionExpired);
        assert!(
            service
                .with_owner_module_tokens(&owner_b, |tokens| tokens.cgyy_booking.is_some())
                .unwrap(),
            "stale owner submit_booking must not take User B's booking context"
        );
    }
}
