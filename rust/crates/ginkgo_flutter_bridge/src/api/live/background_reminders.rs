use super::*;

async fn read_with_service(
    service: ginkgo_runtime::BackgroundService,
    checkin: bool,
    homework: bool,
) -> Result<BackgroundReminderRead, AppError> {
    if !matches!(service.restore().await?, SessionOutcome::SignedIn { .. }) {
        // Background session cannot restore, but foreground session may still be valid.
        // Return unavailable (retry later) instead of session_expired (requires re-login).
        return Err(AppError::unavailable());
    }
    let account = service.status().account;
    let checkin = if checkin {
        Some(match service.load_checkin(false).await {
            Ok(value) => checkin_response(value),
            Err(error) => checkin_failure(error.code.into(), None),
        })
    } else {
        None
    };
    let homework = if homework {
        Some(super::homework::homework_response(
            service.load_homework(false).await,
        ))
    } else {
        None
    };
    Ok(BackgroundReminderRead {
        account,
        checkin,
        homework,
        failure: None,
    })
}

pub(super) async fn read(owner: String, checkin: bool, homework: bool) -> BackgroundReminderRead {
    let result = bounded_session(async move {
        if !checkin && !homework {
            return Err(AppError::invalid());
        }
        let service = {
            // Snapshot capture must not overlap a sign-in/out. Once copied,
            // network work owns no foreground identity or platform vault.
            // Skip a busy foreground transaction instead of queuing behind it.
            let _snapshot = SESSION_ACCESS
                .try_read()
                .map_err(|_| AppError::unavailable())?;
            tokio::task::spawn_blocking(move || ginkgo_runtime::create_background_service(&owner))
                .await
                .map_err(|_| AppError::credential_store())??
        };
        read_with_service(service, checkin, homework).await
    })
    .await;
    result.unwrap_or_else(|error| BackgroundReminderRead {
        account: None,
        checkin: None,
        homework: None,
        failure: Some(error.code.into()),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    #[tokio::test]
    async fn background_skips_a_foreground_identity_transaction_without_loading_vault() {
        let _serial = TEST_GATE.lock().await;
        let _busy = SESSION_ACCESS.write().await;
        let result = read("synthetic-owner".into(), true, true).await;
        assert!(matches!(
            result.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        assert!(result.account.is_none());
    }

    #[tokio::test]
    async fn background_service_constructed_and_dropped_on_tokio_worker_does_not_panic() {
        // Mirrors `read()`: construct on blocking pool, await on Tokio worker,
        // then drop `BackgroundService` directly on the Tokio async worker.
        let service = tokio::task::spawn_blocking(ginkgo_runtime::create_empty_background_service)
            .await
            .expect("blocking join")
            .expect("empty background service");
        let outcome = service.restore().await.expect("empty vault restore");
        assert!(matches!(outcome, SessionOutcome::SignedOut));
        drop(service);
    }

    #[tokio::test]
    async fn background_failure_does_not_require_foreground_re_login() {
        // When `service.restore()` fails to establish a signed-in background
        // session (returns `SignedOut`), background reminders must report
        // `ServiceUnavailable` (retry later), NOT `SessionExpired` (which would
        // force the foreground user to re-login even if their session is valid).
        let service = tokio::task::spawn_blocking(ginkgo_runtime::create_empty_background_service)
            .await
            .expect("blocking join")
            .expect("empty background service");
        let error = read_with_service(service, true, true)
            .await
            .err()
            .expect("signed-out background restore must fail");
        assert_eq!(error.code, ginkgo_core::ErrorCode::ServiceUnavailable);
        assert_ne!(error.code, ginkgo_core::ErrorCode::SessionExpired);
    }
}
