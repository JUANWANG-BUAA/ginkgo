//! Composition root. This is the only application crate that selects school/platform implementations.
use ginkgo_core::{application::Workspace, AppError};
use ginkgo_upstream::{
    adapters::reqwest_transport::ReqwestTransport,
    auth::{
        platform::{platform_vault, PlatformVault},
        session::Session,
        CredentialVault,
    },
    services::{public_client::PublicClient, session_service::SchoolClient},
};
use std::sync::{Arc, Mutex, OnceLock};

pub fn get_or_retry<'a, T>(
    cell: &'a OnceLock<T>,
    gate: &Mutex<()>,
    create: impl FnOnce() -> Result<T, AppError>,
) -> Result<&'a T, AppError> {
    if let Some(value) = cell.get() {
        return Ok(value);
    }
    let _guard = gate
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    if let Some(value) = cell.get() {
        return Ok(value);
    }
    let value = create()?;
    cell.set(value).map_err(|_| AppError::unavailable())?;
    cell.get().ok_or_else(AppError::unavailable)
}

pub type AppService = Workspace<SchoolClient<SharedReqwestTransport, PlatformVault>>;

/// Anonymous public campus service sharing the static `ReqwestTransport`
/// without initializing account sessions or credential vaults.
pub struct PublicService {
    client: PublicClient<SharedReqwestTransport>,
    workspace: Workspace<PublicClient<SharedReqwestTransport>>,
}

impl PublicService {
    pub fn set_route(&self, preference: ginkgo_core::application::RoutePreference) {
        self.client.set_route(preference);
    }

    pub fn clear_snapshots(&self) {
        self.client.clear_caches();
    }
}

impl std::ops::Deref for PublicService {
    type Target = Workspace<PublicClient<SharedReqwestTransport>>;

    fn deref(&self) -> &Self::Target {
        &self.workspace
    }
}

/// Serializes direct cold-start vault operations (`has_saved_accounts`,
/// `load_saved_credential`, `purge_platform_vault`) before `AppService` exists.
static COLD_VAULT_LOCK: Mutex<()> = Mutex::new(());

pub fn library_loans_portal_url() -> String {
    ginkgo_upstream::adapters::library_loans_http::portal_url()
}

pub fn student_service_url(id: &str) -> Option<String> {
    ginkgo_upstream::adapters::student_services::official_url(id)
}

/// Called lazily on the first command, never while Flutter initializes.
/// Shares the single process-wide cookieless `ReqwestTransport` so foreground,
/// background, and update checks avoid spawning redundant Tokio runtimes while
/// keeping all cookies strictly isolated per `Session`.
pub fn create_service() -> Result<AppService, AppError> {
    let transport = shared_transport()?;
    Ok(Workspace::new(SchoolClient::new(
        Session::new(transport),
        platform_vault()?,
    )))
}

/// Builds a lightweight anonymous public workspace sharing the process-wide
/// `ReqwestTransport` without touching the platform credential vault.
pub fn create_public_service() -> Result<PublicService, AppError> {
    let transport = shared_transport()?;
    let client = PublicClient::new(transport);
    let workspace = Workspace::new(client.clone());
    Ok(PublicService { client, workspace })
}

/// Shared transport handle backed by a process-wide `ReqwestTransport`.
/// Dropping a clone only decrements the `Arc` count so dropping a background
/// service on a Tokio async worker never drops a `tokio::runtime::Runtime`.
#[derive(Clone)]
pub struct SharedReqwestTransport(Arc<ReqwestTransport>);

impl ginkgo_upstream::foundation::http::HttpTransport for SharedReqwestTransport {
    async fn send(
        &self,
        request: ginkgo_upstream::foundation::http::HttpRequest,
    ) -> Result<
        ginkgo_upstream::foundation::http::HttpResponse,
        ginkgo_upstream::foundation::http::TransportError,
    > {
        self.0.send(request).await
    }
}

fn shared_transport() -> Result<SharedReqwestTransport, AppError> {
    static TRANSPORT: OnceLock<Arc<ReqwestTransport>> = OnceLock::new();
    static TRANSPORT_INIT: Mutex<()> = Mutex::new(());
    let transport = get_or_retry(&TRANSPORT, &TRANSPORT_INIT, || {
        ReqwestTransport::new()
            .map(Arc::new)
            .map_err(|_| AppError::unavailable())
    })?;
    Ok(SharedReqwestTransport(Arc::clone(transport)))
}

pub type BackgroundService =
    Workspace<SchoolClient<SharedReqwestTransport, ginkgo_upstream::auth::vault::MemoryVault>>;

/// Background jobs cannot access passwords or persist session mutations.
pub fn create_background_service(owner: &str) -> Result<BackgroundService, AppError> {
    let snapshot = platform_vault()?
        .load_session()?
        .ok_or_else(AppError::session_expired)?;
    let transport = shared_transport()?;
    Ok(Workspace::new(
        ginkgo_upstream::services::background_session::from_snapshot(transport, snapshot, owner)?,
    ))
}

/// Builds a signed-out background workspace sharing the process-wide background
/// transport without reading the platform vault.
pub fn create_empty_background_service() -> Result<BackgroundService, AppError> {
    let transport = shared_transport()?;
    Ok(Workspace::new(SchoolClient::new(
        Session::new(transport),
        ginkgo_upstream::auth::vault::MemoryVault::default(),
    )))
}

pub fn has_saved_accounts() -> Result<bool, AppError> {
    let _guard = COLD_VAULT_LOCK
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    let vault = platform_vault()?;
    Ok(vault.has_session()? || !vault.accounts()?.is_empty())
}

pub fn load_saved_credential() -> Result<Option<(String, String)>, AppError> {
    use ginkgo_upstream::auth::CredentialSource;
    let _guard = COLD_VAULT_LOCK
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    let vault = platform_vault()?;
    let Some(account) = vault.accounts()?.into_iter().next() else {
        return Ok(None);
    };
    let Some(credentials) = vault.load(&account)? else {
        return Ok(None);
    };
    let username = if credentials.username.trim().is_empty() {
        account
    } else {
        credentials.username
    };
    Ok(Some((username, credentials.password)))
}

/// Purge persisted session and every saved account from a credential vault.
fn purge_vault<V: CredentialVault>(vault: &V) {
    if vault.supports_session_persistence() && vault.delete_session().is_err() {
        let _ = vault.delete_session();
    }
    let accounts = vault.accounts().unwrap_or_default();
    for account in accounts {
        if vault.delete(&account).is_err() {
            let _ = vault.delete(&account);
        }
    }
}

/// Purge persisted session and every saved account directly from the platform
/// vault when `sign_out` runs before `AppService` has been initialized.
pub fn purge_platform_vault() {
    let _guard = COLD_VAULT_LOCK
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    let Ok(vault) = platform_vault() else {
        return;
    };
    purge_vault(&vault);
}

pub fn verify_credential_storage(account: &str, secret: &str) -> bool {
    platform_vault().is_ok_and(|vault| {
        ginkgo_upstream::auth::vault::verify_vault_round_trip(&vault, account, secret)
    })
}

pub async fn check_update(
    current: &str,
) -> Result<ginkgo_core::features::updates::UpdateSummary, AppError> {
    let transport = shared_transport()?;
    ginkgo_upstream::services::updates_service::check(transport, current).await
}

pub use ginkgo_upstream::codecs::updates::verify_update_signature;

pub async fn check_platform_update(
    current: &str,
    target: ginkgo_core::features::updates::UpdateTarget,
) -> Result<ginkgo_core::features::updates::UpdateSummary, AppError> {
    ginkgo_upstream::services::updates_service::check_for(shared_transport()?, current, target)
        .await
}

pub mod demo;

#[cfg(target_os = "android")]
pub use ginkgo_upstream::auth::platform::jni_on_load;

#[cfg(test)]
mod composition_tests {
    use super::*;

    /// Serializes tests that observe the process-wide `TRANSPORT` Arc refcount.
    static TRANSPORT_TEST_LOCK: Mutex<()> = Mutex::new(());

    /// The composition root must assemble without touching the network. A
    /// freshly assembled service is signed out; targets without a supported
    /// platform vault fail closed rather than using plaintext storage.
    #[test]
    fn composition_root_is_signed_out_or_fails_closed() {
        let _serial = TRANSPORT_TEST_LOCK
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        #[cfg(any(target_os = "android", target_os = "windows", target_os = "macos"))]
        {
            let service = create_service().expect("composition root must assemble off the network");
            let status = service.status();
            assert!(status.account.is_none(), "a new service holds no account");
            assert!(status.profile.is_none(), "a new service holds no profile");
        }
        #[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
        {
            let error = match create_service() {
                Err(error) => error,
                Ok(_) => panic!("unsupported target must not use a vault"),
            };
            assert_eq!(error.code, ginkgo_core::ErrorCode::CredentialStore);
        }
    }

    #[test]
    fn failed_initialization_is_retried_and_success_is_cached() {
        let cell = OnceLock::new();
        let gate = std::sync::Mutex::new(());
        let mut attempts = 0;

        let error = get_or_retry(&cell, &gate, || -> Result<usize, AppError> {
            attempts += 1;
            Err(AppError::unavailable())
        })
        .expect_err("the injected failure must reach the caller");
        assert_eq!(error.code, ginkgo_core::ErrorCode::ServiceUnavailable);
        let value = get_or_retry(&cell, &gate, || {
            attempts += 1;
            Ok(7)
        })
        .expect("a later attempt must be allowed to succeed");
        assert_eq!(*value, 7);
        let cached = get_or_retry(&cell, &gate, || {
            attempts += 1;
            Ok(9)
        })
        .expect("the successful value must be cached");
        assert_eq!(*cached, 7);
        assert_eq!(attempts, 2);
    }

    #[test]
    fn shared_transport_reuses_one_static_runtime_across_background_services() {
        let _serial = TRANSPORT_TEST_LOCK
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        let first = shared_transport().expect("first shared transport");
        let second = shared_transport().expect("second shared transport");
        assert!(Arc::ptr_eq(&first.0, &second.0));
        // Static OnceLock retains one Arc reference, so dropping both handles
        // never drops the underlying Tokio runtime.
        assert!(Arc::strong_count(&first.0) >= 3);
        drop(second);
        assert!(Arc::strong_count(&first.0) >= 2);
        let before_bg = Arc::strong_count(&first.0);
        let background =
            create_empty_background_service().expect("background service shares static transport");
        assert_eq!(Arc::strong_count(&first.0), before_bg + 1);
        drop(background);
        assert_eq!(Arc::strong_count(&first.0), before_bg);
        let public = create_public_service().expect("public service shares static transport");
        assert_eq!(Arc::strong_count(&first.0), before_bg + 1);
        drop(public);
        assert_eq!(Arc::strong_count(&first.0), before_bg);
        #[cfg(any(target_os = "android", target_os = "windows", target_os = "macos"))]
        {
            let before = Arc::strong_count(&first.0);
            let foreground = create_service().expect("foreground service shares static transport");
            assert_eq!(Arc::strong_count(&first.0), before + 1);
            drop(foreground);
            assert_eq!(Arc::strong_count(&first.0), before);
        }
    }

    #[test]
    fn cold_vault_purge_removes_persisted_session_and_all_saved_accounts() {
        use ginkgo_upstream::{
            auth::{
                session::{PersistedSession, RouteMode, SessionCookies},
                vault::MemoryVault,
                Credentials,
            },
            foundation::cookie::CookieJar,
        };
        let vault = MemoryVault::with(
            "sy2501001",
            Credentials {
                username: "sy2501001".into(),
                password: "synthetic-password".into(),
                captcha_text: None,
            },
        );
        let mut direct = CookieJar::new();
        direct.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-cold; Path=/; Secure",
            CookieJar::now_ms(),
        );
        vault
            .save_session(&PersistedSession::new(
                "sy2501001".into(),
                "synthetic".into(),
                RouteMode::Direct,
                SessionCookies {
                    direct,
                    webvpn: CookieJar::new(),
                },
            ))
            .unwrap();
        assert!(vault.has_session().unwrap());
        assert_eq!(vault.accounts().unwrap(), vec!["sy2501001"]);

        purge_vault(&vault);

        assert!(!vault.has_session().unwrap());
        assert!(vault.load_session().unwrap().is_none());
        assert!(vault.accounts().unwrap().is_empty());
    }
}
