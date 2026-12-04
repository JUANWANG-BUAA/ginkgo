use super::*;

#[test]
fn a_poisoned_identity_is_kept_and_the_recovery_is_observable() {
    let (service, _) = build_service(vec![], MemoryVault::default());
    let panic = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        let mut identity = service.identity.lock();
        identity.authenticated = Some(crate::services::session_service::AuthenticatedIdentity {
            account: "sy2501001".into(),
            profile: UserProfile {
                school_id: "sy2501001".into(),
                name: "synthetic".into(),
            },
        });
        panic!("synthetic interrupted identity update");
    }));
    assert!(panic.is_err());
    // The panic must not sign the user out: the value under the lock is kept
    // and later reads keep working instead of panicking.
    assert!(service.status().signed_in());
    assert_eq!(service.status().account.as_deref(), Some("sy2501001"));
    assert_eq!(
        service.current_account().expect("kept account"),
        "sy2501001"
    );
    // The recovery stays observable instead of being a silent reset.
    assert_eq!(service.identity.poison_count(), 1);
    assert!(service.lock_poison_events() >= 1);
}

#[test]
fn a_poisoned_snapshot_is_kept_and_can_be_populated_again() {
    let (service, _) = build_service(vec![], MemoryVault::default());
    let panic = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        let mut cache = service.snapshots.checkin.lock();
        cache.insert("2026-10-21".into(), vec![]);
        panic!("synthetic interrupted cache update");
    }));
    assert!(panic.is_err());
    // The interrupted snapshot survives the panic instead of being dropped.
    assert!(service
        .snapshots
        .checkin
        .lock()
        .any(&"2026-10-21".into())
        .is_some());
    assert_eq!(service.snapshots.checkin.poison_count(), 1);
    // An explicit cache clear still empties it.
    service.clear_snapshots();
    assert!(service
        .snapshots
        .checkin
        .lock()
        .any(&"2026-10-21".into())
        .is_none());
    service
        .snapshots
        .checkin
        .lock()
        .insert("2026-10-21".into(), vec![]);
    assert!(service
        .snapshots
        .checkin
        .lock()
        .any(&"2026-10-21".into())
        .is_some());
}

#[test]
fn readers_observe_complete_identity_snapshots_during_account_changes() {
    use std::sync::{
        atomic::{AtomicBool, Ordering},
        Barrier,
    };
    let (service, _) = build_service(vec![], MemoryVault::default());
    let ready = Barrier::new(2);
    let done = AtomicBool::new(false);
    std::thread::scope(|scope| {
        scope.spawn(|| {
            ready.wait();
            for index in 0..10_000 {
                let account = format!("synthetic-{index}");
                service.set_authenticated(
                    account.clone(),
                    UserProfile {
                        school_id: account,
                        name: "synthetic".into(),
                    },
                );
                if index % 3 == 0 {
                    service.set_route(if index % 2 == 0 {
                        RoutePreference::Direct
                    } else {
                        RoutePreference::WebVpn
                    });
                }
            }
            done.store(true, Ordering::Release);
        });
        ready.wait();
        loop {
            let status = service.status();
            match (status.account, status.profile) {
                (Some(account), Some(profile)) => assert_eq!(account, profile.school_id),
                (None, None) => {}
                _ => panic!("account and profile must be published together"),
            }
            if done.load(Ordering::Acquire) {
                break;
            }
        }
    });
}

#[test]
fn replacing_or_clearing_identity_drops_every_business_credential() {
    use crate::services::session_service::{AuthenticatedIdentity, Identity};
    let (service, _) = build_service(vec![], MemoryVault::default());
    for clear_by_route in [false, true] {
        *service.identity.lock() = Identity {
            authenticated: Some(AuthenticatedIdentity {
                account: "synthetic-old".into(),
                profile: UserProfile {
                    school_id: "synthetic-old".into(),
                    name: "synthetic".into(),
                },
            }),
            pending_login: None,
            iclass: Some(crate::codecs::checkin::IClassSession {
                user_id: "synthetic".into(),
                session_id: "synthetic".into(),
            }),
            library_token: Some("synthetic".into()),
            cgyy_token: Some("synthetic".into()),
            ..Identity::default()
        };
        if clear_by_route {
            service.set_route(RoutePreference::Direct);
        } else {
            service.set_authenticated(
                "synthetic-new".into(),
                UserProfile {
                    school_id: "synthetic-new".into(),
                    name: "synthetic".into(),
                },
            );
        }
        let identity = service.identity.lock();
        assert!(identity.iclass.is_none());
        assert!(identity.library_token.is_none());
        assert!(identity.cgyy_token.is_none());
        assert!(identity.pending_login.is_none());
        assert_eq!(identity.authenticated.is_none(), clear_by_route);
    }
}

#[tokio::test]
async fn an_existing_session_for_another_account_is_never_published_under_the_entered_username() {
    // CAS still holds a valid session for sy2501000 while the user submits
    // sy2501001: the profile of the cookie owner must not be bound to the
    // entered account, and the foreign cookies must be dropped.
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(302, LOGIN_URL, "")
            .with_header("Location", "https://uc.buaa.edu.cn/api/login?target=x")
            .with_set_cookie("CASTGC=TGT-foreign; Path=/; Secure; HttpOnly"),
        HttpResponse::new(200, UC_ACTIVATION_URL, ""),
        uc_ok("sy2501000", "someone else"),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        MemoryVault::default(),
    );
    let error = service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect_err("cookie session belongs to another account");
    assert_eq!(error.code, ErrorCode::SessionExpired);
    assert_eq!(error.detail.as_deref(), Some("identity_mismatch"));
    assert!(!service.status().signed_in());
    assert!(!service.session.direct_cookie_present());
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn restore_never_rebinds_a_foreign_cookie_session_to_a_saved_account() {
    // The vault holds sy2501001 but the device still carries sy2501000's
    // valid CAS cookies; restore must fail instead of signing in.
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(302, LOGIN_URL, "")
            .with_header("Location", "https://uc.buaa.edu.cn/api/login?target=x")
            .with_set_cookie("CASTGC=TGT-foreign; Path=/; Secure; HttpOnly"),
        HttpResponse::new(200, UC_ACTIVATION_URL, ""),
        uc_ok("sy2501000", "someone else"),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        seeded("sy2501001"),
    );
    let error = service.restore().await.expect_err("foreign session");
    assert_eq!(error.detail.as_deref(), Some("identity_mismatch"));
    assert!(!service.status().signed_in());
    assert!(service.session.direct_cookie_present().eq(&false));
}

#[tokio::test]
async fn sign_in_returns_profile_and_stores_sanitized_credentials() {
    let (service, transport) =
        build_service(login_chain("sy2501001", "fixture"), MemoryVault::default());
    let outcome = service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");
    match outcome {
        SessionOutcome::SignedIn {
            profile,
            remembered,
        } => {
            assert_eq!(profile.school_id, "sy2501001");
            assert_eq!(profile.name, "fixture");
            assert!(remembered);
        }
        _ => panic!("expected signed in"),
    }
    let saved = service
        .vault
        .load("sy2501001")
        .expect("vault")
        .expect("saved");
    assert_eq!(saved.password, "pa+ss/word");
    assert_eq!(saved.captcha_text, None);
    assert_eq!(transport.request_count(), 5);
    assert_eq!(service.status().route, RoutePreference::Automatic);
}

#[tokio::test]
async fn encrypted_session_snapshot_restores_cookies_without_saved_password() {
    let vault = MemoryVault::default();
    let (signed_in, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    signed_in
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("sign in without saving password");
    assert!(vault.names().is_empty());
    assert!(vault.has_session().expect("session record exists"));

    // A new service models a cold process start: only the secure session
    // snapshot survives, and UC validates its account before publication.
    let (restored, transport) = build_service(vec![uc_ok("sy2501001", "fixture")], vault.clone());
    let outcome = restored.restore().await.expect("restore persisted session");
    assert!(matches!(outcome, SessionOutcome::SignedIn { .. }));
    assert_eq!(restored.status().account.as_deref(), Some("sy2501001"));
    assert_eq!(
        transport.request_count(),
        1,
        "restoration validates, but does not log in"
    );
    let mut direct = restored.session.cookie_snapshot().direct;
    assert_eq!(
        direct
            .header_for(LOGIN_URL, crate::foundation::cookie::CookieJar::now_ms())
            .as_deref(),
        Some("CASTGC=TGT-fixture")
    );
    assert_eq!(
        vault
            .load_session()
            .expect("updated snapshot")
            .unwrap()
            .profile_name,
        "fixture"
    );
}

#[tokio::test]
async fn authenticated_set_cookie_updates_the_persisted_snapshot() {
    let vault = MemoryVault::default();
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(
        HttpResponse::new(200, "https://sso.buaa.edu.cn/session/refresh", "ok")
            .with_set_cookie("CASTGC=TGT-rotated; Path=/; Secure; HttpOnly"),
    );
    let (service, _) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("sign in");
    service
        .session
        .send(HttpRequest::get("https://sso.buaa.edu.cn/session/refresh"))
        .await
        .expect("authenticated read rotates CAS cookie");

    let snapshot = vault.load_session().expect("snapshot persisted").unwrap();
    let mut direct = snapshot.cookies.direct;
    assert_eq!(
        direct.header_for(
            "https://sso.buaa.edu.cn/login",
            crate::foundation::cookie::CookieJar::now_ms()
        ),
        Some("CASTGC=TGT-rotated".into())
    );
}

#[tokio::test]
async fn expired_session_snapshot_is_deleted_without_network_or_password_fallback() {
    let vault = MemoryVault::default();
    let (signed_in, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    signed_in
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("sign in");
    let mut snapshot = vault.load_session().expect("load").unwrap();
    snapshot.saved_at_ms -= PersistedSession::MAX_AGE_MS + 1;
    vault.save_session(&snapshot).expect("age snapshot");

    let (restored, transport) = build_service(vec![], vault.clone());
    assert!(matches!(
        restored
            .restore()
            .await
            .expect("expired record is a signed-out state"),
        SessionOutcome::SignedOut
    ));
    assert_eq!(transport.request_count(), 0);
    assert!(!vault.has_session().expect("expired record removed"));
}

#[tokio::test]
async fn an_explicit_route_change_removes_the_old_persisted_session() {
    let vault = MemoryVault::default();
    let (service, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    service
        .apply_route_change(RoutePreference::Automatic)
        .await
        .expect("initial route setup");
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("sign in");
    assert!(vault.has_session().expect("persisted session"));

    service
        .apply_route_change(RoutePreference::Direct)
        .await
        .expect("route change");
    assert!(!vault.has_session().expect("old route session removed"));
    assert!(!service.status().signed_in());
}

#[tokio::test]
async fn a_persisted_cookie_for_another_account_is_never_published() {
    let vault = MemoryVault::default();
    let (signed_in, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    signed_in
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("sign in");
    let mut snapshot = vault.load_session().expect("load").unwrap();
    snapshot.account = "sy2501002".into();
    vault
        .save_session(&snapshot)
        .expect("rewrite fixture account");

    let (restored, transport) = build_service(vec![uc_ok("sy2501001", "fixture")], vault.clone());
    assert!(matches!(
        restored
            .restore()
            .await
            .expect("foreign session is rejected"),
        SessionOutcome::SignedOut
    ));
    assert!(!restored.status().signed_in());
    assert!(!vault.has_session().expect("foreign snapshot removed"));
    assert_eq!(transport.request_count(), 1);
}

#[tokio::test]
async fn sign_in_accepts_an_ascii_case_only_school_id_difference() {
    let (service, transport) =
        build_service(login_chain("SY2501001", "fixture"), MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("CAS accepted the lowercase account");

    assert!(service.status().signed_in());
    assert_eq!(service.status().account.as_deref(), Some("SY2501001"));
    let saved = service
        .vault
        .load("SY2501001")
        .expect("canonical vault key")
        .expect("saved credentials");
    assert_eq!(saved.username, "sy2501001");
    assert!(service
        .vault
        .load("sy2501001")
        .expect("lowercase vault key")
        .is_none());
    let login_post = transport
        .requests()
        .into_iter()
        .find(|request| request.method == HttpMethod::Post)
        .expect("login POST");
    let body = login_post.body.expect("login body");
    assert!(body.contains("username=sy2501001"));
    assert!(!body.contains("username=SY2501001"));
}

#[tokio::test]
async fn restore_accepts_an_ascii_case_only_school_id_difference() {
    let (service, _) = build_service(login_chain("SY2501001", "fixture"), seeded("sy2501001"));
    service.restore().await.expect("restore");

    assert!(service.status().signed_in());
    assert_eq!(service.status().account.as_deref(), Some("SY2501001"));
}

#[tokio::test]
async fn sign_in_without_remember_removes_an_old_entry() {
    let (service, _) = build_service(login_chain("sy2501001", "fixture"), seeded("sy2501001"));
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("signed in");
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn wrong_password_is_typed_and_not_persisted() {
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(200, LOGIN_URL, FORM_PAGE),
        HttpResponse::new(401, LOGIN_URL, "<div id=\"errorDiv\">账号或密码错误</div>"),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        MemoryVault::default(),
    );
    assert_eq!(
        service
            .sign_in("sy2501001", "wrong", None, true)
            .await
            .expect_err("wrong")
            .code,
        ErrorCode::InvalidCredentials
    );
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn restore_reuses_a_saved_account_or_reports_a_captcha() {
    let (service, transport) =
        build_service(login_chain("sy2501001", "fixture"), seeded("sy2501001"));
    match service.restore().await.expect("restore") {
        SessionOutcome::SignedIn { profile, .. } => assert_eq!(profile.school_id, "sy2501001"),
        _ => panic!("expected signed in"),
    }
    assert_eq!(transport.request_count(), 5);

    let captcha_page = FORM_PAGE.replace(
        "</form>",
        "<script>config.captcha = { type: 'slider', id: 'cap-1' };</script></form>",
    );
    let (service, _) = build_service(
        vec![HttpResponse::new(200, LOGIN_URL, captcha_page)],
        seeded("sy2501001"),
    );
    match service.restore().await.expect("captcha") {
        SessionOutcome::CaptchaRequired(challenge) => assert_eq!(challenge.id, "cap-1"),
        _ => panic!("expected captcha"),
    }
}

#[tokio::test]
async fn restore_without_a_saved_account_is_a_clean_signed_out_state() {
    let transport = MockTransport::default();
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport.clone()),
        MemoryVault::default(),
    );
    assert!(matches!(
        service.restore().await.expect("restore"),
        SessionOutcome::SignedOut
    ));
    assert_eq!(transport.request_count(), 0);
}

#[tokio::test]
async fn unexplained_form_during_restore_does_not_delete_saved_credentials_or_publish_identity() {
    for response in [
        HttpResponse::new(200, LOGIN_URL, "<input name=\"execution\" value=\"again\">"),
        HttpResponse::new(401, LOGIN_URL, ""),
    ] {
        let (service, transport) = build_service(
            vec![HttpResponse::new(200, LOGIN_URL, FORM_PAGE), response],
            seeded("sy2501001"),
        );
        let before = service.vault.names();
        let error = service
            .restore()
            .await
            .expect_err("unconfirmed authentication");
        assert_eq!(error.code, ErrorCode::PreLoginTip);
        assert_eq!(service.vault.names(), before);
        assert!(service.status().account.is_none());
        assert_eq!(transport.request_count(), 2);
    }
}

#[tokio::test]
async fn restore_deletes_an_entry_that_no_longer_authenticates() {
    let (service, _) = build_service(
        vec![
            HttpResponse::new(200, LOGIN_URL, FORM_PAGE),
            HttpResponse::new(401, LOGIN_URL, "<div id=\"errorDiv\">账号或密码错误</div>"),
        ],
        seeded("sy2501001"),
    );
    assert!(matches!(
        service.restore().await.expect("restore"),
        SessionOutcome::SignedOut
    ));
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn sign_out_clears_identity_credentials_and_snapshots() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(HttpResponse::new(200, "activation", ""));
    responses.push(HttpResponse::new(200, "search", classroom_body()));
    let vault = MemoryVault::default();
    let (service, transport) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");
    service.load_classrooms(&input()).await.expect("classrooms");
    let requests = transport.request_count();
    service.sign_out().await;
    // Revocation is complete before the second step runs: no upstream request,
    // no identity, no cookies.
    assert_eq!(transport.request_count(), requests);
    assert_eq!(
        service.status(),
        SessionStatus {
            account: None,
            profile: None,
            route: RoutePreference::Automatic,
        }
    );
    assert_eq!(
        service.vault.names().len(),
        1,
        "revocation must not depend on platform storage latency"
    );
    // The saved password is purged by the separate, gate-free second step.
    service.purge_credentials().await;
    assert!(!vault
        .has_session()
        .expect("sign out removed cookie session"));
    assert!(service.vault.names().is_empty());
    // Purging twice is harmless and never resurrects an account.
    service.purge_credentials().await;
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn in_memory_session_is_revalidated_before_restore_succeeds() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(uc_ok("sy2501001", "fixture"));
    let (service, _) = build_service(responses, seeded("sy2501001"));
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");
    match service.restore().await.expect("restore") {
        SessionOutcome::SignedIn { profile, .. } => assert_eq!(profile.name, "fixture"),
        _ => panic!("expected signed in"),
    }
}

#[test]
fn session_outcomes_are_constructible_for_the_bridge() {
    // Compile-time guard: the bridge maps this enum without exposing internals.
    let _ = LoginResult::SignedIn(UserProfile {
        school_id: "sy2501001".into(),
        name: "fixture".into(),
    });
    let _ = RoutePreference::WebVpn;
}

#[tokio::test]
async fn captcha_answer_refetches_like_ubaa_but_keeps_the_supplied_execution() {
    let captcha_page = FORM_PAGE.replace(
        "</form>",
        "<script>config.captcha = { type: 'local', id: 'cap-1' };</script></form>",
    );
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(200, LOGIN_URL, captcha_page),
        HttpResponse::new(
            200,
            LOGIN_URL,
            FORM_PAGE.replace("abc+def/ghi=", "new-execution-must-not-replace-answer"),
        ),
        HttpResponse::new(302, LOGIN_URL, "")
            .with_header("Location", "https://sso.buaa.edu.cn/login?ticket=ST-1")
            .with_set_cookie("CASTGC=TGT-fixture; Path=/; Secure; HttpOnly"),
        HttpResponse::new(
            200,
            "https://sso.buaa.edu.cn/login?ticket=ST-1",
            "<html>ok</html>",
        ),
        HttpResponse::new(200, UC_ACTIVATION_URL, ""),
        uc_ok("sy2501001", "fixture"),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport.clone()),
        MemoryVault::default(),
    );
    match service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("challenge")
    {
        SessionOutcome::CaptchaRequired(challenge) => assert_eq!(challenge.id, "cap-1"),
        _ => panic!("expected captcha"),
    }
    assert_eq!(transport.request_count(), 1);

    match service
        .sign_in("sy2501001", "pa+ss/word", Some("1234"), true)
        .await
        .expect("signed in")
    {
        SessionOutcome::SignedIn { profile, .. } => {
            assert_eq!(profile.school_id, "sy2501001")
        }
        _ => panic!("expected signed in"),
    }
    let requests = transport.requests();
    assert_eq!(requests[0].method, HttpMethod::Get);
    assert_eq!(requests.len(), 6);
    assert_eq!(requests[1].method, HttpMethod::Get);
    assert_eq!(requests[1].url, LOGIN_URL);
    assert_eq!(requests[2].method, HttpMethod::Post);
    assert_eq!(requests[2].url, LOGIN_URL);
    let body = requests[2].body.as_deref().expect("login body");
    assert!(body.contains("captcha=1234"));
    assert!(body.contains("execution=abc%2Bdef%2Fghi%3D"));
    assert!(!body.contains("new-execution-must-not-replace-answer"));
    let saved = service
        .vault
        .load("sy2501001")
        .expect("vault")
        .expect("saved");
    assert_eq!(saved.captcha_text, None);
}

#[tokio::test]
async fn sign_out_after_route_change_removes_saved_account() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(HttpResponse::new(200, "logout", ""));
    let (service, _) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "fixture-password", None, true)
        .await
        .expect("login");
    service.set_route(RoutePreference::Direct);
    assert!(!service.status().signed_in());
    assert_eq!(service.vault.names().len(), 1);
    service.sign_out().await;
    service.purge_credentials().await;
    assert!(service.vault.names().is_empty());
}

#[tokio::test]
async fn concurrent_school_recovery_joins_one_login_chain() {
    use crate::foundation::http::HttpTransport;
    #[derive(Clone)]
    struct Yielding(MockTransport);
    impl HttpTransport for Yielding {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            tokio::task::yield_now().await;
            self.0.send(request).await
        }
    }
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(super::uc_expired());
    responses.extend(login_chain("sy2501001", "fixture"));
    let transport = MockTransport::with_responses(responses);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(Yielding(transport.clone())),
        MemoryVault::default(),
    );
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .unwrap();
    let before = transport.request_count();
    let (a, b) = tokio::join!(service.silent_login(), service.silent_login());
    assert!(a.is_ok() && b.is_ok());
    assert_eq!(transport.request_count() - before, 6);
}

#[tokio::test]
async fn school_and_gateway_recovery_share_the_authentication_gate() {
    let (service, transport) = recovery_failure_service();
    service
        .session
        .set_route(crate::auth::session::RouteMode::WebVpn);
    let _school = service.school_recovery_gate.lock().await;
    let gateway = tokio::time::timeout(
        std::time::Duration::from_millis(20),
        service.ensure_webvpn_session(),
    )
    .await;
    assert!(
        gateway.is_err(),
        "shared cookies require serialized authentication"
    );
    assert!(transport.requests.lock().unwrap().is_empty());
}

#[tokio::test]
async fn concurrent_expired_business_reads_share_a_failed_password_post() {
    use std::sync::atomic::Ordering;
    let (service, transport) = recovery_failure_service();
    let mut first = input();
    first.force_refresh = true;
    let mut second = first.clone();
    second.campus = 3;
    let (a, b) = tokio::join!(
        service.load_classrooms(&first),
        service.load_classrooms(&second)
    );
    assert_eq!(
        a.expect_err("first recovery failed").code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(
        b.expect_err("waiting recovery shares failure").code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 1);
    assert_eq!(
        service.current_account().expect("identity is retained"),
        "sy2501001"
    );
}

#[tokio::test]
async fn school_and_gateway_failures_have_independent_cooldowns() {
    use std::sync::atomic::Ordering;
    let (service, transport) = recovery_failure_service();
    service
        .session
        .set_route(crate::auth::session::RouteMode::WebVpn);
    assert_eq!(
        service.silent_login().await.expect_err("CAS 500").code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(
        service
            .ensure_webvpn_session()
            .await
            .expect_err("gateway attempts its own recovery")
            .code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(
        service
            .silent_login()
            .await
            .expect_err("no automatic replay")
            .code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 2);

    // Explicit user login bypasses the automatic cooldown, but a 500 remains a
    // failure. Once the server recovers, a successful manual login clears it.
    assert!(service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .is_err());
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 3);
    transport.allow_login.store(true, Ordering::Relaxed);
    assert!(matches!(
        service
            .sign_in("sy2501001", "pa+ss/word", None, true)
            .await
            .expect("manual recovery"),
        SessionOutcome::SignedIn { .. }
    ));
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 4);
    assert_eq!(
        service.silent_login().await.unwrap_err().code,
        ErrorCode::ModuleAuthRequired
    );
    assert_eq!(
        transport.password_posts.load(Ordering::Relaxed),
        4,
        "valid UC never resubmits a password"
    );
}

#[tokio::test]
async fn automatic_login_failure_cooldown_expires_and_identity_changes_clear_it() {
    use std::{
        sync::atomic::Ordering,
        time::{Duration, Instant},
    };
    let (service, transport) = recovery_failure_service();
    let error = service.silent_login().await.expect_err("CAS 500");
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 1);
    // Advance only the stored monotonic timestamp: this test never sleeps.
    *service.automatic_login_failure.lock() =
        Some((Instant::now() - Duration::from_secs(61), error));
    assert_eq!(
        service
            .silent_login()
            .await
            .expect_err("one later attempt")
            .code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 2);
    service.set_route(RoutePreference::WebVpn);
    assert!(service.automatic_login_failure.lock().is_none());
    assert_eq!(
        service
            .silent_login()
            .await
            .expect_err("route invalidated identity")
            .code,
        ErrorCode::SessionExpired
    );
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 2);
}

#[tokio::test]
async fn failed_gateway_does_not_suppress_school_recovery() {
    use std::sync::atomic::Ordering;
    let (service, transport) = recovery_failure_service();
    service
        .session
        .set_route(crate::auth::session::RouteMode::WebVpn);
    assert_eq!(
        service
            .ensure_webvpn_session()
            .await
            .expect_err("gateway CAS 500")
            .code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(
        service.session.route(),
        crate::auth::session::RouteMode::WebVpn
    );
    let (school, gateway) = tokio::join!(service.silent_login(), service.ensure_webvpn_session());
    assert_eq!(
        school.expect_err("school attempts independently").code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(
        gateway.expect_err("gateway shares failure").code,
        ErrorCode::ServiceUnavailable
    );
    assert_eq!(transport.password_posts.load(Ordering::Relaxed), 2);
    let requests = transport.requests.lock().expect("requests");
    assert!(requests
        .iter()
        .all(|r| r.url.starts_with("https://d.buaa.edu.cn/")));
    assert!(requests
        .iter()
        .any(|r| r.method == HttpMethod::Post && r.url.starts_with("https://d.buaa.edu.cn/")));
}

fn captcha_image() -> HttpResponse {
    HttpResponse {
        bytes: Some(vec![0xff, 0xd8, 0xff, 0x00, 0xff, 0xd9]),
        ..HttpResponse::new(200, "https://sso.buaa.edu.cn/captcha", "")
    }
}

fn local_challenge_page(id: &str, kind: &str) -> HttpResponse {
    HttpResponse::new(
        200,
        LOGIN_URL,
        FORM_PAGE.replace(
            "</form>",
            &format!("<script>config.captcha = {{ type: '{kind}', id: '{id}' }};</script></form>"),
        ),
    )
}

#[tokio::test]
async fn a_challenge_of_any_type_exposes_its_image_and_old_ids_cannot_refresh() {
    let (service, transport) = build_service(
        vec![local_challenge_page("cap", "char"), captcha_image()],
        MemoryVault::default(),
    );
    service
        .sign_in("synthetic", "password", None, false)
        .await
        .unwrap();
    let challenge = service.login_challenge(Some("cap"), false).await.unwrap();
    assert!(challenge.text_supported, "the type string is only a label");
    assert!(!challenge.image.is_empty());
    assert!(service.login_challenge(Some("wrong"), true).await.is_err());
    service.set_route(RoutePreference::WebVpn);
    assert!(service.login_challenge(Some("cap"), false).await.is_err());
    assert_eq!(transport.request_count(), 2);
}

#[tokio::test]
async fn login_challenge_cross_account_answer_never_posts() {
    let (service, transport) = build_service(
        vec![local_challenge_page("cap", "local")],
        MemoryVault::default(),
    );
    service
        .sign_in("synthetic-a", "password", None, false)
        .await
        .unwrap();
    assert!(service
        .sign_in("synthetic-b", "password", Some("1234"), false)
        .await
        .is_err());
    assert_eq!(transport.request_count(), 1);
    assert!(!service.status().signed_in());
}

#[tokio::test]
async fn login_challenge_refresh_replaces_pending_and_old_answer_image_is_rejected() {
    let (service, transport) = build_service(
        vec![
            local_challenge_page("cap-1", "slider"),
            local_challenge_page("cap-2", "slider"),
            captcha_image(),
        ],
        MemoryVault::default(),
    );
    service
        .sign_in("synthetic", "password", None, false)
        .await
        .unwrap();
    assert!(service.login_challenge(None, true).await.is_err());
    let next = service.login_challenge(Some("cap-1"), true).await.unwrap();
    assert_eq!(next.challenge_id, "cap-2");
    assert!(service.login_challenge(Some("cap-1"), false).await.is_err());
    assert_eq!(transport.request_count(), 3);
    assert!(transport
        .requests()
        .iter()
        .all(|request| request.method == HttpMethod::Get));
}

#[tokio::test]
async fn in_memory_credentials_take_priority_and_never_reuse_captcha() {
    let (service, _) = recovery_failure_service();
    service.remember_session_credentials(&Credentials {
        username: "sy2501001".into(),
        password: "new-synthetic-secret".into(),
        captcha_text: Some("old-answer".into()),
    });
    let credentials = service.recovery_credentials("sy2501001").unwrap();
    assert_eq!(credentials.password, "new-synthetic-secret");
    assert!(credentials.captcha_text.is_none());
    assert!(service.recovery_credentials("another-account").is_err());
}

#[tokio::test]
async fn explicit_webvpn_preference_survives_gateway_failure() {
    let (service, _) = recovery_failure_service();
    *crate::foundation::mutex::lock_value(&service.route) = RoutePreference::WebVpn;
    service
        .session
        .set_route(crate::auth::session::RouteMode::WebVpn);
    assert!(service.ensure_webvpn_session().await.is_err());
    assert_eq!(
        service.session.route(),
        crate::auth::session::RouteMode::WebVpn
    );
}

#[tokio::test]
async fn restored_snapshot_preserves_original_deadline_and_password_choice() {
    let vault = MemoryVault::default();
    let (signed_in, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    signed_in
        .sign_in("sy2501001", "synthetic", None, false)
        .await
        .unwrap();
    let mut record = vault.load_session().unwrap().unwrap();
    record.saved_at_ms -= 23 * 60 * 60 * 1000;
    let original = record.saved_at_ms;
    vault.save_session(&record).unwrap();
    let (restored, transport) = build_service(
        vec![
            uc_ok("sy2501001", "fixture"),
            HttpResponse::new(200, LOGIN_URL, "ok")
                .with_set_cookie("CASTGC=rotated; Path=/; Secure"),
        ],
        vault.clone(),
    );
    let outcome = restored.restore().await.unwrap();
    assert!(matches!(
        outcome,
        SessionOutcome::SignedIn {
            remembered: false,
            ..
        }
    ));
    assert!(vault.names().is_empty());
    assert_eq!(vault.load_session().unwrap().unwrap().saved_at_ms, original);
    restored
        .session
        .send(HttpRequest::get(LOGIN_URL))
        .await
        .unwrap();
    assert_eq!(transport.request_count(), 2);
    assert_eq!(vault.load_session().unwrap().unwrap().saved_at_ms, original);
}

#[tokio::test]
async fn cold_snapshot_directory_failure_preserves_record_without_publishing_identity() {
    let vault = MemoryVault::default();
    let (signed_in, _) = build_service(login_chain("sy2501001", "fixture"), vault.clone());
    signed_in
        .sign_in("sy2501001", "synthetic", None, false)
        .await
        .unwrap();
    let (restored, transport) = build_service(
        vec![HttpResponse::new(503, UC_STATUS_URL, "temporary")],
        vault.clone(),
    );
    assert!(restored.restore().await.is_err());
    assert!(!restored.status().signed_in());
    assert!(vault.has_session().unwrap());
    assert_eq!(transport.request_count(), 1);
}

#[tokio::test]
async fn hot_restore_session_expired_clears_stale_identity_and_cookies() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(super::uc_expired());
    let vault = MemoryVault::default();
    let (service, _) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    // Remove persisted snapshot so restore() exercises the hot in-memory path.
    vault.delete_session().unwrap();
    assert!(service.status().signed_in());
    assert!(service.session.direct_cookie_present());

    let outcome = service.restore().await.unwrap();
    assert!(matches!(outcome, SessionOutcome::SignedOut));
    assert!(!service.status().signed_in());
    assert!(!service.session.direct_cookie_present());
}

#[tokio::test]
async fn existing_session_sign_in_does_not_overwrite_vault_or_session_credentials() {
    // 1. Existing vault entry must not be overwritten with an unverified password.
    let vault = seeded("sy2501001");
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(302, LOGIN_URL, "")
            .with_header("Location", "https://uc.buaa.edu.cn/home")
            .with_set_cookie("CASTGC=TGT-existing; Path=/; Secure; HttpOnly"),
        HttpResponse::new(200, UC_ACTIVATION_URL, ""),
        uc_ok("sy2501001", "fixture"),
    ]);
    let service = SchoolClient::new(crate::auth::session::Session::new(transport), vault.clone());
    let outcome = service
        .sign_in("sy2501001", "unverified-wrong-pw", None, true)
        .await
        .unwrap();
    assert!(matches!(
        outcome,
        SessionOutcome::SignedIn {
            remembered: true,
            ..
        }
    ));
    assert_eq!(
        vault.load("sy2501001").unwrap().unwrap().password,
        "pa+ss/word",
        "ExistingSession must not overwrite verified saved password"
    );
    assert!(
        service.session_credentials().is_none(),
        "ExistingSession must not seat unverified password into session_credentials"
    );

    // 2. Empty vault + ExistingSession + remember=true must NOT save unverified password.
    let empty_vault = MemoryVault::default();
    let transport = MockTransport::with_responses(vec![
        HttpResponse::new(302, LOGIN_URL, "")
            .with_header("Location", "https://uc.buaa.edu.cn/home")
            .with_set_cookie("CASTGC=TGT-existing; Path=/; Secure; HttpOnly"),
        HttpResponse::new(200, UC_ACTIVATION_URL, ""),
        uc_ok("sy2501001", "fixture"),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        empty_vault.clone(),
    );
    let outcome = service
        .sign_in("sy2501001", "unverified-pw", None, true)
        .await
        .unwrap();
    assert!(matches!(
        outcome,
        SessionOutcome::SignedIn {
            remembered: false,
            ..
        }
    ));
    assert!(empty_vault.names().is_empty());
    assert!(service.session_credentials().is_none());
}

#[tokio::test]
async fn cancelling_set_cookie_persist_keeps_purge_behind_blocking_worker() {
    use std::{
        future::{poll_fn, Future},
        sync::{mpsc, Arc, Mutex as StdMutex},
        task::Poll,
        time::Duration,
    };

    let vault = MemoryVault::default();
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(
        HttpResponse::new(200, "https://sso.buaa.edu.cn/refresh", "ok")
            .with_set_cookie("CASTGC=TGT-rotated; Path=/; Secure; HttpOnly"),
    );
    let (service, _) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .unwrap();

    let started = Arc::new(tokio::sync::Notify::new());
    let entered = Arc::clone(&started);
    let (release, receiver) = mpsc::channel();
    let receiver = StdMutex::new(Some(receiver));
    let vault_ref = Arc::clone(&service.vault);
    service.session.set_cookie_persistor(move |cookies| {
        let receiver = receiver.lock().unwrap().take()?;
        let mut record = vault_ref.load_session().unwrap().unwrap();
        record.cookies = cookies;
        let vault_ref = Arc::clone(&vault_ref);
        let entered = Arc::clone(&entered);
        Some(Box::pin(async move {
            tokio::task::spawn_blocking(move || {
                entered.notify_one();
                receiver.recv_timeout(Duration::from_secs(3)).unwrap();
                vault_ref.save_session(&record).unwrap();
            })
            .await
            .unwrap();
        }))
    });

    tokio::select! {
        res = service.session.send(HttpRequest::get("https://sso.buaa.edu.cn/refresh")) => {
            panic!("send returned before blocked cookie persist finished: {res:?}");
        }
        () = started.notified() => (),
    }
    service.sign_out().await;
    let mut purge = Box::pin(service.purge_credentials());
    assert!(
        poll_fn(|cx| Poll::Ready(purge.as_mut().poll(cx).is_pending())).await,
        "purge_credentials must wait for cancelled Set-Cookie blocking write"
    );
    release.send(()).unwrap();
    tokio::time::timeout(Duration::from_secs(3), purge)
        .await
        .unwrap();
    assert!(vault.load_session().unwrap().is_none());
    assert!(vault.names().is_empty());
}

#[tokio::test]
async fn lagging_purge_credentials_cannot_wipe_fast_relogin_with_new_account() {
    use std::{
        future::{poll_fn, Future},
        sync::{mpsc, Arc, Mutex as StdMutex},
        task::Poll,
        time::Duration,
    };

    // Case 1: fast sign_in(B) completes after sign_out(A) before purge_credentials runs.
    let vault = MemoryVault::default();
    let mut responses = login_chain("sy2501001", "user-a");
    responses.extend(login_chain("sy2501002", "user-b"));
    let (service, _) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "secret-a", None, true)
        .await
        .unwrap();
    service.sign_out().await;
    service
        .sign_in("sy2501002", "secret-b", None, true)
        .await
        .unwrap();
    service.purge_credentials().await;
    assert_eq!(service.status().account.as_deref(), Some("sy2501002"));
    assert_eq!(
        vault.load("sy2501002").unwrap().unwrap().password,
        "secret-b"
    );
    assert!(vault.load("sy2501001").unwrap().is_none());
    assert_eq!(
        vault
            .load_session()
            .unwrap()
            .expect("account B persisted session must survive")
            .account,
        "sy2501002"
    );

    // Case 2: purge_credentials already started and paused on drain_cookie_writes
    // before account B authenticates and advances identity.generation.
    let vault = MemoryVault::default();
    let mut responses = login_chain("sy2501001", "user-a");
    responses.push(
        HttpResponse::new(200, "https://sso.buaa.edu.cn/refresh", "ok")
            .with_set_cookie("CASTGC=TGT-a-rotated; Path=/; Secure; HttpOnly"),
    );
    let (service, _) = build_service(responses, vault.clone());
    service
        .sign_in("sy2501001", "secret-a", None, true)
        .await
        .unwrap();

    let started = Arc::new(tokio::sync::Notify::new());
    let entered = Arc::clone(&started);
    let (release, receiver) = mpsc::channel();
    let receiver = StdMutex::new(Some(receiver));
    let vault_ref = Arc::clone(&service.vault);
    service.session.set_cookie_persistor(move |cookies| {
        let receiver = receiver.lock().unwrap().take()?;
        let mut record = vault_ref.load_session().unwrap().unwrap();
        record.cookies = cookies;
        let vault_ref = Arc::clone(&vault_ref);
        let entered = Arc::clone(&entered);
        Some(Box::pin(async move {
            tokio::task::spawn_blocking(move || {
                entered.notify_one();
                receiver.recv_timeout(Duration::from_secs(3)).unwrap();
                vault_ref.save_session(&record).unwrap();
            })
            .await
            .unwrap();
        }))
    });

    tokio::select! {
        _ = service.session.send(HttpRequest::get("https://sso.buaa.edu.cn/refresh")) => {
            panic!("should still be blocked on cookie write");
        }
        () = started.notified() => (),
    }

    service.sign_out().await;
    let mut lagging_purge = Box::pin(service.purge_credentials());
    assert!(
        poll_fn(|cx| Poll::Ready(lagging_purge.as_mut().poll(cx).is_pending())).await,
        "purge pauses on drain_cookie_writes after taking pending_purge"
    );

    // Account B saves its credential and advances identity.generation before purge resumes.
    vault
        .save(
            "sy2501002",
            &Credentials {
                username: "sy2501002".into(),
                password: "secret-b".into(),
                captcha_text: None,
            },
        )
        .unwrap();
    service.set_authenticated(
        "sy2501002".into(),
        UserProfile {
            school_id: "sy2501002".into(),
            name: "user-b".into(),
        },
    );

    release.send(()).unwrap();
    tokio::time::timeout(Duration::from_secs(3), lagging_purge)
        .await
        .unwrap();

    // Generation moved past A's sign-out, so lagging purge must NOT wipe B's vault or session.
    assert_eq!(service.status().account.as_deref(), Some("sy2501002"));
    assert_eq!(
        vault.load("sy2501002").unwrap().unwrap().password,
        "secret-b"
    );
    assert!(vault.load_session().unwrap().is_some());
}

#[tokio::test]
async fn vault_without_session_persistence_skips_cookie_saves() {
    struct DesktopLikeVault(MemoryVault);
    impl CredentialSource for DesktopLikeVault {
        fn load(&self, account: &str) -> Result<Option<Credentials>, crate::AppError> {
            self.0.load(account)
        }
    }
    impl CredentialVault for DesktopLikeVault {
        fn supports_session_persistence(&self) -> bool {
            false
        }
        fn save(&self, account: &str, credentials: &Credentials) -> Result<(), crate::AppError> {
            self.0.save(account, credentials)
        }
        fn delete(&self, account: &str) -> Result<(), crate::AppError> {
            self.0.delete(account)
        }
        fn accounts(&self) -> Result<Vec<String>, crate::AppError> {
            self.0.accounts()
        }
        fn save_session(&self, _: &PersistedSession) -> Result<(), crate::AppError> {
            panic!("save_session must not be called when supports_session_persistence is false")
        }
        fn load_session(&self) -> Result<Option<PersistedSession>, crate::AppError> {
            panic!("load_session must not be called when supports_session_persistence is false")
        }
        fn delete_session(&self) -> Result<(), crate::AppError> {
            panic!("delete_session must not be called when supports_session_persistence is false")
        }
    }

    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(
        HttpResponse::new(200, "https://sso.buaa.edu.cn/refresh", "ok")
            .with_set_cookie("CASTGC=TGT-2; Path=/; Secure"),
    );
    let transport = MockTransport::with_responses(responses);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        DesktopLikeVault(MemoryVault::default()),
    );
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .unwrap();
    service
        .session
        .send(HttpRequest::get("https://sso.buaa.edu.cn/refresh"))
        .await
        .unwrap();
    assert_eq!(service.status().account.as_deref(), Some("sy2501001"));
}

#[tokio::test]
async fn silent_login_valid_uc_cooldown_is_short_not_60s() {
    use std::time::{Duration, Instant};
    let (service, _) = recovery_failure_service();
    *service.automatic_login_failure.lock() = Some((
        Instant::now() - Duration::from_secs(6),
        crate::AppError::module_auth_required(),
    ));
    assert!(
        service.check_automatic_login_failure().is_ok(),
        "ModuleAuthRequired must not block global silent_login for 60s"
    );
    *service.automatic_login_failure.lock() = Some((
        Instant::now() - Duration::from_secs(6),
        crate::AppError::unavailable(),
    ));
    assert!(
        service.check_automatic_login_failure().is_err(),
        "ServiceUnavailable keeps the 60s cooldown"
    );
}

#[tokio::test]
async fn persist_active_session_serializes_with_drain_cookie_writes() {
    use std::{
        future::{poll_fn, Future},
        sync::{mpsc, Arc, Mutex as StdMutex},
        task::Poll,
        time::Duration,
    };

    struct BlockingSessionVault {
        inner: MemoryVault,
        started: Arc<tokio::sync::Notify>,
        release: StdMutex<Option<mpsc::Receiver<()>>>,
    }
    impl CredentialSource for BlockingSessionVault {
        fn load(&self, account: &str) -> Result<Option<Credentials>, crate::AppError> {
            self.inner.load(account)
        }
    }
    impl CredentialVault for BlockingSessionVault {
        fn save(&self, account: &str, credentials: &Credentials) -> Result<(), crate::AppError> {
            self.inner.save(account, credentials)
        }
        fn delete(&self, account: &str) -> Result<(), crate::AppError> {
            self.inner.delete(account)
        }
        fn accounts(&self) -> Result<Vec<String>, crate::AppError> {
            self.inner.accounts()
        }
        fn save_session(&self, session: &PersistedSession) -> Result<(), crate::AppError> {
            if let Some(rx) = self.release.lock().unwrap().take() {
                self.started.notify_one();
                rx.recv_timeout(Duration::from_secs(3)).unwrap();
            }
            self.inner.save_session(session)
        }
        fn load_session(&self) -> Result<Option<PersistedSession>, crate::AppError> {
            self.inner.load_session()
        }
        fn delete_session(&self) -> Result<(), crate::AppError> {
            self.inner.delete_session()
        }
    }

    let started = Arc::new(tokio::sync::Notify::new());
    let (tx, rx) = mpsc::channel();
    let inner = MemoryVault::default();
    let vault = BlockingSessionVault {
        inner: inner.clone(),
        started: Arc::clone(&started),
        release: StdMutex::new(Some(rx)),
    };
    let service = SchoolClient::new(
        crate::auth::session::Session::new(MockTransport::default()),
        vault,
    );
    service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "fixture".into(),
        },
    );

    // Drop persist_active_session once the blocking worker enters save_session.
    tokio::select! {
        res = service.persist_active_session() => panic!("should block in save_session: {res:?}"),
        () = started.notified() => (),
    }
    let mut drain = Box::pin(service.session.drain_cookie_writes());
    assert!(
        poll_fn(|cx| Poll::Ready(drain.as_mut().poll(cx).is_pending())).await,
        "drain_cookie_writes must wait for persist_active_session's blocking save"
    );
    tx.send(()).unwrap();
    tokio::time::timeout(Duration::from_secs(3), drain)
        .await
        .unwrap();
    assert!(inner.load_session().unwrap().is_some());
}
