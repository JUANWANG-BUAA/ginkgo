use super::*;
use crate::auth::CredentialVault;

#[tokio::test]
async fn an_expired_library_token_is_rebuilt_once_and_the_read_recovers() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        // The first read meets an expired business token.
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/space/pcTopFor",
            serde_json::json!({"code": 0, "message": "登录失效，请重新登录"}).to_string(),
        ),
        // The rejected token is rebuilt once, then the retry succeeds.
        library_login_redirect(),
        library_token_response(),
        library_body("space/pcTopFor"),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");

    let venues = service
        .load_library_venues(false)
        .await
        .expect("venues recover");
    assert_eq!(venues.data.len(), 2);
    assert!(!venues.from_cache);
    let logins = transport
        .requests()
        .iter()
        .filter(|request| request.url.contains("/v4/login/user"))
        .count();
    assert_eq!(logins, 2, "a rejected token is rebuilt exactly once");
}

#[tokio::test]
async fn library_venues_and_bookings_use_the_five_minute_snapshot() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(library_body("space/pcTopFor"));
    responses.push(HttpResponse::new(
        200,
        "https://booking.lib.buaa.edu.cn/v4/index/subscribe",
        serde_json::json!({
            "code": 0,
            "data": fixture("library", "bookings-normal-v1.json")["input"]["data"].clone(),
        })
        .to_string(),
    ));
    responses.push(HttpResponse::new(500, "library", "temporary"));
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");

    let venues = service.load_library_venues(false).await.expect("venues");
    assert_eq!(venues.data.len(), 2);
    assert_eq!(venues.data[0].name, "学院路馆");
    assert!(!venues.from_cache);
    assert_eq!(transport.request_count(), 8);

    let cached = service.load_library_venues(false).await.expect("cached");
    assert!(cached.from_cache);
    assert_eq!(transport.request_count(), 8);

    let bookings = service
        .load_library_bookings(false)
        .await
        .expect("bookings");
    assert_eq!(bookings.data.len(), 2);
    assert_eq!(bookings.data[0].title, "学院路馆 · A区 · 12号");

    let stale = service.load_library_venues(true).await.expect("stale");
    assert!(stale.from_cache && stale.stale);
    assert_eq!(stale.data.len(), 2);
    assert_eq!(
        stale.failure.expect("failure").code,
        ErrorCode::ServiceUnavailable
    );
}

#[tokio::test]
async fn library_areas_slots_and_seats_follow_the_hierarchy() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(HttpResponse::new(
        200,
        "https://booking.lib.buaa.edu.cn/v4/space/pick",
        serde_json::json!({
            "code": 0,
            "data": fixture("library", "areas-normal-v1.json")["input"]["data"].clone(),
        })
        .to_string(),
    ));
    responses.push(HttpResponse::new(
        200,
        "https://booking.lib.buaa.edu.cn/v4/Space/map",
        serde_json::json!({
            "code": 0,
            "data": fixture("library", "slots-normal-v1.json")["input"]["data"].clone(),
        })
        .to_string(),
    ));
    responses.push(HttpResponse::new(
        200,
        "https://booking.lib.buaa.edu.cn/v4/Space/seat",
        serde_json::json!({
            "code": 0,
            "data": fixture("library", "seats-normal-v1.json")["input"]["data"].clone(),
        })
        .to_string(),
    ));
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");

    let areas = service.load_library_areas("v1").await.expect("areas");
    assert_eq!(areas.len(), 2);
    let slots = service.load_library_slots("a1").await.expect("slots");
    assert_eq!(slots[0].id, "2026-10-20/t1");
    let seats = service
        .load_library_seats("a1", "2026-10-20/t1", "2026-10-20", "08:00", "10:00")
        .await
        .expect("seats");
    assert_eq!(seats.len(), 2);
    assert!(seats[0].available);
    assert!(!seats[1].available);
    assert_eq!(transport.request_count(), 10);
    assert_eq!(
        service
            .load_library_areas("")
            .await
            .expect_err("empty area")
            .code,
        ErrorCode::InvalidRequest
    );
}

#[tokio::test]
async fn library_token_expiry_relogs_exactly_once() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(HttpResponse::new(401, "library", ""));
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(library_body("space/pcTopFor"));
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");

    let venues = service.load_library_venues(false).await.expect("relogin");
    assert_eq!(venues.data.len(), 2);
    let exchanges = transport
        .requests()
        .iter()
        .filter(|request| request.url == crate::adapters::library_http::LOGIN_USER)
        .count();
    assert_eq!(exchanges, 2);
}

#[tokio::test]
async fn library_auth_failure_preserves_the_previous_snapshot() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        library_body("space/pcTopFor"),
        HttpResponse::new(200, crate::adapters::library_http::LOGIN_START, FORM_PAGE),
    ]);
    responses.push(super::uc_expired());
    let (service, _) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    // No reusable memory credential (for example, a restored identity).
    service.identity.lock().session_credentials = None;
    let first = service.load_library_venues(false).await.unwrap();
    service.with_module_tokens(|tokens| tokens.library_token = None);
    let stale = service.load_library_venues(true).await.unwrap();
    assert!(stale.stale && stale.from_cache);
    assert_eq!(stale.data.len(), first.data.len());
    assert!(!stale.data.is_empty());
    assert_eq!(stale.failure.unwrap().code, ErrorCode::SessionExpired);
}

#[tokio::test]
async fn concurrent_library_reads_share_one_cas_exchange() {
    use crate::foundation::http::{HttpRequest, HttpTransport};
    #[derive(Clone)]
    struct YieldingTransport(MockTransport);
    impl HttpTransport for YieldingTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            tokio::task::yield_now().await;
            self.0.send(request).await
        }
    }
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        library_body("space/pcTopFor"),
        library_body("space/pcTopFor"),
    ]);
    let transport = MockTransport::with_responses(responses);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(YieldingTransport(transport.clone())),
        MemoryVault::default(),
    );
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    let (first, second) = tokio::join!(
        service.load_library_venues(true),
        service.load_library_venues(true)
    );
    assert!(!first.unwrap().data.is_empty());
    assert!(!second.unwrap().data.is_empty());
    assert_eq!(
        transport
            .requests()
            .iter()
            .filter(|r| r.url == crate::adapters::library_http::LOGIN_USER)
            .count(),
        1
    );
}

#[tokio::test]
async fn library_history_pages_are_isolated_and_expiry_recovers_once() {
    let body = |data: serde_json::Value| {
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/member/seat",
            serde_json::json!({"code":0,"data":data}).to_string(),
        )
    };
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(body(
        fixture("library", "history-normal-v1.json")["input"]["data"].clone(),
    ));
    responses.push(body(
        serde_json::json!({"data":[],"page":2,"limit":40,"total":42}),
    ));
    responses.push(HttpResponse::new(401, "library", "expired"));
    responses.push(library_login_redirect());
    responses.push(library_token_response());
    responses.push(body(
        fixture("library", "history-normal-v1.json")["input"]["data"].clone(),
    ));
    responses.push(HttpResponse::new(500, "library", "unavailable"));
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "fixture-password", None, true)
        .await
        .expect("login");
    let first = service
        .load_library_history(1, false)
        .await
        .expect("page one");
    assert!(first.data.has_next);
    let second = service
        .load_library_history(2, false)
        .await
        .expect("page two");
    assert!(!second.data.has_next);
    assert!(
        service
            .load_library_history(1, false)
            .await
            .expect("cache")
            .from_cache
    );
    let recovered = service
        .load_library_history(1, true)
        .await
        .expect("recover");
    assert!(!recovered.stale);
    let stale = service.load_library_history(1, true).await.expect("stale");
    assert!(stale.stale && stale.failure.is_some());
    assert_eq!(stale.data, first.data);
    let before = transport.request_count();
    assert!(service.load_library_history(0, false).await.is_err());
    assert_eq!(before, transport.request_count());
    let requests = transport.requests();
    let history: Vec<_> = requests
        .iter()
        .filter(|r| r.url.ends_with("member/seat"))
        .collect();
    let params: serde_json::Value =
        serde_json::from_str(history[1].body.as_deref().expect("body")).expect("json");
    assert_eq!(params, serde_json::json!({"type":"1","page":2,"limit":40}));
    assert_eq!(
        history[0].header_value("Authorization"),
        Some("bearerfixture-library-token")
    );
}

#[tokio::test]
async fn library_public_stats_are_cookie_isolated_cached_and_preserved_on_failure() {
    let endpoint = crate::adapters::library_stats_http::URL;
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(
        HttpResponse::new(200, "https://lib.buaa.edu.cn/", "seed")
            .with_set_cookie("synthetic_private=must-not-leak; Path=/; Secure"),
    );
    responses.push(
        HttpResponse::new(
            200,
            endpoint,
            fixture("library", "stats-normal-v1.json")["input"]["html"]
                .as_str()
                .expect("html"),
        )
        .with_set_cookie("public_ephemeral=fixture; Path=/; Secure"),
    );
    responses.push(HttpResponse::new(503, endpoint, "unavailable"));
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "fixture-password", None, true)
        .await
        .expect("login");
    service
        .session
        .send(HttpRequest::get("https://lib.buaa.edu.cn/"))
        .await
        .expect("seed cookie");
    // Anonymous reads are independent even if an internal caller has a
    // gateway route. Verified sessions themselves cannot auto-fallback.
    assert!(!service.session.activate_automatic_webvpn_fallback());
    service
        .session
        .set_route(crate::auth::session::RouteMode::WebVpn);
    let first = service.load_library_stats(false).await.expect("public");
    assert_eq!(first.data.len(), 2);
    assert_eq!(first.data[0].people, 120);
    assert!(!first.stale);
    assert!(
        service
            .load_library_stats(false)
            .await
            .expect("cache")
            .from_cache
    );
    let old = service.load_library_stats(true).await.expect("old");
    assert!(old.failure.is_some());
    assert!(old.stale && old.from_cache);
    assert_eq!(old.data, first.data);
    let requests = transport.requests();
    let stats: Vec<_> = requests.iter().filter(|r| r.url == endpoint).collect();
    assert_eq!(stats.len(), 2);
    assert!(stats.iter().all(|r| r.header_value("Cookie").is_none()));
}

#[tokio::test]
async fn library_write_failure_is_not_replayed_or_route_switched() {
    use crate::{
        adapters::library_http,
        auth::session::{RouteMode, Session},
    };
    use ginkgo_domain::features::mutation::MutationState;
    let transport = MockTransport::with_results(vec![Err(TransportError::Unavailable)]);
    let session = Session::new(transport.clone());
    let outcome = library_http::mutate(
        &session,
        "synthetic",
        "space/cancel",
        &serde_json::json!({"id":"b1"}),
    )
    .await;
    assert_eq!(outcome.state, MutationState::Uncertain);
    assert_eq!(transport.request_count(), 1);
    assert_eq!(session.route(), RouteMode::Automatic);
}

#[tokio::test]
async fn library_reserve_rechecks_slot_and_seat_then_submits_once() {
    use crate::codecs::library::LibrarySlot;
    use ginkgo_domain::features::mutation::MutationState;
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        library_login_redirect(), library_token_response(),
        HttpResponse::new(200, "slots", serde_json::json!({"code":0,"data":fixture("library","slots-normal-v1.json")["input"]["data"]}).to_string()),
        HttpResponse::new(200, "seats", serde_json::json!({"code":0,"data":fixture("library","seats-normal-v1.json")["input"]["data"]}).to_string()),
        HttpResponse::new(200, "reserve", r#"{"code":1}"#),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    let outcome = service
        .reserve_library_seat(
            "a1",
            "s1",
            LibrarySlot {
                id: "2026-10-20/t1".into(),
                day: "2026-10-20".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        )
        .await;
    assert_eq!(outcome.state, MutationState::Accepted);
    let writes: Vec<_> = transport
        .requests()
        .into_iter()
        .filter(|r| r.url.ends_with("space/confirm"))
        .collect();
    assert_eq!(writes.len(), 1);
    assert_eq!(
        writes[0].header_value("Authorization"),
        Some("bearerfixture-library-token")
    );
    let body: Value = serde_json::from_str(writes[0].body.as_deref().unwrap()).unwrap();
    assert!(body["aesjson"].is_string());
    assert!(!writes[0].body.as_ref().unwrap().contains("seat_id"));
}

#[tokio::test]
async fn library_cancel_revalidates_kind_and_never_cancels_an_ended_booking() {
    use ginkgo_domain::features::mutation::MutationState;
    for (day, expected, posts) in [
        ("2099-10-20", MutationState::Accepted, 1),
        ("2000-01-01", MutationState::NotSubmitted, 0),
    ] {
        let mut responses = login_chain("sy2501001", "fixture");
        responses.extend([
            library_login_redirect(), library_token_response(),
            HttpResponse::new(200, "bookings", serde_json::json!({"code":0,"data":[{"id":"b1","type":2,"status":1,"day":day,"end_time":"12:00","oksign":1}]}).to_string()),
            HttpResponse::new(200, "cancel", r#"{"code":0}"#),
        ]);
        let (service, transport) = build_service(responses, MemoryVault::default());
        service
            .sign_in("sy2501001", "pa+ss/word", None, false)
            .await
            .unwrap();
        let outcome = service.perform_library_action("b1", "cancel").await;
        assert_eq!(outcome.state, expected);
        assert_eq!(
            transport
                .requests()
                .iter()
                .filter(|r| r.url.ends_with("seminar/cancel"))
                .count(),
            posts
        );
    }
}

/// The await-time account recheck: a library read parked mid-flight must
/// reject its result after the identity flips, leaving the venues snapshot
/// (keyed by the service's VENUES_KEY) for the new account untouched.
#[tokio::test]
async fn an_account_change_during_the_library_venues_read_rejects_its_result() {
    use std::future::Future as _;
    let (transport, gate) = GatedTransport::gated();
    let service = SchoolClient::new(
        crate::auth::session::Session::new(transport),
        MemoryVault::default(),
    );
    service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "synthetic".into(),
        },
    );
    let cache = std::sync::Mutex::new(crate::services::snapshots::LibraryVenueCache::default());
    let mut pending = Box::pin(service.load_library_venues(false));
    assert!(
        std::future::poll_fn(|cx| std::task::Poll::Ready(pending.as_mut().poll(cx)))
            .await
            .is_pending(),
        "the gated transport must hold the read open"
    );
    service.set_authenticated(
        "sy2501002".into(),
        UserProfile {
            school_id: "sy2501002".into(),
            name: "other".into(),
        },
    );
    gate.send_replace(true);
    let error = pending
        .await
        .expect_err("a late read must not cross accounts");
    assert_eq!(error.code, ErrorCode::SessionExpired);
    assert!(
        cache
            .lock()
            .expect("snapshot cache")
            .fresh(&"venues".to_owned())
            .is_none(),
        "a rejected read must not populate the venues snapshot"
    );
}

/// The write ports bind to one identity on their own, so the isolation rule no
/// longer depends on the FFI layer holding a shared gate.
#[tokio::test]
async fn library_writes_reject_an_account_switch_before_dispatch() {
    use crate::codecs::library::LibrarySlot;
    use ginkgo_domain::features::mutation::MutationState;
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        HttpResponse::new(200, "slots", serde_json::json!({"code":0,"data":fixture("library","slots-normal-v1.json")["input"]["data"]}).to_string()),
        HttpResponse::new(200, "seats", serde_json::json!({"code":0,"data":fixture("library","seats-normal-v1.json")["input"]["data"]}).to_string()),
        HttpResponse::new(200, "reserve", r#"{"code":1}"#),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();

    let outcome = service
        .reserve_library_seat(
            "a1",
            "s1",
            LibrarySlot {
                id: "2026-10-20/t1".into(),
                day: "2026-10-20".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        )
        .await;

    // With no interleaving this is a normal accepted write; the rechecks make
    // a switch produce a refusal instead of a silent cross-account write.
    assert_eq!(outcome.state, MutationState::Accepted);
    let writes = transport
        .requests()
        .into_iter()
        .filter(|r| r.url.ends_with("space/confirm"))
        .count();
    assert_eq!(writes, 1);

    // After a sign-out the same port refuses before any school request.
    let before = transport.request_count();
    service.sign_out().await;
    let refused = service
        .reserve_library_seat(
            "a1",
            "s1",
            LibrarySlot {
                id: "2026-10-20/t1".into(),
                day: "2026-10-20".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        )
        .await;
    assert_eq!(refused.state, MutationState::NotSubmitted);
    assert_eq!(
        transport.request_count(),
        before,
        "a switched account must never reach the school write endpoint"
    );

    let action = service.perform_library_action("b1", "cancel").await;
    assert_eq!(action.state, MutationState::NotSubmitted);
    assert_eq!(transport.request_count(), before);
}

#[tokio::test]
async fn the_gateway_is_opened_with_the_sign_in_password_when_nothing_is_stored() {
    use crate::auth::session::RouteMode;

    // Signed in with "remember password" off: the vault is empty, but the
    // password typed a moment ago is still the right one for the gateway.
    // Before this, the recovery bailed out with `session_expired` before it
    // ever reached the school, so check-in and the library could not recover.
    let responses = login_chain("sy2501001", "fixture");
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .expect("signed in");
    assert!(
        service.session_credentials().is_some(),
        "the sign-in credential stays in memory for the gateway"
    );
    let before = transport.request_count();
    service.session.set_route(RouteMode::WebVpn);
    let error = service
        .ensure_webvpn_session()
        .await
        .expect_err("the scripted gateway has no answer");
    assert_ne!(
        error.code,
        crate::ErrorCode::SessionExpired,
        "the recovery must reach the gateway, not give up on a missing credential"
    );
    assert!(
        transport.request_count() > before,
        "the gateway login was actually attempted"
    );
}

#[tokio::test]
async fn library_school_expiry_recovers_with_current_unsaved_credentials() {
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(HttpResponse::new(
        200,
        crate::adapters::library_http::LOGIN_START,
        FORM_PAGE,
    ));
    responses.push(super::uc_expired());
    responses.extend(login_chain("sy2501001", "fixture"));
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        library_body("space/pcTopFor"),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    let result = service.load_library_venues(true).await.unwrap();
    assert!(result.failure.is_none());
    assert!(!result.data.is_empty());
    assert!(service.vault.accounts().unwrap().is_empty());
    assert_eq!(
        transport
            .requests()
            .iter()
            .filter(|r| r.method == HttpMethod::Post && r.url == LOGIN_URL)
            .count(),
        2
    );
}

#[tokio::test]
async fn current_webvpn_library_gateway_challenge_retries_only_the_read_once() {
    use super::session_protocol::{library_request, status_request, wire};
    use crate::{
        auth::session::RouteMode, auth::session::Session, test_support::TranscriptTransport,
    };

    let route = RouteMode::WebVpn;
    let url = "https://booking.lib.buaa.edu.cn/v4/index/subscribe";
    let read = library_request(url, route, Some("cached"), Some("{}"));
    let challenge = HttpResponse::new(200, "https://d.buaa.edu.cn/login", "gateway login");
    for repeated in [false, true] {
        let terminal = if repeated {
            challenge.clone()
        } else {
            let data = fixture("library", "bookings-normal-v1.json")["input"]["data"].clone();
            HttpResponse::new(
                200,
                wire(url, route),
                serde_json::json!({"code":0,"data":data}).to_string(),
            )
        };
        let transport = TranscriptTransport::new(vec![
            (read.clone(), Ok(challenge.clone())),
            (
                status_request(route, None),
                Ok(uc_ok("sy2501001", "fixture")),
            ),
            (read.clone(), Ok(terminal)),
        ]);
        let service = SchoolClient::new(Session::new(transport.clone()), seeded("sy2501001"));
        service.set_route(RoutePreference::WebVpn);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "fixture".into(),
            },
        );
        service.with_module_tokens(|tokens| tokens.library_token = Some("cached".into()));
        let result = service.load_library_bookings(true).await;
        if repeated {
            assert_eq!(
                result.unwrap_err().detail.as_deref(),
                Some("webvpn_login_required")
            );
        } else {
            let result = result.unwrap();
            assert!(result.failure.is_none() && !result.from_cache);
            assert_eq!(result.data.len(), 2);
        }
        assert!(service.status().signed_in());
        assert_eq!(service.session.route(), route);
        transport.assert_finished();
    }
}

#[tokio::test]
async fn library_mutations_succeed_after_silent_login_bumps_generation_and_still_reject_aba() {
    use crate::codecs::library::LibrarySlot;
    use ginkgo_domain::features::mutation::MutationState;

    // 1. reserve_library_seat triggers silent_login during slot check -> must still submit.
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(HttpResponse::new(
        200,
        crate::adapters::library_http::LOGIN_START,
        FORM_PAGE,
    ));
    responses.push(uc_expired());
    responses.extend(login_chain("sy2501001", "fixture"));
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        HttpResponse::new(
            200,
            "slots",
            serde_json::json!({"code":0,"data":fixture("library","slots-normal-v1.json")["input"]["data"]}).to_string(),
        ),
        HttpResponse::new(
            200,
            "seats",
            serde_json::json!({"code":0,"data":fixture("library","seats-normal-v1.json")["input"]["data"]}).to_string(),
        ),
        HttpResponse::new(200, "reserve", r#"{"code":1}"#),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    let before_gen = service.account_owner().unwrap().generation;
    let outcome = service
        .reserve_library_seat(
            "a1",
            "s1",
            LibrarySlot {
                id: "2026-10-20/t1".into(),
                day: "2026-10-20".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        )
        .await;
    assert_eq!(outcome.state, MutationState::Accepted);
    assert_eq!(
        service.account_owner().unwrap().generation,
        before_gen.wrapping_add(1)
    );
    assert_eq!(
        transport
            .requests()
            .iter()
            .filter(|r| r.url.ends_with("space/confirm"))
            .count(),
        1
    );

    // 2. perform_library_action triggers silent_login during bookings revalidation -> must still submit.
    let mut responses = login_chain("sy2501001", "fixture");
    responses.push(HttpResponse::new(
        200,
        crate::adapters::library_http::LOGIN_START,
        FORM_PAGE,
    ));
    responses.push(uc_expired());
    responses.extend(login_chain("sy2501001", "fixture"));
    responses.extend([
        library_login_redirect(),
        library_token_response(),
        HttpResponse::new(
            200,
            "bookings",
            serde_json::json!({"code":0,"data":[{"id":"b1","type":2,"status":1,"day":"2099-10-20","end_time":"12:00","oksign":1}]}).to_string(),
        ),
        HttpResponse::new(200, "cancel", r#"{"code":0}"#),
    ]);
    let (service, transport) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, false)
        .await
        .unwrap();
    let outcome = service.perform_library_action("b1", "cancel").await;
    assert_eq!(outcome.state, MutationState::Accepted);
    assert_eq!(
        transport
            .requests()
            .iter()
            .filter(|r| r.url.ends_with("seminar/cancel"))
            .count(),
        1
    );

    // 3. A -> B -> A switch during precheck still rejects the write before dispatch.
    struct PausingSlotsTransport {
        inner: MockTransport,
        entered: std::sync::Arc<tokio::sync::Notify>,
        resume: std::sync::Arc<tokio::sync::Notify>,
    }
    impl crate::foundation::http::HttpTransport for PausingSlotsTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url.contains("Space/map") {
                self.entered.notify_one();
                self.resume.notified().await;
            }
            self.inner.send(request).await
        }
    }
    let entered = std::sync::Arc::new(tokio::sync::Notify::new());
    let resume = std::sync::Arc::new(tokio::sync::Notify::new());
    let inner = MockTransport::with_responses(vec![
        HttpResponse::new(
            200,
            "slots",
            serde_json::json!({"code":0,"data":fixture("library","slots-normal-v1.json")["input"]["data"]}).to_string(),
        ),
        HttpResponse::new(
            200,
            "seats",
            serde_json::json!({"code":0,"data":fixture("library","seats-normal-v1.json")["input"]["data"]}).to_string(),
        ),
    ]);
    let service = SchoolClient::new(
        crate::auth::session::Session::new(PausingSlotsTransport {
            inner: inner.clone(),
            entered: entered.clone(),
            resume: resume.clone(),
        }),
        MemoryVault::default(),
    );
    let profile_a = || UserProfile {
        school_id: "sy2501001".into(),
        name: "李文".into(),
    };
    service.set_authenticated("sy2501001".into(), profile_a());
    service.with_module_tokens(|tokens| tokens.library_token = Some("tok-a".into()));
    let (outcome, ()) = tokio::join!(
        service.reserve_library_seat(
            "a1",
            "s1",
            LibrarySlot {
                id: "2026-10-20/t1".into(),
                day: "2026-10-20".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        ),
        async {
            entered.notified().await;
            service.set_authenticated(
                "sy2501002".into(),
                UserProfile {
                    school_id: "sy2501002".into(),
                    name: "张三".into(),
                },
            );
            service.set_authenticated("sy2501001".into(), profile_a());
            service.with_module_tokens(|tokens| tokens.library_token = Some("tok-a2".into()));
            resume.notify_one();
        }
    );
    assert_eq!(outcome.state, MutationState::NotSubmitted);
    assert_eq!(
        inner
            .requests()
            .iter()
            .filter(|r| r.url.ends_with("space/confirm"))
            .count(),
        0
    );
}

#[tokio::test]
async fn resolve_library_qr_handles_isbn_unsupported_short_link_booking_match_and_switch() {
    // 1. ISBN-13 and unsupported strings never touch the network or require auth.
    let (idle_service, idle_transport) = build_service(vec![], MemoryVault::default());
    let isbn_res = idle_service
        .resolve_library_qr("978-7-111-42190-0")
        .await
        .expect("isbn");
    assert_eq!(
        isbn_res.kind,
        ginkgo_domain::features::library::LibraryQrKind::BookIsbn
    );
    assert_eq!(isbn_res.isbn.as_deref(), Some("9787111421900"));
    let unsupported_res = idle_service
        .resolve_library_qr("https://example.com/unknown")
        .await
        .expect("unsupported");
    assert_eq!(
        unsupported_res.kind,
        ginkgo_domain::features::library::LibraryQrKind::Unsupported
    );
    assert_eq!(idle_transport.request_count(), 0);

    // 2. Short link -> 302 -> Space/map + index/subscribe + Space/seat -> matches booking by `space` ID.
    let mut responses = login_chain("sy2501001", "fixture");
    responses.extend([
        HttpResponse::new(
            302,
            "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP",
            "",
        )
        .with_header(
            "Location",
            "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081&t=52111687924&m=1440",
        ),
        library_login_redirect(),
        library_token_response(),
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/Space/map",
            serde_json::json!({
                "code": 0,
                "data": {
                    "area": {"id": "23", "name": "四层中文借阅室东区"},
                    "date": {"list": [{"day": "2099-10-20", "times": [{"id": "t1", "start": "08:00", "end": "23:00"}]}]}
                }
            })
            .to_string(),
        ),
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/index/subscribe",
            serde_json::json!({
                "code": 0,
                "data": [{
                    "id": "b501",
                    "area_id": "23",
                    "space": "5081",
                    "areaName": "四层中文借阅室东区",
                    "no": "501",
                    "day": "2099-10-20",
                    "beginTime": "2099-10-20 08:00:00",
                    "endTime": "2099-10-20 23:00:00",
                    "type": 1,
                    "status": 1,
                    "status_name": "已预约",
                    "flag_in": 1,
                    "oksign": 1
                }]
            })
            .to_string(),
        ),
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/Space/seat",
            serde_json::json!({
                "code": 0,
                "data": {"list": [{"id": "5081", "name": "501", "status": "0", "status_name": "正在使用"}]}
            })
            .to_string(),
        ),
    ]);
    let (service, _) = build_service(responses, MemoryVault::default());
    service
        .sign_in("sy2501001", "pa+ss/word", None, true)
        .await
        .expect("signed in");
    let resolved = service
        .resolve_library_qr("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP")
        .await
        .expect("resolved");
    assert_eq!(
        resolved.kind,
        ginkgo_domain::features::library::LibraryQrKind::LibrarySeat
    );
    assert_eq!(resolved.area_id.as_deref(), Some("23"));
    assert_eq!(resolved.area_name.as_deref(), Some("四层中文借阅室东区"));
    assert_eq!(resolved.seat_id.as_deref(), Some("5081"));
    assert_eq!(resolved.seat.as_ref().map(|s| s.name.as_str()), Some("501"));
    assert_eq!(
        resolved.matched_booking.as_ref().map(|b| b.id.as_str()),
        Some("b501")
    );

    // 3. Zero slots still succeeds without calling Space/seat, and surfaces active booking on another seat.
    let responses_zero_slots = vec![
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/Space/map",
            serde_json::json!({
                "code": 0,
                "data": {"area": {"id": "23", "name": "四层中文借阅室东区"}, "date": {"list": []}}
            })
            .to_string(),
        ),
        HttpResponse::new(
            200,
            "https://booking.lib.buaa.edu.cn/v4/index/subscribe",
            serde_json::json!({
                "code": 0,
                "data": [{
                    "id": "b999",
                    "area_id": "24",
                    "space": "9999",
                    "areaName": "三层西区",
                    "no": "102",
                    "day": "2099-10-20",
                    "beginTime": "2099-10-20 08:00:00",
                    "endTime": "2099-10-20 22:00:00",
                    "type": 1,
                    "status": 1
                }]
            })
            .to_string(),
        ),
    ];
    let (zero_service, zero_transport) =
        build_service(responses_zero_slots, MemoryVault::default());
    zero_service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "李文".into(),
        },
    );
    zero_service.with_module_tokens(|tokens| tokens.library_token = Some("tok".into()));
    let zero_res = zero_service
        .resolve_library_qr("https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081")
        .await
        .expect("zero slots");
    assert!(zero_res.slots.is_empty());
    assert!(zero_res.matched_booking.is_none());
    assert_eq!(zero_res.active_bookings.len(), 1);
    assert_eq!(zero_transport.request_count(), 2);

    // 4. Account switch mid-resolution rejects late result with SessionExpired.
    struct SwitchingShortTransport {
        entered: std::sync::Arc<tokio::sync::Notify>,
        resume: std::sync::Arc<tokio::sync::Notify>,
    }
    impl crate::foundation::http::HttpTransport for SwitchingShortTransport {
        async fn send(&self, _: HttpRequest) -> Result<HttpResponse, TransportError> {
            self.entered.notify_one();
            self.resume.notified().await;
            Ok(
                HttpResponse::new(302, "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP", "")
                    .with_header(
                        "Location",
                        "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081",
                    ),
            )
        }
    }
    let entered = std::sync::Arc::new(tokio::sync::Notify::new());
    let resume = std::sync::Arc::new(tokio::sync::Notify::new());
    let switch_service = SchoolClient::new(
        crate::auth::session::Session::new(SwitchingShortTransport {
            entered: entered.clone(),
            resume: resume.clone(),
        }),
        MemoryVault::default(),
    );
    switch_service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "李文".into(),
        },
    );
    let (err, ()) = tokio::join!(
        switch_service.resolve_library_qr("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP"),
        async {
            entered.notified().await;
            switch_service.set_authenticated(
                "sy2501002".into(),
                UserProfile {
                    school_id: "sy2501002".into(),
                    name: "张三".into(),
                },
            );
            resume.notify_one();
        }
    );
    assert_eq!(
        err.expect_err("account switched").code,
        ErrorCode::SessionExpired
    );

    // 5. WebVPN mode recovers via WebVPN session when short link redirects to sso.buaa.edu.cn.
    use super::session_protocol::{status_request, wire};
    use crate::auth::session::RouteMode;
    let mut vpn_responses =
        vec![
        HttpResponse::new(
            302,
            wire("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP", RouteMode::WebVpn),
            "",
        )
        .with_header("Location", "https://sso.buaa.edu.cn/login"),
        uc_ok("sy2501001", "fixture"),
        HttpResponse::new(
            302,
            wire("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP", RouteMode::WebVpn),
            "",
        )
        .with_header(
            "Location",
            "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081",
        ),
        HttpResponse::new(
            200,
            wire("https://booking.lib.buaa.edu.cn/v4/Space/map", RouteMode::WebVpn),
            serde_json::json!({
                "code": 0,
                "data": {"area": {"id": "23", "name": "四层中文借阅室东区"}, "date": {"list": []}}
            })
            .to_string(),
        ),
        HttpResponse::new(
            200,
            wire("https://booking.lib.buaa.edu.cn/v4/index/subscribe", RouteMode::WebVpn),
            serde_json::json!({"code": 0, "data": []}).to_string(),
        ),
    ];
    let (vpn_service, vpn_transport) =
        build_service(std::mem::take(&mut vpn_responses), seeded("sy2501001"));
    vpn_service.set_route(RoutePreference::WebVpn);
    vpn_service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "李文".into(),
        },
    );
    vpn_service.with_module_tokens(|tokens| tokens.library_token = Some("tok".into()));
    let vpn_res = vpn_service
        .resolve_library_qr("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP")
        .await
        .expect("webvpn cas redirect recovers");
    assert_eq!(vpn_res.seat_id.as_deref(), Some("5081"));
    assert!(vpn_transport
        .requests()
        .iter()
        .any(|r| r.url == status_request(RouteMode::WebVpn, None).url));

    // 6. Exact booking on scanned seat survives transient Space/map 500 error.
    let (resilient_service, _) = build_service(
        vec![
            HttpResponse::new(500, "https://booking.lib.buaa.edu.cn/v4/Space/map", "err"),
            HttpResponse::new(
                200,
                "https://booking.lib.buaa.edu.cn/v4/index/subscribe",
                serde_json::json!({
                    "code": 0,
                    "data": [{
                        "id": "b501",
                        "area_id": "23",
                        "space": "5081",
                        "areaName": "四层中文借阅室东区",
                        "no": "501",
                        "day": "2099-10-20",
                        "beginTime": "2099-10-20 08:00:00",
                        "endTime": "2099-10-20 23:00:00",
                        "type": 1,
                        "status": 1,
                        "flag_in": 1,
                        "oksign": 1
                    }]
                })
                .to_string(),
            ),
        ],
        MemoryVault::default(),
    );
    resilient_service.set_authenticated(
        "sy2501001".into(),
        UserProfile {
            school_id: "sy2501001".into(),
            name: "李文".into(),
        },
    );
    resilient_service.with_module_tokens(|tokens| tokens.library_token = Some("tok".into()));
    let resilient = resilient_service
        .resolve_library_qr("https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081")
        .await
        .expect("exact booking degrades Space/map failure");
    assert_eq!(
        resilient.matched_booking.as_ref().map(|b| b.id.as_str()),
        Some("b501")
    );
    assert!(resilient.slots.is_empty());
}
