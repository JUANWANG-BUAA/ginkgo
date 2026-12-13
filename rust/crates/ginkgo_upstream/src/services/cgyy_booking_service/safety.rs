//! In-memory pending/review/acknowledgement safety state for CGYY mutations.
use super::super::{session_service::AccountOwner, SchoolClient};
use crate::{
    adapters::cgyy_http, auth::CredentialVault, foundation::http::HttpTransport, AppError,
    ErrorCode,
};
use ginkgo_domain::features::cgyy_booking::{BookingReview, CgyyActionResult};
use serde_json::Value;
use std::time::{Duration, Instant};

const REVIEW_TTL: Duration = Duration::from_secs(120);

#[derive(Default)]
pub(crate) struct BookingSafety {
    pub(crate) pending: bool,
    pub(crate) review: Option<ReviewCredential>,
}

pub(crate) struct ReviewCredential {
    pub(crate) id: String,
    pub(crate) created: Instant,
    generation: u64,
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(super) fn booking_pending(&self, owner: &AccountOwner) -> bool {
        self.modules
            .cgyy_safety
            .lock()
            .get(&owner.account)
            .is_some_and(|s| s.pending)
    }

    /// Atomically verify `owner` under Level 2 (`identity`) before clearing
    /// Level 3 (`snapshots.cgyy`).
    pub(super) fn clear_cgyy_snapshots_for_owner(
        &self,
        owner: &AccountOwner,
    ) -> Result<(), AppError> {
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|u| u.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        self.modules.snapshots.cgyy.lock().clear();
        Ok(())
    }

    pub(super) fn set_booking_pending(
        &self,
        owner: &AccountOwner,
        pending: bool,
    ) -> Result<(), AppError> {
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|u| u.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        let mut safety = self.modules.cgyy_safety.lock();
        let state = safety.entry(owner.account.clone()).or_default();
        state.pending = pending;
        state.review = None;
        // Invalidate before dispatch too: cancellation/drop cannot retain stale snapshots.
        if pending {
            self.modules.snapshots.cgyy.lock().clear();
        }
        Ok(())
    }

    pub(super) fn booking_failure(
        &self,
        owner: &AccountOwner,
        error: AppError,
    ) -> CgyyActionResult {
        // No verified upstream rejection codes exist in §6B. Never turn a generic
        // BusinessRejected, authentication error, 5xx or parse error into unlock.
        // Only invalidate snapshots/tokens when `owner` is still the active identity.
        if self.clear_cgyy_snapshots_for_owner(owner).is_ok() {
            let _ = self.with_owner_module_tokens(owner, |tokens| {
                tokens.cgyy_booking = None;
                if error.code == ErrorCode::SessionExpired {
                    tokens.cgyy_token = None;
                }
            });
        }
        CgyyActionResult::message("uncertain", "结果待核实，请先回查我的预约，勿重复提交")
    }

    // Only explicit reads use this uncached path. Mutation prechecks and POSTs
    // deliberately retain their single-attempt policy.
    pub(crate) async fn load_booking_read(
        &self,
        owner: &AccountOwner,
        kind: &str,
        site: i64,
        date: &str,
    ) -> Result<(Value, String), AppError> {
        if !matches!(kind, "orders" | "day" | "order" | "lockCode") {
            return Err(AppError::invalid());
        }
        for renew in [false, true] {
            self.check_account_owner(owner)?;
            let token = self.cgyy_token(renew).await;
            self.check_account_owner(owner)?;
            let token = token?;
            let result = cgyy_http::load(&self.session, kind, site, date, Some(&token)).await;
            self.check_account_owner(owner)?;
            if result
                .as_ref()
                .is_err_and(|error| error.code == ErrorCode::SessionExpired)
            {
                // An old account's late 401 must not invalidate the new token.
                self.with_owner_module_tokens(owner, |tokens| {
                    if tokens.cgyy_token.as_deref() == Some(token.as_str()) {
                        tokens.cgyy_token = None;
                    }
                })?;
                if !renew {
                    continue;
                }
            }
            return result.map(|value| (value, token));
        }
        // The second pass always returns above; a loop exit would be protocol
        // drift and must fail closed rather than abort the FFI process.
        Err(AppError::changed())
    }

    pub(super) async fn review_booking(
        &self,
        owner: &AccountOwner,
    ) -> Result<CgyyActionResult, AppError> {
        self.check_account_owner(owner)?;
        self.modules
            .cgyy_safety
            .lock()
            .entry(owner.account.clone())
            .or_default()
            .review = None;
        // Bypass snapshots: failed refresh/fallback must never mint an acknowledgement.
        let (value, _) = self.load_booking_read(owner, "orders", 0, "").await?;
        let orders = crate::codecs::cgyy::orders(&value)?;
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|u| u.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        let id = format!("{:032x}", rand::random::<u128>());
        self.modules
            .cgyy_safety
            .lock()
            .entry(owner.account.clone())
            .or_default()
            .review = Some(ReviewCredential {
            id: id.clone(),
            created: Instant::now(),
            generation: owner.generation,
        });
        let mut result = CgyyActionResult::message(
            "reviewRequired",
            "请核对以下最近的有界分页预约（最多 20 条）；列表未覆盖全部历史，请必要时到学校页面核实",
        );
        result.review = Some(BookingReview { id, orders });
        Ok(result)
    }

    pub(super) fn acknowledge_booking(
        &self,
        owner: &AccountOwner,
        id: &str,
    ) -> Result<CgyyActionResult, AppError> {
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|u| u.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        let mut safety = self.modules.cgyy_safety.lock();
        let state = safety.entry(owner.account.clone()).or_default();
        if !state.review.as_ref().is_some_and(|r| {
            r.id == id && r.generation == owner.generation && r.created.elapsed() < REVIEW_TTL
        }) {
            return Err(AppError::invalid());
        }
        state.review = None;
        state.pending = false;
        Ok(CgyyActionResult::message(
            "reviewed",
            "已确认核对；请勿重复预约",
        ))
    }
}
