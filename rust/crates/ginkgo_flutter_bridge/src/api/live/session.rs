//! Feature implementation behind the stable live API.
use super::*;

#[cfg(test)]
pub(super) static LOCAL_REVOCATIONS: std::sync::atomic::AtomicUsize =
    std::sync::atomic::AtomicUsize::new(0);
#[cfg(test)]
pub(super) static VAULT_PURGES: std::sync::atomic::AtomicUsize =
    std::sync::atomic::AtomicUsize::new(0);

pub(super) async fn login(
    account: String,
    password: String,
    captcha: Option<String>,
    remember: bool,
) -> SessionResponse {
    let service = match service() {
        Ok(service) => service,
        Err(error) => return failure_response(error),
    };
    match with_session_write(|| service.sign_in(&account, &password, captcha.as_deref(), remember))
        .await
    {
        Ok(outcome) => {
            let remembered = matches!(
                &outcome,
                SessionOutcome::SignedIn {
                    remembered: true,
                    ..
                }
            );
            outcome_response(service, outcome, remembered)
        }
        Err(error) => failure_response(error),
    }
}

pub(super) async fn restore_session() -> SessionResponse {
    match with_session_write(|| async {
        if SERVICE.get().is_none() {
            let has_saved =
                match tokio::task::spawn_blocking(ginkgo_runtime::has_saved_accounts).await {
                    Ok(result) => result,
                    Err(_) => Err(AppError::credential_store()),
                };
            match has_saved {
                Ok(false) => return Ok(signed_out()),
                Ok(true) => {}
                Err(error) => return Err(error),
            }
        }
        let service = service()?;
        Ok(match service.restore().await {
            Ok(outcome) => {
                let remembered = matches!(
                    &outcome,
                    SessionOutcome::SignedIn {
                        remembered: true,
                        ..
                    }
                );
                outcome_response(service, outcome, remembered)
            }
            Err(error) => failure_response(error),
        })
    })
    .await
    {
        Ok(response) => response,
        Err(error) => failure_response(error),
    }
}

async fn revoke_locally(service: &LiveService) {
    service.sign_out().await;
    #[cfg(test)]
    LOCAL_REVOCATIONS.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
}

async fn run_cold_vault_purge() {
    // Unit tests must never touch the host developer's real macOS Keychain /
    // Windows Credential Manager; cold purge logic is unit-tested against
    // `MemoryVault` in `ginkgo_runtime`.
    #[cfg(test)]
    {
        VAULT_PURGES.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
    }
    #[cfg(not(test))]
    {
        let _ = tokio::task::spawn_blocking(ginkgo_runtime::purge_platform_vault).await;
    }
}

async fn run_service_vault_purge(service: &LiveService) {
    #[cfg(test)]
    {
        let _ = service;
        VAULT_PURGES.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
    }
    #[cfg(not(test))]
    {
        service.purge_credentials().await;
    }
}

pub(super) async fn sign_out() -> SessionResponse {
    // Two steps, deliberately split. The exclusive gate guards only the
    // in-memory revocation; the saved-password purge touches platform storage
    // (JNI + blocking `commit()`) and runs after the gate is released, so a
    // slow Keystore can never queue other commands behind a logout.
    let target = match with_session_write(|| async {
        let Some(service) = SERVICE.get() else {
            // Cold sign-out before `SERVICE` exists: purge under the exclusive
            // session gate so concurrent `restore_session`, `load_saved_credential`,
            // or a subsequent `login` cannot race with the vault wipe.
            run_cold_vault_purge().await;
            return Ok(None);
        };
        revoke_locally(service).await;
        Ok(Some(service))
    })
    .await
    {
        Ok(target) => target,
        Err(_) => {
            // Failing to enter the gate must never skip revocation and then report
            // a signed-out UI while the old identity and cookies remain usable.
            if let Some(service) = SERVICE.get() {
                revoke_locally(service).await;
                Some(service)
            } else {
                run_cold_vault_purge().await;
                None
            }
        }
    };
    if let Some(service) = target {
        run_service_vault_purge(service).await;
    }
    signed_out()
}

pub(super) async fn set_route(route: RouteChoice) -> SessionResponse {
    let service = match service() {
        Ok(service) => service,
        Err(error) => return failure_response(error),
    };
    let preference = match route {
        RouteChoice::Automatic => ginkgo_core::application::RoutePreference::Automatic,
        RouteChoice::Direct => ginkgo_core::application::RoutePreference::Direct,
        RouteChoice::WebVpn => ginkgo_core::application::RoutePreference::WebVpn,
    };
    match with_session_write(|| async {
        service.apply_route_change(preference).await?;
        Ok(status_response(service.status()))
    })
    .await
    {
        Ok(response) => response,
        Err(error) => failure_response(error),
    }
}

pub(super) async fn clear_cache() -> bool {
    with_session_write(|| async {
        Ok(service()
            .map(|service| {
                service.clear_snapshots();
                true
            })
            .unwrap_or(false))
    })
    .await
    // A gate timeout must not report a cleared cache that was not cleared.
    .unwrap_or(false)
}
pub(super) fn verify_credential_storage(account: String, secret: String) -> bool {
    ginkgo_runtime::verify_credential_storage(&account, &secret)
}

#[cfg(test)]
mod saved_credential_gate_tests {
    use super::*;

    #[tokio::test(start_paused = true)]
    async fn load_saved_credential_waits_for_session_write_gate() {
        let _serial = runtime::TEST_GATE.lock().await;
        let write = SESSION_ACCESS.write().await;
        let response = load_saved_credential().await;
        assert!(response.account.is_none());
        assert!(response.password.is_none());
        assert!(matches!(
            response.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        drop(write);
    }
}
