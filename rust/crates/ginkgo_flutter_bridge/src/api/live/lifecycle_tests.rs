use super::*;

#[tokio::test]
async fn sign_out_waits_for_active_bridge_reads() {
    let _serial = runtime::TEST_GATE.lock().await;
    let before_purges = session::VAULT_PURGES.load(std::sync::atomic::Ordering::SeqCst);
    let read = SESSION_ACCESS.read().await;
    let mut logout = Box::pin(sign_out());
    assert!(
        tokio::time::timeout(std::time::Duration::from_millis(50), &mut logout)
            .await
            .is_err(),
        "sign-out must wait for the active read"
    );
    drop(read);
    let response = logout.await;
    assert!(matches!(response.state, SessionState::SignedOut));
    assert_eq!(
        session::VAULT_PURGES.load(std::sync::atomic::Ordering::SeqCst),
        before_purges + 1,
        "sign-out must always dispatch vault purge (cold or warm)"
    );
    assert!(SESSION_ACCESS.try_read().is_ok());
}

#[cfg(any(target_os = "android", target_os = "windows", target_os = "macos"))]
#[tokio::test(start_paused = true)]
async fn sign_out_revokes_locally_when_the_gate_times_out() {
    let _serial = runtime::TEST_GATE.lock().await;
    service().expect("supported platform service");
    let before = session::LOCAL_REVOCATIONS.load(std::sync::atomic::Ordering::SeqCst);
    let before_purges = session::VAULT_PURGES.load(std::sync::atomic::Ordering::SeqCst);
    let read = SESSION_ACCESS.read().await;
    let response = sign_out().await;
    assert!(matches!(response.state, SessionState::SignedOut));
    assert_eq!(
        session::LOCAL_REVOCATIONS.load(std::sync::atomic::Ordering::SeqCst),
        before + 1,
        "a gate timeout must not skip local identity and cookie revocation"
    );
    assert_eq!(
        session::VAULT_PURGES.load(std::sync::atomic::Ordering::SeqCst),
        before_purges + 1,
        "a gate timeout must not skip vault credential purge"
    );
    drop(read);
}
