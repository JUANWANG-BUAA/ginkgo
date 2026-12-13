//! Shared account-owner generation tracking and auth-recovery orchestration
//! across authenticated business services.
use super::{
    cache::{read_with_snapshot_checked, SnapshotCache},
    module_state::ModuleTokens,
    session_service::{AccountOwner, SchoolClient},
};
use crate::{
    auth::CredentialVault,
    foundation::{http::HttpTransport, mutex::Mutex},
    AppError, ErrorCode,
};
use ginkgo_domain::ports::ReadSnapshot;
use std::{
    future::Future,
    sync::atomic::{AtomicU64, Ordering},
};

/// Generation-aware account ownership guard that tolerates an authorized
/// in-flight `silent_login()` generation increment (`+1`) for the same account
/// while failing closed on sign-out, account switch, or `A -> B -> A` re-login.
pub(crate) struct TrackedOwner {
    account: String,
    generation: AtomicU64,
}

impl TrackedOwner {
    pub(crate) fn capture<T: HttpTransport + Send + Sync, V: CredentialVault>(
        client: &SchoolClient<T, V>,
    ) -> Result<Self, AppError> {
        let owner = client.account_owner()?;
        Ok(Self {
            account: owner.account,
            generation: AtomicU64::new(owner.generation),
        })
    }

    pub(crate) fn account(&self) -> &str {
        &self.account
    }

    pub(crate) fn generation(&self) -> u64 {
        self.generation.load(Ordering::Acquire)
    }

    pub(crate) fn current(&self) -> AccountOwner {
        AccountOwner {
            account: self.account.clone(),
            generation: self.generation(),
        }
    }

    pub(crate) fn check<T: HttpTransport + Send + Sync, V: CredentialVault>(
        &self,
        client: &SchoolClient<T, V>,
    ) -> Result<(), AppError> {
        client.check_account_owner(&self.current())
    }

    pub(crate) fn with_module_tokens<T: HttpTransport + Send + Sync, V: CredentialVault, R>(
        &self,
        client: &SchoolClient<T, V>,
        f: impl FnOnce(&mut ModuleTokens) -> R,
    ) -> Result<R, AppError> {
        client.with_owner_module_tokens(&self.current(), f)
    }

    /// Advance expected generation by one after a successful `silent_login()`.
    /// Rejects sign-out, account switch, or multi-step re-authentication.
    pub(crate) fn advance_after_silent_login<T: HttpTransport + Send + Sync, V: CredentialVault>(
        &self,
        client: &SchoolClient<T, V>,
    ) -> Result<(), AppError> {
        let next_gen = self.generation().wrapping_add(1);
        let next = AccountOwner {
            account: self.account.clone(),
            generation: next_gen,
        };
        client.check_account_owner(&next)?;
        self.generation.store(next_gen, Ordering::Release);
        Ok(())
    }
}

/// Controls which authentication errors trigger automatic recovery.
#[derive(Clone, Copy)]
pub(crate) struct RecoveryPolicy {
    /// Retry after `ensure_webvpn_session()` on `detail == "webvpn_login_required"`.
    pub webvpn: bool,
    /// Retry after `silent_login()` on `ErrorCode::SessionExpired`.
    pub session_expired: bool,
    /// When true, only `detail.is_none()` `SessionExpired` triggers `silent_login()`.
    pub require_bare_session_expired: bool,
}

impl RecoveryPolicy {
    /// Recover on `webvpn_login_required` or bare `SessionExpired` (no detail tag).
    pub(crate) const WEBVPN_AND_BARE_SESSION: Self = Self {
        webvpn: true,
        session_expired: true,
        require_bare_session_expired: true,
    };

    /// Recover on `webvpn_login_required` or any `SessionExpired`.
    pub(crate) const WEBVPN_AND_ANY_SESSION: Self = Self {
        webvpn: true,
        session_expired: true,
        require_bare_session_expired: false,
    };

    /// Recover on any `SessionExpired` via `silent_login()`.
    pub(crate) const SESSION_ONLY: Self = Self {
        webvpn: false,
        session_expired: true,
        require_bare_session_expired: false,
    };

    /// Recover on `webvpn_login_required` only (explicit private reads).
    pub(crate) const WEBVPN_ONLY: Self = Self {
        webvpn: true,
        session_expired: false,
        require_bare_session_expired: true,
    };
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    /// Run `op` with owner checks and at most one authentication recovery retry
    /// governed by `policy`.
    pub(crate) async fn run_with_recovery<R, F, Fut>(
        &self,
        owner: &TrackedOwner,
        policy: RecoveryPolicy,
        mut op: F,
    ) -> Result<R, AppError>
    where
        F: FnMut() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        match op().await {
            Err(err) if policy.webvpn && err.detail.as_deref() == Some("webvpn_login_required") => {
                owner.check(self)?;
                self.ensure_webvpn_session().await?;
                owner.check(self)?;
                op().await
            }
            Err(err)
                if policy.session_expired
                    && err.code == ErrorCode::SessionExpired
                    && (!policy.require_bare_session_expired || err.detail.is_none()) =>
            {
                owner.check(self)?;
                self.silent_login().await?;
                owner.advance_after_silent_login(self)?;
                op().await
            }
            other => other,
        }
    }

    /// Cached snapshot read with owner generation guard and auth recovery.
    pub(crate) async fn read_snapshot_with_recovery<K, R, F, Fut>(
        &self,
        cache: &Mutex<SnapshotCache<K, R>>,
        key: K,
        force: bool,
        owner: &TrackedOwner,
        policy: RecoveryPolicy,
        op: F,
    ) -> Result<ReadSnapshot<R>, AppError>
    where
        K: Ord + Clone + Send + Sync,
        R: Clone + Send + Sync,
        F: FnMut() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        read_with_snapshot_checked(
            cache,
            key,
            force,
            self.run_with_recovery(owner, policy, op),
            || owner.check(self),
        )
        .await
    }
}
