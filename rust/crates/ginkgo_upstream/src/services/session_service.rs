//! Long-lived account session used by the Android/Windows mirror.
//!
//! One `SchoolClient` owns the cookie jar, the platform credential vault and
//! every read snapshot. Flutter only sees coarse outcomes; cookies, passwords
//! and recovery stay here.
use super::module_state::{ModuleRuntimeState, ModuleTokens};
use crate::{
    auth::{
        self,
        session::{RouteMode, Session, SessionCookies},
        CredentialVault, LoginPage, LoginResult, PersistedSession, UserProfile,
    },
    foundation::http::HttpTransport,
    foundation::mutex::{lock_value, Mutex},
    AppError, ErrorCode,
};
use ginkgo_domain::ports::LoginChallengeData;
use std::{
    sync::{
        atomic::{AtomicBool, AtomicU64, Ordering},
        Arc, Mutex as StdMutex,
    },
    time::{Duration, Instant},
};

/// School and gateway keep separate failures. Explicit credential rejection
/// or a login tip requiring user attention must not cause a background
/// password attempt every minute; transient
/// transport/service failures retain a shorter retry window.
fn automatic_login_failure_ttl(code: &ErrorCode) -> Duration {
    match code {
        ErrorCode::InvalidCredentials | ErrorCode::PreLoginTip => Duration::from_secs(30 * 60),
        // A valid UC session only needs brief burst deduplication across
        // concurrent module reads, never a 60s global recovery blackout.
        ErrorCode::ModuleAuthRequired => Duration::from_secs(5),
        _ => Duration::from_secs(60),
    }
}

pub use ginkgo_domain::ports::RoutePreference;

impl From<RoutePreference> for RouteMode {
    fn from(value: RoutePreference) -> Self {
        match value {
            RoutePreference::Automatic => RouteMode::Automatic,
            RoutePreference::Direct => RouteMode::Direct,
            RoutePreference::WebVpn => RouteMode::WebVpn,
        }
    }
}

pub use ginkgo_domain::ports::SessionStatus;

pub use ginkgo_domain::ports::SessionOutcome;

/// Published together so readers never observe an account without its profile.
pub(crate) struct AuthenticatedIdentity {
    pub account: String,
    pub profile: UserProfile,
}

#[derive(Clone)]
pub(crate) struct AccountOwner {
    pub(crate) account: String,
    pub(crate) generation: u64,
}

pub(crate) struct PendingLogin {
    page: LoginPage,
    route: RouteMode,
    account: String,
    generation: u64,
    created: Instant,
    revoked: bool,
    refresh_nonce: u64,
}

impl PendingLogin {
    pub(crate) fn new(page: LoginPage, route: RouteMode, account: String, generation: u64) -> Self {
        Self {
            page,
            route,
            account,
            generation,
            created: Instant::now(),
            revoked: false,
            refresh_nonce: 0,
        }
    }

    pub(crate) fn challenge(&self) -> Option<&auth::cas::CaptchaChallenge> {
        match &self.page {
            LoginPage::Form {
                captcha: Some(challenge),
                ..
            } => Some(challenge),
            _ => None,
        }
    }

    /// Same sign-in attempt, regardless of age. A challenge that belongs to
    /// another account must never be answered or silently replaced.
    pub(crate) fn belongs_to(&self, account: &str, generation: u64) -> bool {
        self.account == account && self.generation == generation
    }

    pub(crate) fn valid(&self, account: &str, generation: u64) -> bool {
        !self.revoked
            && self.account == account
            && self.generation == generation
            && self.created.elapsed() < Duration::from_secs(300)
    }

    pub(crate) fn same_slot(
        &self,
        account: &str,
        generation: u64,
        created: Instant,
        refresh_nonce: u64,
    ) -> bool {
        self.belongs_to(account, generation)
            && self.created == created
            && self.refresh_nonce == refresh_nonce
    }

    pub(crate) fn begin_refresh(&mut self) {
        self.revoked = true;
        self.refresh_nonce = self.refresh_nonce.wrapping_add(1);
    }

    pub(crate) fn validate_request(
        &self,
        account: &str,
        generation: u64,
        expected_id: Option<&str>,
        refresh: bool,
        missing_challenge_error: AppError,
    ) -> Result<(), AppError> {
        if !self.belongs_to(account, generation) || (!refresh && !self.valid(account, generation)) {
            return Err(AppError::session_expired());
        }
        let challenge = self.challenge().ok_or(missing_challenge_error)?;
        if expected_id.is_some_and(|id| id != challenge.id) || (refresh && expected_id.is_none()) {
            return Err(AppError::session_expired());
        }
        Ok(())
    }

    pub(crate) fn refreshed(
        page: LoginPage,
        route: RouteMode,
        account: String,
        generation: u64,
        previous_created: Instant,
        refresh: bool,
    ) -> Self {
        Self {
            page,
            route,
            account,
            generation,
            created: if refresh {
                Instant::now()
            } else {
                previous_created
            },
            revoked: false,
            refresh_nonce: 0,
        }
    }
}

#[derive(Clone)]
pub(crate) struct PendingPurge {
    pub generation: u64,
    pub account: Option<String>,
}

/// Core account-scoped authentication state. Business module tokens live in
/// non-frozen `ModuleRuntimeState::tokens` keyed on `(generation, active_route)`.
/// Keep secrets out of Debug/serialization; this state never crosses the bridge.
///
/// Strict synchronous lock hierarchy (never invert):
///   Level 1: `Session` (`automatic_route` -> `route` -> `direct_jar` -> `webvpn_jar`)
///   Level 2: `SchoolClient.identity` -> `SchoolClient.route`
///   Level 3: `ModuleRuntimeState` (`tokens`, `snapshots`, `checkin_progress`, `cgyy_safety`, ...)
#[derive(Default)]
pub(crate) struct Identity {
    pub authenticated: Option<AuthenticatedIdentity>,
    /// Route of the verified identity; temporary gateway transactions cannot
    /// replace it until their own identity check succeeds.
    pub active_route: Option<RouteMode>,
    pub pending_login: Option<PendingLogin>,
    pub gateway_pending: Option<PendingLogin>,
    /// The credential this session was opened with, kept in memory only so a
    /// gateway that needs its own CAS session can be authenticated without
    /// asking the user to store the password. Cleared with the identity.
    pub session_credentials: Option<crate::auth::Credentials>,
    pub generation: u64,
    /// Fixed start of this authenticated lifetime; cookie rotation cannot extend it.
    pub persisted_started_at_ms: i64,
}

pub struct SchoolClient<T: HttpTransport, V: CredentialVault> {
    pub(crate) session: Session<T>,
    pub(crate) vault: Arc<V>,
    pub(crate) identity: Arc<Mutex<Identity>>,
    pub(crate) route: Arc<StdMutex<RoutePreference>>,
    route_initialized: AtomicBool,
    pub(crate) school_recovery_gate: tokio::sync::Mutex<()>,
    gateway_recovery_gate: tokio::sync::Mutex<()>,
    pub(crate) automatic_login_failure: Mutex<Option<(Instant, AppError)>>,
    gateway_login_failure: Mutex<Option<(Instant, AppError)>>,
    school_generation: AtomicU64,
    gateway_generation: AtomicU64,
    /// Generation and account revoked by the last sign-out, handed from the
    /// fast revocation step to the credential purge running outside the gate.
    pub(crate) pending_purge: Mutex<Option<PendingPurge>>,
    pub(crate) credential_vault_gate: tokio::sync::Mutex<()>,
    /// Non-frozen business module caches, gates, and generation-scoped tokens.
    pub(crate) modules: ModuleRuntimeState,
}

fn build_persisted_session(
    identity: &Identity,
    cookies: SessionCookies,
) -> Option<PersistedSession> {
    let user = identity.authenticated.as_ref()?;
    let active_route = identity.active_route?;
    let mut record = PersistedSession::new(
        user.account.clone(),
        user.profile.name.clone(),
        active_route,
        cookies,
    );
    record.saved_at_ms = identity.persisted_started_at_ms;
    Some(record)
}

async fn save_session_blocking<V: CredentialVault>(
    vault: Arc<V>,
    record: PersistedSession,
) -> Result<(), AppError> {
    tokio::task::spawn_blocking(move || vault.save_session(&record))
        .await
        .map_err(|_| AppError::credential_store())?
}

pub(super) async fn load_challenge_data<T: HttpTransport>(
    session: &Session<T>,
    page: &LoginPage,
) -> Result<LoginChallengeData, AppError> {
    let LoginPage::Form {
        captcha: Some(challenge),
        ..
    } = page
    else {
        return Err(AppError::session_expired());
    };
    let text_supported = auth::cas::text_captcha_supported(challenge);
    let image = if text_supported {
        auth::challenge::image(session, &challenge.id).await?
    } else {
        vec![]
    };
    Ok(LoginChallengeData {
        challenge_id: challenge.id.clone(),
        challenge_type: challenge.captcha_type.clone(),
        text_supported,
        image,
    })
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub fn new(session: Session<T>, vault: V) -> Self {
        let vault = Arc::new(vault);
        let identity: Arc<Mutex<Identity>> = Arc::new(Mutex::default());
        let route = Arc::new(StdMutex::new(RoutePreference::Automatic));
        {
            let identity = Arc::clone(&identity);
            let route = Arc::clone(&route);
            session.set_verified_route_handler(move |account, generation, profile| {
                let mut identity = identity.lock();
                if *lock_value(&route) != RoutePreference::Automatic {
                    return false;
                }
                if identity.generation != generation
                    || !identity
                        .authenticated
                        .as_ref()
                        .is_some_and(|user| user.account.eq_ignore_ascii_case(account))
                {
                    return false;
                }
                if let Some(user) = identity.authenticated.as_mut() {
                    user.profile = profile.clone();
                }
                identity.active_route = Some(RouteMode::WebVpn);
                identity.gateway_pending = None;
                true
            });
        }
        if vault.supports_session_persistence() {
            let vault = Arc::clone(&vault);
            let identity = Arc::clone(&identity);
            session.set_cookie_persistor(move |cookies| {
                let record = build_persisted_session(&identity.lock(), cookies)?;
                let vault = Arc::clone(&vault);
                let persist: crate::auth::session::CookiePersistFuture = Box::pin(async move {
                    let _ = save_session_blocking(vault, record).await;
                });
                Some(persist)
            });
        }
        Self {
            session,
            vault,
            identity,
            route,
            route_initialized: AtomicBool::new(false),
            school_recovery_gate: tokio::sync::Mutex::new(()),
            gateway_recovery_gate: tokio::sync::Mutex::new(()),
            automatic_login_failure: Mutex::new(None),
            gateway_login_failure: Mutex::new(None),
            school_generation: AtomicU64::new(0),
            gateway_generation: AtomicU64::new(0),
            pending_purge: Mutex::default(),
            credential_vault_gate: tokio::sync::Mutex::new(()),
            modules: ModuleRuntimeState::default(),
        }
    }

    /// Access generation/route-scoped business module tokens atomically under
    /// Level 2 (`identity`) -> Level 3 (`modules.tokens`) lock order.
    pub(crate) fn with_module_tokens<R>(&self, f: impl FnOnce(&mut ModuleTokens) -> R) -> R {
        let identity = self.identity.lock();
        let mut scoped = self.modules.tokens.lock();
        f(scoped.for_scope(identity.generation, identity.active_route))
    }

    /// Owner-checked access to generation/route-scoped business module tokens.
    pub(crate) fn with_owner_module_tokens<R>(
        &self,
        owner: &AccountOwner,
        f: impl FnOnce(&mut ModuleTokens) -> R,
    ) -> Result<R, AppError> {
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|user| user.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        let mut scoped = self.modules.tokens.lock();
        Ok(f(
            scoped.for_scope(identity.generation, identity.active_route)
        ))
    }

    pub(crate) fn set_authenticated(&self, account: String, profile: UserProfile) {
        let active_route = self.session.pin_route();
        let mut identity = self.identity.lock();
        // Central invariant: the published account is the profile's school ID.
        // A mismatch means the cookie session belongs to another login; fail
        // closed to a signed-out state instead of rebinding it.
        let authenticated =
            account
                .eq_ignore_ascii_case(&profile.school_id)
                .then(|| AuthenticatedIdentity {
                    account: profile.school_id.clone(),
                    profile,
                });
        let rejected = authenticated.is_none();
        *identity = Identity {
            generation: identity.generation.wrapping_add(1),
            active_route: authenticated.as_ref().map(|_| active_route),
            authenticated,
            persisted_started_at_ms: crate::foundation::cookie::CookieJar::now_ms(),
            ..Identity::default()
        };
        let automatic_owner = identity
            .authenticated
            .as_ref()
            .map(|user| (user.account.clone(), identity.generation));
        drop(identity);
        if rejected {
            self.session.clear_cookies();
        } else if self.preference() == RoutePreference::Automatic
            && let Some((account, generation)) = automatic_owner
        {
            self.session
                .allow_automatic_business_route(account, generation);
        }
    }

    fn update_profile(&self, account: &str, profile: UserProfile) -> Result<(), AppError> {
        let mut identity = self.identity.lock();
        let user = identity
            .authenticated
            .as_mut()
            .filter(|user| user.account == account)
            .ok_or_else(AppError::session_expired)?;
        user.profile = profile;
        Ok(())
    }

    /// Diagnostic used by device acceptance: write, read back and remove one
    /// synthetic credential. The reserved prefix prevents this call from ever
    /// replacing or deleting a real saved account.
    pub fn verify_vault_round_trip(&self, account: &str, secret: &str) -> bool {
        auth::vault::verify_vault_round_trip(self.vault.as_ref(), account, secret)
    }

    /// How often one of this client's in-memory locks was recovered from a
    /// poisoned state.
    ///
    /// A non-zero value means a panic interrupted a state update. The guarded
    /// values were kept — in particular the session `Identity`, so the user is
    /// not silently signed out — but the event stays visible to the caller
    /// instead of disappearing into a silent reset.
    pub fn lock_poison_events(&self) -> u64 {
        self.identity.poison_count()
            + self.automatic_login_failure.poison_count()
            + self.gateway_login_failure.poison_count()
            + self.modules.poison_events()
            + self.session.poison_events()
    }

    pub(crate) fn preference(&self) -> RoutePreference {
        *lock_value(&self.route)
    }

    /// Keep the credential this sign-in used so a gateway that needs its own
    /// CAS session can be authenticated later without a stored password.
    pub(crate) fn remember_session_credentials(&self, credentials: &crate::auth::Credentials) {
        let mut reusable = credentials.clone();
        reusable.captcha_text = None;
        self.identity.lock().session_credentials = Some(reusable);
    }

    /// The credential used to open this session, in memory only.
    pub(crate) fn session_credentials(&self) -> Option<crate::auth::Credentials> {
        self.identity.lock().session_credentials.clone()
    }

    pub(crate) async fn persist_active_session(&self) -> Result<(), AppError> {
        if !self.vault.supports_session_persistence() {
            return Ok(());
        }
        let vault = Arc::clone(&self.vault);
        self.session
            .run_serialized_cookie_write(|cookies| {
                let record = build_persisted_session(&self.identity.lock(), cookies)
                    .ok_or_else(AppError::session_expired)?;
                Ok(save_session_blocking(vault, record))
            })
            .await
    }

    pub(crate) async fn is_account_remembered(&self, account: &str) -> bool {
        let _vault_gate = self.credential_vault_gate.lock().await;
        let vault = Arc::clone(&self.vault);
        let lookup = account.to_owned();
        tokio::task::spawn_blocking(move || vault.load(&lookup).is_ok_and(|entry| entry.is_some()))
            .await
            .unwrap_or(false)
    }

    pub(crate) async fn load_persisted_session(
        &self,
    ) -> Result<Option<PersistedSession>, AppError> {
        if !self.vault.supports_session_persistence() {
            return Ok(None);
        }
        let vault = Arc::clone(&self.vault);
        tokio::task::spawn_blocking(move || vault.load_session())
            .await
            .map_err(|_| AppError::credential_store())?
    }

    pub(crate) async fn delete_persisted_session(&self) -> Result<(), AppError> {
        if !self.vault.supports_session_persistence() {
            return Ok(());
        }
        let vault = Arc::clone(&self.vault);
        tokio::task::spawn_blocking(move || vault.delete_session())
            .await
            .map_err(|_| AppError::credential_store())?
    }

    pub(crate) fn current_account(&self) -> Result<String, AppError> {
        self.identity
            .lock()
            .authenticated
            .as_ref()
            .map(|user| user.account.clone())
            .ok_or_else(AppError::session_expired)
    }

    pub(crate) fn account_owner(&self) -> Result<AccountOwner, AppError> {
        let identity = self.identity.lock();
        Ok(AccountOwner {
            account: identity
                .authenticated
                .as_ref()
                .ok_or_else(AppError::session_expired)?
                .account
                .clone(),
            generation: identity.generation,
        })
    }

    pub(crate) fn check_account_owner(&self, owner: &AccountOwner) -> Result<(), AppError> {
        let identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|user| user.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        Ok(())
    }

    pub(crate) async fn silent_login(&self) -> Result<(), AppError> {
        let generation = self.school_generation.load(Ordering::Acquire);
        let _recovery = self.school_recovery_gate.lock().await;
        if self.school_generation.load(Ordering::Acquire) != generation {
            return Ok(());
        }
        self.check_automatic_login_failure()?;
        let owner = self.account_owner()?;
        let account = owner.account.clone();
        // UBAA rechecks UC before treating a business refusal as a global
        // logout. A valid UC session or a transient directory failure must
        // never trigger another password POST.
        let failure = match auth::validate_session(&self.session).await {
            Ok(profile) if profile.school_id.eq_ignore_ascii_case(&account) => {
                self.check_account_owner(&owner)?;
                self.update_profile(&account, profile)?;
                Some(AppError::module_auth_required())
            }
            Ok(_) => {
                // Cookies belong to a foreign account: revoke identity and drop them.
                self.clear_identity();
                Some(AppError::session_expired())
            }
            Err(error) if error.code == ErrorCode::SessionExpired => None,
            Err(error) => Some(error),
        };
        if let Some(error) = failure {
            let result = Err(error);
            self.record_automatic_login_result(&result);
            return result;
        }
        self.check_account_owner(&owner)?;
        if let Some(challenge_id) = self
            .identity
            .lock()
            .pending_login
            .as_ref()
            .filter(|pending| pending.belongs_to(&account, owner.generation))
            .map(|pending| {
                pending
                    .challenge()
                    .map(|challenge| challenge.id.clone())
                    .unwrap_or_default()
            })
        {
            return Err(if challenge_id.is_empty() {
                AppError::new(ErrorCode::CaptchaRequired)
            } else {
                AppError::with_detail(ErrorCode::CaptchaRequired, challenge_id)
            });
        }
        let credentials = self.load_recovery_credentials(&account).await?;
        let result = match auth::login(&self.session, &credentials).await {
            Ok(LoginResult::SignedIn(profile)) => {
                let stale_signed_out = {
                    let mut identity = self.identity.lock();
                    if identity.generation != owner.generation {
                        Some(identity.authenticated.is_none())
                    } else if let Some(user) = identity
                        .authenticated
                        .as_mut()
                        .filter(|u| u.account == account)
                    {
                        user.profile = profile;
                        identity.generation = identity.generation.wrapping_add(1);
                        identity.pending_login = None;
                        identity.gateway_pending = None;
                        None
                    } else {
                        Some(true)
                    }
                };
                if let Some(signed_out) = stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }
                self.school_generation.fetch_add(1, Ordering::Release);
                Ok(())
            }
            Ok(LoginResult::CaptchaRequired { challenge, page }) => {
                self.check_account_owner(&owner)?;
                // Read Session lock BEFORE locking Identity (Level 1 -> Level 2).
                let route = self.session.route();
                let captcha_stale_signed_out = {
                    let mut identity = self.identity.lock();
                    if identity.generation != owner.generation {
                        Some(identity.authenticated.is_none())
                    } else {
                        identity.pending_login =
                            Some(PendingLogin::new(page, route, account, owner.generation));
                        None
                    }
                };
                if let Some(signed_out) = captcha_stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }
                Err(AppError::with_detail(
                    ErrorCode::CaptchaRequired,
                    challenge.id,
                ))
            }
            Err(error) => Err(error),
        };
        self.record_automatic_login_result(&result);
        if result.is_ok() {
            if self.preference() == RoutePreference::Automatic {
                let owner = self.account_owner()?;
                self.session
                    .allow_automatic_business_route(owner.account, owner.generation);
            }
            let _ = self.persist_active_session().await;
        }
        result
    }

    /// Establish a gateway session on an isolated, fixed-route transaction.
    /// Failed or cancelled authentication cannot reroute business reads.
    pub(crate) async fn ensure_webvpn_session(&self) -> Result<(), AppError> {
        let generation = self.gateway_generation.load(Ordering::Acquire);
        let _recovery = self.gateway_recovery_gate.lock().await;
        let _school = self.school_recovery_gate.lock().await;
        if self.gateway_generation.load(Ordering::Acquire) != generation {
            return Ok(());
        }
        if let Some((at, error)) = self.gateway_login_failure.lock().as_ref()
            && at.elapsed() < automatic_login_failure_ttl(&error.code)
        {
            return Err(error.clone());
        }
        let account = self.current_account()?;
        let owner = self.account_owner()?;
        if self.session.route() != RouteMode::WebVpn {
            // UBAA connection modes are explicit session boundaries. A module
            // cannot open a second mode and move an authenticated account to it.
            return Err(AppError::module_auth_required());
        }
        // Do not submit another password while the user is answering a challenge.
        if let Some(challenge_id) = self
            .identity
            .lock()
            .gateway_pending
            .as_ref()
            .filter(|pending| pending.belongs_to(&account, owner.generation))
            .map(|pending| {
                pending
                    .challenge()
                    .map(|challenge| challenge.id.clone())
                    .unwrap_or_default()
            })
        {
            return Err(if challenge_id.is_empty() {
                AppError::new(ErrorCode::CaptchaRequired)
            } else {
                AppError::with_detail(ErrorCode::CaptchaRequired, challenge_id)
            });
        }
        let session = self.session.routed(RouteMode::WebVpn);
        // A stale business token does not establish that the gateway's CAS
        // session expired either. Reuse a valid UC session without a password.
        let outcome = match auth::validate_session(&session).await {
            Ok(profile) => Ok(LoginResult::SignedIn(profile)),
            Err(error) if error.code == ErrorCode::SessionExpired => {
                match self.load_recovery_credentials(&account).await {
                    Ok(credentials) => auth::login(&session, &credentials).await,
                    Err(error) => Err(error),
                }
            }
            Err(error) => Err(error),
        };
        let result = self.finish_gateway_login(outcome, &owner);
        if result.is_ok() {
            self.gateway_generation.fetch_add(1, Ordering::Release);
            let _ = self.persist_active_session().await;
        }
        // `gateway_pending` already blocks retries while a challenge is open;
        // caching CaptchaRequired here would lock out retries for 60s after a
        // wrong answer consumes `gateway_pending`.
        *self.gateway_login_failure.lock() = result
            .as_ref()
            .err()
            .filter(|error| error.code != ErrorCode::CaptchaRequired)
            .map(|error| (Instant::now(), error.clone()));
        result
    }

    pub(crate) async fn load_recovery_credentials(
        &self,
        account: &str,
    ) -> Result<crate::auth::Credentials, AppError> {
        if let Some(credentials) = self
            .session_credentials()
            .filter(|credentials| credentials.username.eq_ignore_ascii_case(account))
        {
            return Ok(credentials);
        }
        let _vault_gate = self.credential_vault_gate.lock().await;
        let vault = Arc::clone(&self.vault);
        let account = account.to_owned();
        tokio::task::spawn_blocking(move || vault.load(&account))
            .await
            .map_err(|_| AppError::credential_store())??
            .ok_or_else(AppError::session_expired)
    }

    pub(crate) fn check_automatic_login_failure(&self) -> Result<(), AppError> {
        let failure = self.automatic_login_failure.lock();
        match failure.as_ref() {
            Some((at, error)) if at.elapsed() < automatic_login_failure_ttl(&error.code) => {
                Err(error.clone())
            }
            _ => Ok(()),
        }
    }

    fn record_automatic_login_result(&self, result: &Result<(), AppError>) {
        // `pending_login` already blocks silent retries while a challenge is open.
        *self.automatic_login_failure.lock() = result
            .as_ref()
            .err()
            .filter(|error| error.code != ErrorCode::CaptchaRequired)
            .map(|error| (Instant::now(), error.clone()));
    }

    pub(super) fn clear_captcha_cooldown(slot: &Mutex<Option<(Instant, AppError)>>) {
        let mut guard = slot.lock();
        if guard
            .as_ref()
            .is_some_and(|(_, error)| error.code == ErrorCode::CaptchaRequired)
        {
            *guard = None;
        }
    }

    fn clear_automatic_login_failure(&self) {
        *self.gateway_login_failure.lock() = None;
        *self.automatic_login_failure.lock() = None;
    }

    pub(crate) fn clear_caches(&self) {
        self.modules.clear_caches();
    }

    fn clear_identity(&self) {
        {
            let mut identity = self.identity.lock();
            *identity = Identity {
                generation: identity.generation.wrapping_add(1),
                ..Identity::default()
            };
        }
        self.clear_automatic_login_failure();
        self.session.clear_cookies();
        self.clear_caches();
    }
}

mod gateway;
mod session_source;
