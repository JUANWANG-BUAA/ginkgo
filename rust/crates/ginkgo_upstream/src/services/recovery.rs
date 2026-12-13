//! Shared account-owner generation tracking and auth-recovery orchestration
//! across authenticated business services.
use super::{
    cache::{read_with_snapshot_checked, SnapshotCache},
    module_state::{ModuleRuntimeState, ModuleTokens},
    session_service::{Identity, SchoolClient},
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

/// Generation-aware account ownership guard that tolerates authorized
/// same-session `silent_login()` generation chains recorded in the non-frozen
/// ledger while failing closed on sign-out, account switch, or `A -> B -> A` re-login.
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

    /// Reconcile against an already-locked `Identity` (strict Level 2 -> Level 3 order).
    /// Returns `Ok(true)` if `self.generation` advanced along an unbroken
    /// `silent_login()` chain, `Ok(false)` if unchanged, or `Err(SessionExpired)`
    /// if signed out, switched account, or drifted without a recorded silent-login chain.
    pub(crate) fn reconcile_locked(
        &self,
        identity: &Identity,
        modules: &ModuleRuntimeState,
    ) -> Result<bool, AppError> {
        let current = identity
            .authenticated
            .as_ref()
            .ok_or_else(AppError::session_expired)?;
        if current.account != self.account {
            return Err(AppError::session_expired());
        }
        let expected = self.generation();
        if identity.generation == expected {
            return Ok(false);
        }
        if !modules.is_silent_login_chain_with_identity(
            &self.account,
            expected,
            identity.generation,
            identity.active_route,
            identity.persisted_started_at_ms,
        ) {
            return Err(AppError::session_expired());
        }
        self.generation
            .store(identity.generation, Ordering::Release);
        Ok(true)
    }

    pub(crate) fn reconcile<T: HttpTransport + Send + Sync, V: CredentialVault>(
        &self,
        client: &SchoolClient<T, V>,
    ) -> Result<bool, AppError> {
        let identity = client.identity.lock();
        self.reconcile_locked(&identity, &client.modules)
    }

    pub(crate) fn check<T: HttpTransport + Send + Sync, V: CredentialVault>(
        &self,
        client: &SchoolClient<T, V>,
    ) -> Result<(), AppError> {
        self.reconcile(client).map(|_| ())
    }

    pub(crate) fn with_module_tokens<T: HttpTransport + Send + Sync, V: CredentialVault, R>(
        &self,
        client: &SchoolClient<T, V>,
        f: impl FnOnce(&mut ModuleTokens) -> R,
    ) -> Result<R, AppError> {
        let identity = client.identity.lock();
        self.reconcile_locked(&identity, &client.modules)?;
        let mut scoped = client.modules.tokens.lock();
        Ok(f(
            scoped.for_scope(identity.generation, identity.active_route)
        ))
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
    /// Recover an expired CAS session for `owner`, serializing concurrent
    /// recoveries so at most one `silent_login()` runs per generation and
    /// recording the `(account, from_gen, to_gen)` transition in the non-frozen
    /// silent-login ledger.
    ///
    /// If a concurrent sibling read has already completed `silent_login()`
    /// along an unbroken chain from `attempt_gen` to the active generation,
    /// reconciles `owner` without re-invoking `silent_login()` (which would
    /// otherwise observe the refreshed UC session and fail with
    /// `ModuleAuthRequired`).
    pub(crate) async fn recover_silent_login(
        &self,
        owner: &TrackedOwner,
        attempt_gen: u64,
    ) -> Result<(), AppError> {
        owner.reconcile(self)?;
        if owner.generation() != attempt_gen {
            return Ok(());
        }
        let _gate = self.modules.silent_login_gate.lock().await;
        owner.reconcile(self)?;
        if owner.generation() != attempt_gen {
            return Ok(());
        }
        let (before_gen, active_route, started_at_ms) = {
            let identity = self.identity.lock();
            let current = identity
                .authenticated
                .as_ref()
                .ok_or_else(AppError::session_expired)?;
            if current.account != owner.account() || identity.generation != attempt_gen {
                return Err(AppError::session_expired());
            }
            (
                identity.generation,
                identity.active_route,
                identity.persisted_started_at_ms,
            )
        };
        let in_flight = self.modules.begin_in_flight_silent_login(
            owner.account(),
            before_gen,
            active_route,
            started_at_ms,
        );
        self.silent_login().await?;
        let next_gen = before_gen.wrapping_add(1);
        let identity = self.identity.lock();
        let current = identity
            .authenticated
            .as_ref()
            .ok_or_else(AppError::session_expired)?;
        if current.account != owner.account()
            || identity.generation != next_gen
            || identity.active_route != active_route
            || identity.persisted_started_at_ms != started_at_ms
        {
            return Err(AppError::session_expired());
        }
        in_flight.commit(owner.account(), before_gen, next_gen);
        owner.generation.store(next_gen, Ordering::Release);
        Ok(())
    }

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
        let attempt_gen = owner.generation();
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
                self.recover_silent_login(owner, attempt_gen).await?;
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

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{
            session::Session, vault::MemoryVault, Credentials, UserProfile, LOGIN_URL,
            UC_ACTIVATION_URL, UC_STATUS_URL,
        },
        foundation::http::{HttpMethod, HttpResponse},
        test_support::MockTransport,
    };
    use ginkgo_domain::ports::SessionSource;
    use std::sync::{
        atomic::{AtomicUsize, Ordering},
        Arc,
    };

    const FORM_PAGE: &str = r#"<html><form action="/login" method="post"><input type="hidden" name="execution" value="e1s1" /></form></html>"#;

    fn silent_login_responses(account: &str, name: &str) -> Vec<HttpResponse> {
        vec![
            HttpResponse::new(200, UC_STATUS_URL, r#"{"code":10600,"data":null}"#),
            HttpResponse::new(200, LOGIN_URL, FORM_PAGE),
            HttpResponse::new(302, LOGIN_URL, "")
                .with_header("Location", "https://sso.buaa.edu.cn/login?ticket=ST-rec")
                .with_set_cookie("CASTGC=TGT-rec; Path=/; Secure; HttpOnly"),
            HttpResponse::new(200, "https://sso.buaa.edu.cn/login?ticket=ST-rec", "ok"),
            HttpResponse::new(200, UC_ACTIVATION_URL, ""),
            HttpResponse::new(
                200,
                UC_STATUS_URL,
                serde_json::json!({"code":0,"data":{"schoolid":account,"name":name}}).to_string(),
            ),
        ]
    }

    fn authenticated_service(
        account: &str,
        name: &str,
        responses: Vec<HttpResponse>,
    ) -> (SchoolClient<MockTransport, MemoryVault>, MockTransport) {
        let transport = MockTransport::with_responses(responses);
        let vault = MemoryVault::with(
            account,
            Credentials {
                username: account.into(),
                password: "synthetic-password".into(),
                captcha_text: None,
            },
        );
        let service = SchoolClient::new(Session::new(transport.clone()), vault);
        service.set_route(crate::services::RoutePreference::Direct);
        service.set_authenticated(
            account.into(),
            UserProfile {
                school_id: account.into(),
                name: name.into(),
            },
        );
        (service, transport)
    }

    #[tokio::test]
    async fn concurrent_sibling_reads_reconcile_across_silent_login_without_false_expiry() {
        // Only ONE silent_login response sequence is queued: Read 2 must reuse
        // Read 1's silent_login rather than issuing a second UC check / login.
        let (service, transport) = authenticated_service(
            "sy2501001",
            "李文",
            silent_login_responses("sy2501001", "李文"),
        );
        let gen1 = service.account_owner().expect("owner").generation;

        // Three sibling reads all begin on Account A at gen=1.
        let owner_recoverer = TrackedOwner::capture(&service).expect("owner 1");
        let owner_already_ok = TrackedOwner::capture(&service).expect("owner 2");
        let owner_also_expired = TrackedOwner::capture(&service).expect("owner 3");

        // Read 1 hits SessionExpired once, runs silent_login (gen 1 -> 2), retries, succeeds.
        let read1_attempts = AtomicUsize::new(0);
        let r1 = service
            .run_with_recovery(&owner_recoverer, RecoveryPolicy::SESSION_ONLY, || {
                let attempt = read1_attempts.fetch_add(1, Ordering::SeqCst);
                async move {
                    if attempt == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok("read-1-ok")
                    }
                }
            })
            .await
            .expect("read 1 must recover via silent_login");
        assert_eq!(r1, "read-1-ok");
        assert_eq!(
            service.account_owner().expect("owner").generation,
            gen1.wrapping_add(1)
        );

        // Read 2 (captured at gen=1) succeeded on its read and commits its snapshot:
        // must reconcile seamlessly instead of throwing spurious SessionExpired.
        let cache: Mutex<SnapshotCache<String, String>> = Mutex::default();
        let snap2 = service
            .read_snapshot_with_recovery(
                &cache,
                "k2".into(),
                true,
                &owner_already_ok,
                RecoveryPolicy::SESSION_ONLY,
                || async { Ok("read-2-ok".to_owned()) },
            )
            .await
            .expect("concurrent sibling read 2 must reconcile instead of false SessionExpired");
        assert_eq!(snap2.data, "read-2-ok");
        assert_eq!(owner_already_ok.generation(), gen1.wrapping_add(1));

        // Read 3 (captured at gen=1) also got SessionExpired with pre-recovery cookies:
        // must reconcile and retry immediately without a second silent_login().
        let read3_attempts = AtomicUsize::new(0);
        let r3 = service
            .run_with_recovery(&owner_also_expired, RecoveryPolicy::SESSION_ONLY, || {
                let attempt = read3_attempts.fetch_add(1, Ordering::SeqCst);
                async move {
                    if attempt == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok("read-3-ok")
                    }
                }
            })
            .await
            .expect("concurrent sibling read 3 must reconcile and retry without redundant login");
        assert_eq!(r3, "read-3-ok");
        assert_eq!(read3_attempts.load(Ordering::SeqCst), 2);
        assert_eq!(owner_also_expired.generation(), gen1.wrapping_add(1));
        assert_eq!(
            transport
                .requests()
                .iter()
                .filter(|r| r.method == HttpMethod::Post && r.url == LOGIN_URL)
                .count(),
            1,
            "sibling recovery must not trigger a second CAS password POST"
        );
    }

    #[tokio::test]
    async fn concurrent_simultaneous_silent_login_callers_share_one_login() {
        let (service, transport) = authenticated_service(
            "sy2501001",
            "李文",
            silent_login_responses("sy2501001", "李文"),
        );
        let owner1 = TrackedOwner::capture(&service).expect("owner 1");
        let owner2 = TrackedOwner::capture(&service).expect("owner 2");
        let a1 = Arc::new(AtomicUsize::new(0));
        let a2 = Arc::new(AtomicUsize::new(0));

        let (r1, r2) = tokio::join!(
            service.run_with_recovery(&owner1, RecoveryPolicy::SESSION_ONLY, {
                let a1 = Arc::clone(&a1);
                move || {
                    let n = a1.fetch_add(1, Ordering::SeqCst);
                    async move {
                        if n == 0 {
                            Err(AppError::session_expired())
                        } else {
                            Ok("ok-1")
                        }
                    }
                }
            }),
            service.run_with_recovery(&owner2, RecoveryPolicy::SESSION_ONLY, {
                let a2 = Arc::clone(&a2);
                move || {
                    let n = a2.fetch_add(1, Ordering::SeqCst);
                    async move {
                        if n == 0 {
                            Err(AppError::session_expired())
                        } else {
                            Ok("ok-2")
                        }
                    }
                }
            }),
        );

        assert_eq!(r1.expect("join read 1"), "ok-1");
        assert_eq!(r2.expect("join read 2"), "ok-2");
        assert_eq!(
            transport
                .requests()
                .iter()
                .filter(|r| r.method == HttpMethod::Post && r.url == LOGIN_URL)
                .count(),
            1
        );
    }

    #[tokio::test]
    async fn chained_silent_login_reconciles_cleanly() {
        let mut responses = silent_login_responses("sy2501001", "李文");
        responses.extend(silent_login_responses("sy2501001", "李文"));
        let (service, _) = authenticated_service("sy2501001", "李文", responses);
        let gen1 = service.account_owner().expect("owner").generation;

        let long_reader = TrackedOwner::capture(&service).expect("long reader");

        // Recovery 1: gen 1 -> 2
        let owner1 = TrackedOwner::capture(&service).expect("owner 1");
        let a1 = AtomicUsize::new(0);
        service
            .run_with_recovery(&owner1, RecoveryPolicy::SESSION_ONLY, || {
                let n = a1.fetch_add(1, Ordering::SeqCst);
                async move {
                    if n == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok(())
                    }
                }
            })
            .await
            .expect("first silent_login");

        // Recovery 2: gen 2 -> 3
        let owner2 = TrackedOwner::capture(&service).expect("owner 2");
        let a2 = AtomicUsize::new(0);
        service
            .run_with_recovery(&owner2, RecoveryPolicy::SESSION_ONLY, || {
                let n = a2.fetch_add(1, Ordering::SeqCst);
                async move {
                    if n == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok(())
                    }
                }
            })
            .await
            .expect("second silent_login");

        assert_eq!(
            service.account_owner().expect("owner").generation,
            gen1.wrapping_add(2)
        );
        long_reader
            .check(&service)
            .expect("chained silent_login 1 -> 2 -> 3 must reconcile cleanly");
        assert_eq!(long_reader.generation(), gen1.wrapping_add(2));
        long_reader
            .with_module_tokens(&service, |tokens| {
                tokens.library_token = Some("tok-gen3".into());
            })
            .expect("module tokens access after chained silent_login");
    }

    #[tokio::test]
    async fn sign_out_and_aba_relogin_still_fail_closed() {
        // Case A: A (gen=1) -> sign_out (gen=2) -> A (gen=3)
        let (service, _) = authenticated_service("sy2501001", "李文", vec![]);
        let owner_before_signout = TrackedOwner::capture(&service).expect("owner");
        service.sign_out().await;
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        assert_eq!(
            owner_before_signout
                .check(&service)
                .expect_err("A -> sign_out -> A must fail closed")
                .code,
            ErrorCode::SessionExpired
        );
        assert_eq!(
            owner_before_signout
                .with_module_tokens(&service, |_| ())
                .expect_err("module token access after sign_out -> A must fail closed")
                .code,
            ErrorCode::SessionExpired
        );

        // Case B: A (gen=1) -> B (gen=2) -> A (gen=3)
        let (service, _) = authenticated_service("sy2501001", "李文", vec![]);
        let owner_a = TrackedOwner::capture(&service).expect("owner A");
        service.set_authenticated(
            "sy2501002".into(),
            UserProfile {
                school_id: "sy2501002".into(),
                name: "韩梅".into(),
            },
        );
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        assert_eq!(
            owner_a
                .check(&service)
                .expect_err("A -> B -> A must fail closed")
                .code,
            ErrorCode::SessionExpired
        );

        // Case C: A (1) -> silent_login (2) -> sign_out (3) -> A (4) -> silent_login (5)
        let mut responses = silent_login_responses("sy2501001", "李文");
        responses.extend(silent_login_responses("sy2501001", "李文"));
        let (service, _) = authenticated_service("sy2501001", "李文", responses);
        let stale_owner = TrackedOwner::capture(&service).expect("stale owner");

        let owner_first = TrackedOwner::capture(&service).expect("owner first");
        let a1 = AtomicUsize::new(0);
        service
            .run_with_recovery(&owner_first, RecoveryPolicy::SESSION_ONLY, || {
                let n = a1.fetch_add(1, Ordering::SeqCst);
                async move {
                    if n == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok(())
                    }
                }
            })
            .await
            .expect("first silent_login");

        service.sign_out().await;
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );

        let owner_second = TrackedOwner::capture(&service).expect("owner second");
        let a2 = AtomicUsize::new(0);
        service
            .run_with_recovery(&owner_second, RecoveryPolicy::SESSION_ONLY, || {
                let n = a2.fetch_add(1, Ordering::SeqCst);
                async move {
                    if n == 0 {
                        Err(AppError::session_expired())
                    } else {
                        Ok(())
                    }
                }
            })
            .await
            .expect("second silent_login after relogin");

        assert_eq!(
            stale_owner
                .check(&service)
                .expect_err("broken chain across sign_out must fail closed")
                .code,
            ErrorCode::SessionExpired
        );
    }

    #[test]
    fn silent_login_ledger_is_bounded_and_isolates_accounts() {
        let state = ModuleRuntimeState::default();
        for g in 1..=70u64 {
            state.record_silent_login_transition("sy2501001", g, g + 1);
        }
        // Only the last 64 links (7..=70 -> 8..=71) remain.
        assert!(!state.is_silent_login_chain("sy2501001", 1, 71));
        assert!(state.is_silent_login_chain("sy2501001", 7, 71));
        assert!(!state.is_silent_login_chain("sy2501002", 7, 71));
        assert_eq!(state.poison_events(), 0);
    }
}
