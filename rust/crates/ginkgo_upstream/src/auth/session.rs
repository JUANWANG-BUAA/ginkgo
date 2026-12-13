//! Cookie-owning HTTP session. Direct and WebVPN cookies are isolated so a
//! gateway login can never overwrite or leak a campus session.
use super::{cas, redirect};
use crate::foundation::mutex::{lock_value, Mutex};
use crate::{
    foundation::{
        cookie::CookieJar,
        http::{HttpMethod, HttpRequest, HttpResponse, HttpTransport},
        webvpn,
    },
    AppError,
};
use serde::{Deserialize, Serialize};
use std::{
    future::Future,
    pin::Pin,
    sync::{Arc, Mutex as StdMutex},
};

pub(crate) type CookiePersistFuture = Pin<Box<dyn Future<Output = ()> + Send>>;
type CookiePersistor = dyn Fn(SessionCookies) -> Option<CookiePersistFuture> + Send + Sync;
mod automatic_route;
use automatic_route::AutomaticRouteState;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum RouteMode {
    Automatic,
    Direct,
    WebVpn,
}

/// Rust-only snapshot of the isolated cookie jars. It is serialized only into
/// a platform secure store and never crosses the Flutter bridge.
#[derive(Clone, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SessionCookies {
    pub direct: CookieJar,
    pub webvpn: CookieJar,
}

/// Encrypted, bounded restore record. A short hard lifetime prevents session
/// cookies without an upstream expiry from surviving indefinitely.
#[derive(Clone, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PersistedSession {
    pub schema_version: u8,
    pub account: String,
    pub profile_name: String,
    /// Actual authenticated route, independent from the UI's automatic choice.
    pub route: RouteMode,
    pub saved_at_ms: i64,
    pub cookies: SessionCookies,
}

impl PersistedSession {
    pub const MAX_AGE_MS: i64 = 24 * 60 * 60 * 1000;
    /// Tolerate minor backward NTP clock adjustments without discarding a valid
    /// persisted session, while still rejecting tampered far-future timestamps.
    pub const MAX_CLOCK_SKEW_MS: i64 = 5 * 60 * 1000;

    pub fn new(
        account: String,
        profile_name: String,
        route: RouteMode,
        cookies: SessionCookies,
    ) -> Self {
        Self {
            schema_version: 2,
            account,
            profile_name,
            route,
            saved_at_ms: CookieJar::now_ms(),
            cookies,
        }
    }

    pub fn is_usable_for(&self, route: RouteMode, now_ms: i64) -> bool {
        matches!(self.schema_version, 1 | 2)
            && !self.account.trim().is_empty()
            && self.account.len() <= 128
            && self.profile_name.len() <= 256
            // Legacy automatic snapshots did not record the selected route.
            // Never guess which jar owns their authenticated identity.
            && self.route != RouteMode::Automatic
            && (route == RouteMode::Automatic || self.route == route)
            && self.saved_at_ms <= now_ms.saturating_add(Self::MAX_CLOCK_SKEW_MS)
            && now_ms.saturating_sub(self.saved_at_ms) <= Self::MAX_AGE_MS
            && (self.cookies.direct.has_live_cookies(now_ms)
                || self.cookies.webvpn.has_live_cookies(now_ms))
            && self.cookies.direct.is_sane()
            && self.cookies.webvpn.is_sane()
    }
}

pub struct Session<T: HttpTransport> {
    transport: T,
    route: StdMutex<RouteMode>,
    direct_jar: Arc<Mutex<CookieJar>>,
    webvpn_jar: Arc<Mutex<CookieJar>>,
    cookie_persistor: StdMutex<Option<Arc<CookiePersistor>>>,
    cookie_persist_gate: Arc<tokio::sync::Mutex<()>>,
    automatic_route: Arc<Mutex<AutomaticRouteState>>,
    automatic_route_gate: Arc<tokio::sync::Mutex<()>>,
}

/// An authentication transaction may use a fixed route without changing the
/// route of concurrent business reads. Cookie updates share the same store.
pub(crate) struct RoutedTransport<'a, T>(&'a T);

impl<T: HttpTransport + Sync> HttpTransport for RoutedTransport<'_, T> {
    async fn send(
        &self,
        request: HttpRequest,
    ) -> Result<HttpResponse, crate::foundation::http::TransportError> {
        self.0.send(request).await
    }
}

/// A transport view for public reads. It prevents the shared session from
/// sending authentication headers or importing cookies received by a public
/// origin. Route fallback remains available in the temporary session.
struct AnonymousTransport<'a, T>(&'a T);

impl<T: HttpTransport + Sync> HttpTransport for AnonymousTransport<'_, T> {
    async fn send(
        &self,
        mut request: HttpRequest,
    ) -> Result<HttpResponse, crate::foundation::http::TransportError> {
        request.headers.retain(|name, _| {
            !name.eq_ignore_ascii_case("cookie")
                && !name.eq_ignore_ascii_case("authorization")
                && !name.eq_ignore_ascii_case("proxy-authorization")
        });
        let mut response = self.0.send(request).await?;
        response.set_cookies.clear();
        Ok(response)
    }
}

impl<T: HttpTransport> Session<T> {
    pub fn new(transport: T) -> Self {
        Self {
            transport,
            route: StdMutex::new(RouteMode::Automatic),
            direct_jar: Arc::new(Mutex::new(CookieJar::new())),
            webvpn_jar: Arc::new(Mutex::new(CookieJar::new())),
            cookie_persistor: StdMutex::new(None),
            cookie_persist_gate: Arc::new(tokio::sync::Mutex::new(())),
            automatic_route: Arc::default(),
            automatic_route_gate: Arc::default(),
        }
    }

    pub fn route(&self) -> RouteMode {
        *lock_value(&self.route)
    }

    /// Read-only access to the injected transport, used by tests and adapters
    /// that need transport-specific capabilities.
    pub fn transport(&self) -> &T {
        &self.transport
    }

    pub fn set_route(&self, mode: RouteMode) {
        let mut automatic = self.automatic_route.lock();
        let mut route = lock_value(&self.route);
        if *route != mode {
            automatic.revoke();
            *route = mode;
        }
    }

    pub(crate) fn pin_route(&self) -> RouteMode {
        let mut automatic = self.automatic_route.lock();
        let mut route = lock_value(&self.route);
        if *route == RouteMode::Automatic {
            automatic.revoke();
            *route = RouteMode::Direct;
        }
        *route
    }

    pub(crate) fn routed(&self, mode: RouteMode) -> Session<RoutedTransport<'_, T>>
    where
        T: Sync,
    {
        Session {
            transport: RoutedTransport(&self.transport),
            route: StdMutex::new(mode),
            direct_jar: Arc::clone(&self.direct_jar),
            webvpn_jar: Arc::clone(&self.webvpn_jar),
            cookie_persistor: StdMutex::new(
                self.cookie_persistor
                    .lock()
                    .unwrap_or_else(std::sync::PoisonError::into_inner)
                    .clone(),
            ),
            cookie_persist_gate: Arc::clone(&self.cookie_persist_gate),
            automatic_route: Arc::clone(&self.automatic_route),
            automatic_route_gate: Arc::clone(&self.automatic_route_gate),
        }
    }

    /// Automatic route selection is available before the CAS form is pinned.
    /// Authenticated business reads retain their selected route and cookie jar.
    pub fn activate_automatic_webvpn_fallback(&self) -> bool {
        let mut automatic = self.automatic_route.lock();
        let mut route = lock_value(&self.route);
        if *route != RouteMode::Automatic {
            return false;
        }
        *route = RouteMode::WebVpn;
        automatic.revoke();
        true
    }

    pub fn clear_cookies(&self) {
        let mut automatic = self.automatic_route.lock();
        automatic.revoke();
        self.direct_jar.lock().clear();
        self.webvpn_jar.lock().clear();
    }

    pub fn cookie_snapshot(&self) -> SessionCookies {
        SessionCookies {
            direct: self.direct_jar.lock().clone(),
            webvpn: self.webvpn_jar.lock().clone(),
        }
    }

    pub fn restore_cookies(&self, cookies: SessionCookies) {
        let mut automatic = self.automatic_route.lock();
        automatic.epoch = automatic.epoch.wrapping_add(1);
        *self.direct_jar.lock() = cookies.direct;
        *self.webvpn_jar.lock() = cookies.webvpn;
    }

    /// Install an owner-aware persistence callback. Public reads create an
    /// isolated Session without this callback, so their cookies never persist.
    pub(crate) fn set_cookie_persistor(
        &self,
        persistor: impl Fn(SessionCookies) -> Option<CookiePersistFuture> + Send + Sync + 'static,
    ) {
        *self
            .cookie_persistor
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner) = Some(Arc::new(persistor));
    }

    async fn persist_cookie_update(&self) {
        let _ = self.persist_cookie_update_checked().await;
    }

    pub(super) async fn persist_cookie_update_checked(&self) -> Result<(), AppError> {
        let persistor = self
            .cookie_persistor
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
            .clone();
        let Some(persistor) = persistor else {
            return Ok(());
        };
        let gate = Arc::clone(&self.cookie_persist_gate).lock_owned().await;
        if let Some(persist) = persistor(self.cookie_snapshot()) {
            spawn_serialized(gate, persist).await?;
        }
        Ok(())
    }

    /// Serialize an explicit session-snapshot save through the same gate as
    /// `Set-Cookie` persistence and `drain_cookie_writes`.
    pub(crate) async fn run_serialized_cookie_write<R, F, Fut>(
        &self,
        write: F,
    ) -> Result<R, AppError>
    where
        R: Send + 'static,
        F: FnOnce(SessionCookies) -> Result<Fut, AppError>,
        Fut: Future<Output = Result<R, AppError>> + Send + 'static,
    {
        let gate = Arc::clone(&self.cookie_persist_gate).lock_owned().await;
        let fut = write(self.cookie_snapshot())?;
        spawn_serialized(gate, fut).await?
    }

    /// How often one of the cookie-jar locks was recovered from a poisoned
    /// state. A non-zero value means a panic interrupted a cookie update; the
    /// cookies were kept and the event stays visible to the caller.
    pub fn poison_events(&self) -> u64 {
        self.direct_jar.poison_count() + self.webvpn_jar.poison_count()
    }

    pub fn webvpn_cookie_present(&self) -> bool {
        self.webvpn_jar.lock().has_live_cookies(CookieJar::now_ms())
    }

    pub fn direct_cookie_present(&self) -> bool {
        self.direct_jar.lock().has_live_cookies(CookieJar::now_ms())
    }

    /// CGYY is direct-only. Never mutate the shared route across an await.
    pub async fn send_direct(&self, request: HttpRequest) -> Result<HttpResponse, AppError> {
        self.send_routed(request, RouteMode::Direct).await
    }

    /// Rust-only lookup of one live cookie from the direct jar; never bridged to Dart.
    pub(crate) fn direct_cookie_value(&self, url: &str, name: &str) -> Option<String> {
        let header = self
            .direct_jar
            .lock()
            .header_for(url, CookieJar::now_ms())?;
        let prefix = format!("{name}=");
        header.split(';').map(str::trim).find_map(|part| {
            part.strip_prefix(&prefix)
                .filter(|value| !value.is_empty())
                .map(str::to_owned)
        })
    }

    pub async fn send(&self, request: HttpRequest) -> Result<HttpResponse, AppError> {
        let (mode, epoch, _) = self.route_attempt();
        self.send_routed_at(request, mode, epoch).await
    }

    /// Follow browser-style redirects for a safe GET. Business systems such as
    /// BYXT/GSMIS activate their own session by redirecting through SSO; the
    /// authentication chain itself still uses manual hops.
    pub async fn send_following_redirects(
        &self,
        request: HttpRequest,
    ) -> Result<HttpResponse, AppError> {
        if request.method != HttpMethod::Get {
            return self.send_with_fallback(request).await;
        }
        let initial_host = url::Url::parse(&request.url)
            .ok()
            .and_then(|url| url.host_str().map(str::to_ascii_lowercase));
        let response_limit = request.response_limit;
        let binary_response = request.binary_response;
        let mut current = request;
        for _ in 0..10 {
            let negotiation: Vec<_> = current
                .headers
                .iter()
                .filter(|(name, _)| {
                    ["user-agent", "accept", "accept-language"]
                        .iter()
                        .any(|allowed| name.eq_ignore_ascii_case(allowed))
                })
                .map(|(name, value)| (name.clone(), value.clone()))
                .collect();
            let response = self.send_with_fallback(current).await?;
            if !(300..400).contains(&response.status) {
                return Ok(response);
            }
            let Some(location) = response.header("location") else {
                return Ok(response);
            };
            let next = redirect::resolve_get_for_host(
                location,
                &response.final_url,
                initial_host.as_deref(),
            )?;
            current = HttpRequest::get(next);
            current.response_limit = response_limit;
            current.binary_response = binary_response;
            // Preserve public negotiation metadata, never credentials or origin-bound headers.
            current.headers.extend(negotiation);
        }
        Err(AppError::new(crate::ErrorCode::RedirectLimit))
    }

    /// Make an anonymous request without exposing or modifying the signed-in
    /// session. Public origins always use direct HTTPS; an authenticated
    /// WebVPN route cannot satisfy their same-host response validation.
    pub async fn send_anonymous(
        &self,
        request: HttpRequest,
        _preference: RouteMode,
    ) -> Result<HttpResponse, AppError>
    where
        T: Sync,
    {
        let isolated = Session::new(AnonymousTransport(&self.transport));
        isolated.set_route(RouteMode::Direct);
        isolated.send_following_redirects(request).await
    }

    /// Send once, then retry a safe GET once through WebVPN when automatic
    /// mode sees a school access-policy block. POST bodies are never replayed.
    pub async fn send_with_fallback(&self, request: HttpRequest) -> Result<HttpResponse, AppError> {
        // Capture the route actually used by this attempt. Another concurrent
        // read may switch Automatic -> WebVpn while this direct request waits.
        let (attempted_route, epoch, owner) = self.route_attempt();
        let response = self
            .send_routed_at(request.clone(), attempted_route, epoch)
            .await;
        if attempted_route == RouteMode::Direct
            && automatic_route::can_migrate(&request, &response)
            && let Some(owner) = owner
        {
            return self.verified_business_fallback(request, epoch, owner).await;
        }
        self.retry_automatic_via_webvpn(request, attempted_route, response)
            .await
    }

    /// Authentication GETs may probe WebVPN once after a direct failure.
    /// Password POSTs use `send` and are never replayed by this helper.
    pub async fn send_auth(&self, mut request: HttpRequest) -> Result<HttpResponse, AppError> {
        if request.header_value("Accept").is_none() {
            request.set_header("Accept", "application/json");
        }
        let attempted_route = self.route();
        let response = self.send_routed(request.clone(), attempted_route).await;
        self.retry_automatic_via_webvpn(request, attempted_route, response)
            .await
    }

    async fn retry_automatic_via_webvpn(
        &self,
        request: HttpRequest,
        attempted_route: RouteMode,
        response: Result<HttpResponse, AppError>,
    ) -> Result<HttpResponse, AppError> {
        let safe_to_retry = request.method == HttpMethod::Get;
        // A safe read that cannot reach the campus or is blocked by campus
        // access policy is retried once through WebVPN; POSTs are never replayed.
        let should_fallback = match &response {
            Ok(response) => response.status == 483 || cas::is_access_policy_denied(&response.body),
            Err(error) => safe_to_retry && error.code == crate::ErrorCode::NetworkUnreachable,
        };
        if !should_fallback || attempted_route != RouteMode::Automatic || !safe_to_retry {
            return response;
        }
        // Every failed automatic direct read gets its own one-time fallback,
        // even when a peer already switched the shared route. Writes never do.
        if !matches!(self.route(), RouteMode::Automatic | RouteMode::WebVpn) {
            return response;
        }
        let fallback = self.send_routed(request, RouteMode::WebVpn).await;
        // Only commit Automatic -> WebVpn when the gateway itself answered
        // healthily; a 483 / 5xx gateway outage must not pin WebVPN permanently.
        if matches!(
            &fallback,
            Ok(resp)
                if resp.status != 483
                    && !(500..600).contains(&resp.status)
                    && !cas::is_access_policy_denied(&resp.body)
        ) {
            self.activate_automatic_webvpn_fallback();
        }
        fallback
    }

    async fn send_routed(
        &self,
        request: HttpRequest,
        mode: RouteMode,
    ) -> Result<HttpResponse, AppError> {
        let epoch = self.automatic_route.lock().epoch;
        self.send_routed_at(request, mode, epoch).await
    }

    async fn send_routed_at(
        &self,
        request: HttpRequest,
        mode: RouteMode,
        epoch: u64,
    ) -> Result<HttpResponse, AppError> {
        self.send_routed_using(request, mode, epoch, None).await
    }

    async fn send_routed_using(
        &self,
        mut request: HttpRequest,
        mode: RouteMode,
        epoch: u64,
        isolated_jar: Option<&Mutex<CookieJar>>,
    ) -> Result<HttpResponse, AppError> {
        let campus_or_gateway = mode == RouteMode::WebVpn
            && (webvpn::should_route(&request.url) || is_gateway(&request.url));
        if mode == RouteMode::WebVpn && webvpn::should_route(&request.url) {
            request.url = webvpn::wrap(&request.url).map_err(|_| AppError::invalid())?;
            // Ginkgo UpstreamRoute.swift:93: origin and referrer follow URL routing.
            for (name, value) in &mut request.headers {
                if (name.eq_ignore_ascii_case("Origin") || name.eq_ignore_ascii_case("Referer"))
                    && webvpn::should_route(value)
                {
                    *value = webvpn::wrap(value).map_err(|_| AppError::invalid())?;
                }
            }
        }
        request
            .headers
            .retain(|name, _| !name.eq_ignore_ascii_case("cookie"));

        let now = CookieJar::now_ms();
        let cookie_header = {
            let automatic = self.automatic_route.lock();
            if automatic.epoch != epoch {
                return Err(AppError::module_auth_required());
            }
            if let Some(jar) = isolated_jar {
                jar.lock().header_for(&request.url, now)
            } else if campus_or_gateway {
                self.webvpn_jar.lock().header_for(&request.url, now)
            } else {
                self.direct_jar.lock().header_for(&request.url, now)
            }
        };
        if let Some(cookie) = cookie_header {
            request.headers.insert("Cookie".into(), cookie);
        }

        let request_url = request.url.clone();
        let response = self.transport.send(request).await.map_err(AppError::from)?;
        let should_persist = !response.set_cookies.is_empty();
        {
            let mut automatic = self.automatic_route.lock();
            if automatic.epoch != epoch {
                return Err(AppError::module_auth_required());
            }
            let jar: &Mutex<CookieJar> = isolated_jar.unwrap_or(if campus_or_gateway {
                &self.webvpn_jar
            } else {
                &self.direct_jar
            });
            let mut jar = jar.lock();
            let received_at = CookieJar::now_ms();
            for header in &response.set_cookies {
                jar.store(&request_url, header, received_at);
            }
            if should_persist && campus_or_gateway && isolated_jar.is_none() {
                automatic.webvpn_revision = automatic.webvpn_revision.wrapping_add(1);
            }
        }
        if should_persist && isolated_jar.is_none() {
            self.persist_cookie_update().await;
        }
        // The gateway speaks gateway-shaped URLs while callers reason about the
        // upstream service. Normalize exactly like the Apple router: final URL
        // unwrapped, Location resolved back to the upstream service.
        Ok(if campus_or_gateway {
            normalize_gateway_response(response)
        } else {
            response
        })
    }
}

#[cfg(test)]
mod persisted_session_tests {
    use super::*;

    #[test]
    fn persisted_record_roundtrips_both_isolated_jars_and_checks_scope_and_age() {
        let now = CookieJar::now_ms();
        let mut direct = CookieJar::new();
        direct.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-direct; Path=/; Secure; HttpOnly",
            now,
        );
        let mut webvpn = CookieJar::new();
        webvpn.store(
            "https://d.buaa.edu.cn/login",
            "gateway=GW-fixture; Path=/; Secure; HttpOnly",
            now,
        );
        let record = PersistedSession::new(
            "sy2501001".into(),
            "合成用户".into(),
            RouteMode::WebVpn,
            SessionCookies { direct, webvpn },
        );
        let saved_at = record.saved_at_ms;
        let encoded = serde_json::to_vec(&record).expect("serialize encrypted payload shape");
        let restored: PersistedSession = serde_json::from_slice(&encoded).expect("deserialize");
        assert!(restored.is_usable_for(RouteMode::Automatic, saved_at));
        assert!(!restored.is_usable_for(RouteMode::Direct, saved_at));
        assert!(!restored.is_usable_for(
            RouteMode::Automatic,
            saved_at + PersistedSession::MAX_AGE_MS + 1
        ));
        assert_eq!(restored.account, "sy2501001");
        assert_eq!(restored.profile_name, "合成用户");
        let mut direct = restored.cookies.direct;
        let mut webvpn = restored.cookies.webvpn;
        assert_eq!(
            direct.header_for("https://sso.buaa.edu.cn/login", saved_at),
            Some("CASTGC=TGT-direct".into())
        );
        assert_eq!(
            webvpn.header_for("https://d.buaa.edu.cn/login", saved_at),
            Some("gateway=GW-fixture".into())
        );
    }

    #[test]
    fn persisted_session_tolerates_minor_backward_clock_skew_and_rejects_expired_only_jars() {
        let now = CookieJar::now_ms();
        let mut direct = CookieJar::new();
        direct.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-short; Max-Age=60; Path=/; Secure",
            now,
        );
        let record = PersistedSession::new(
            "sy2501001".into(),
            "合成用户".into(),
            RouteMode::Direct,
            SessionCookies {
                direct,
                webvpn: CookieJar::new(),
            },
        );
        let saved_at = record.saved_at_ms;
        // 4 minutes of backward NTP clock skew stays usable; > 5 minutes is rejected.
        assert!(record.is_usable_for(RouteMode::Automatic, saved_at - 4 * 60 * 1000));
        assert!(!record.is_usable_for(RouteMode::Automatic, saved_at - 6 * 60 * 1000));
        // Once all cookies in the jar have expired at `now_ms`, the snapshot is unusable.
        assert!(!record.is_usable_for(RouteMode::Automatic, saved_at + 120 * 1000));
    }
}

fn normalize_gateway_response(mut response: HttpResponse) -> HttpResponse {
    let raw_final_url = response.final_url.clone();
    response.final_url = webvpn::unwrap(&response.final_url);
    if let Some(location) = response.headers.get("location").cloned() {
        if is_gateway(&raw_final_url) && is_gateway_owned_relative_location(&location) {
            if let Ok(resolved) = url::Url::parse(&format!(
                "https://{}{}",
                webvpn::GATEWAY_HOST,
                location.trim()
            )) {
                response.headers.insert("location".into(), resolved.into());
            }
        } else if let Some(resolved) = webvpn::resolve_redirect(&location, &response.final_url)
            && !is_gateway(&resolved)
        {
            // Gateway-owned pages (/login, /faq) have no upstream equivalent.
            response.headers.insert("location".into(), resolved);
        }
    }
    response
}

fn is_gateway_owned_relative_location(location: &str) -> bool {
    let trimmed = location.trim();
    let path = trimmed.split(['?', '#']).next().unwrap_or("");
    path.trim_end_matches('/') == "/login"
}

/// Keep the persistence gate held until the blocking vault write finishes,
/// even if a caller deadline cancels this future; fall back safely when polled
/// outside a Tokio runtime so `Session` never panics on non-Tokio executors.
pub(super) async fn spawn_serialized<R, Fut>(
    gate: tokio::sync::OwnedMutexGuard<()>,
    fut: Fut,
) -> Result<R, AppError>
where
    R: Send + 'static,
    Fut: Future<Output = R> + Send + 'static,
{
    match tokio::runtime::Handle::try_current() {
        Ok(handle) => handle
            .spawn(async move {
                let _gate = gate;
                fut.await
            })
            .await
            .map_err(|_| AppError::credential_store()),
        Err(_) => {
            let _gate = gate;
            Ok(fut.await)
        }
    }
}

fn is_gateway(url: &str) -> bool {
    url::Url::parse(url)
        .ok()
        .and_then(|url| url.host_str().map(str::to_ascii_lowercase))
        .is_some_and(|host| host == webvpn::GATEWAY_HOST)
}

#[cfg(test)]
mod concurrent_fallback_tests {
    use super::*;
    use crate::foundation::http::TransportError;
    use std::sync::{
        atomic::{AtomicUsize, Ordering},
        Arc,
    };
    struct RacingTransport {
        gate: tokio::sync::Barrier,
        gateway_calls: Arc<AtomicUsize>,
    }
    impl HttpTransport for RacingTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url.contains("d.buaa.edu.cn") {
                self.gateway_calls.fetch_add(1, Ordering::SeqCst);
                Ok(HttpResponse::new(200, request.url, "synthetic"))
            } else {
                self.gate.wait().await;
                Err(TransportError::Unreachable)
            }
        }
    }
    #[tokio::test]
    async fn concurrent_automatic_reads_both_fallback_after_direct_failure() {
        let calls = Arc::new(AtomicUsize::new(0));
        let session = Session::new(RacingTransport {
            gate: tokio::sync::Barrier::new(2),
            gateway_calls: calls.clone(),
        });
        let (a, b) = tokio::join!(
            session.send_with_fallback(HttpRequest::get("https://iclass.buaa.edu.cn:8346/")),
            session.send_with_fallback(HttpRequest::get("https://gsmis.buaa.edu.cn/")),
        );
        assert!(
            a.is_ok() && b.is_ok(),
            "a route switch by another read must not suppress this read's fallback"
        );
        assert_eq!(calls.load(Ordering::SeqCst), 2);
    }
}

#[cfg(test)]
mod anonymous_request_tests {
    use super::*;
    use crate::foundation::http::TransportError;
    use std::{collections::VecDeque, sync::Mutex as StdMutex};

    const CAREER_URL: &str =
        "https://career.buaa.edu.cn/f/recruitmentFair/ajax_calendar_list?time=2026-10";

    struct ScriptedTransport {
        requests: StdMutex<Vec<HttpRequest>>,
        responses: StdMutex<VecDeque<HttpResponse>>,
    }

    impl HttpTransport for ScriptedTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            self.requests.lock().unwrap().push(request);
            self.responses
                .lock()
                .unwrap()
                .pop_front()
                .map(Ok)
                .unwrap_or(Err(TransportError::Unavailable))
        }
    }

    #[tokio::test]
    async fn anonymous_requests_neither_send_nor_store_shared_cookies() {
        let mut redirect = HttpResponse::new(302, CAREER_URL, "")
            .with_set_cookie("PUBLIC_REDIRECT=synthetic; Domain=buaa.edu.cn; Path=/; Secure");
        redirect
            .headers
            .insert("location".into(), "/calendar".into());
        let transport = ScriptedTransport {
            requests: StdMutex::new(Vec::new()),
            responses: StdMutex::new(
                vec![
                    HttpResponse::new(200, "https://sso.buaa.edu.cn/session", "signed in")
                        .with_set_cookie(
                            "CASTGC=account-synthetic; Domain=buaa.edu.cn; Path=/; Secure",
                        ),
                    redirect,
                    HttpResponse::new(200, "https://career.buaa.edu.cn/calendar", "public")
                        .with_set_cookie(
                            "PUBLIC_FINAL=synthetic; Domain=buaa.edu.cn; Path=/; Secure",
                        ),
                ]
                .into(),
            ),
        };
        let session = Session::new(transport);
        session
            .send_direct(HttpRequest::get("https://sso.buaa.edu.cn/session"))
            .await
            .unwrap();
        assert!(session.direct_jar.lock().contains("CASTGC"));

        let response = session
            .send_anonymous(
                HttpRequest::get(CAREER_URL)
                    .header("Authorization", "Bearer synthetic")
                    .header("Accept", "application/json"),
                RouteMode::Direct,
            )
            .await
            .unwrap();

        assert_eq!(response.status, 200);
        assert_eq!(response.final_url, "https://career.buaa.edu.cn/calendar");
        assert_eq!(session.route(), RouteMode::Automatic);
        assert!(session.direct_jar.lock().contains("CASTGC"));
        assert!(!session.direct_jar.lock().contains("PUBLIC_REDIRECT"));
        assert!(!session.direct_jar.lock().contains("PUBLIC_FINAL"));

        let requests = session.transport().requests.lock().unwrap();
        assert_eq!(requests.len(), 3);
        for request in &requests[1..] {
            assert_eq!(request.header_value("cookie"), None);
            assert_eq!(request.header_value("authorization"), None);
        }
    }

    #[tokio::test]
    async fn anonymous_automatic_read_never_falls_back_to_gateway() {
        let transport = crate::test_support::MockTransport::default();
        let session = Session::new(transport.clone());
        let error = session
            .send_anonymous(HttpRequest::get(CAREER_URL), RouteMode::Automatic)
            .await
            .expect_err("the direct public read must keep its original failure");

        assert_eq!(error.code, crate::ErrorCode::ServiceUnavailable);
        let requests = transport.requests();
        assert_eq!(requests.len(), 1, "anonymous reads must not try WebVPN");
        assert_eq!(requests[0].url, CAREER_URL);
    }
}

#[cfg(test)]
mod network_failure_classification_tests {
    use super::*;
    use crate::foundation::http::TransportError;
    use crate::test_support::MockTransport;
    use crate::ErrorCode;

    const CAREER_URL: &str =
        "https://career.buaa.edu.cn/f/recruitmentFair/ajax_calendar_list?time=2026-10";

    #[tokio::test]
    async fn an_unreached_public_server_keeps_the_network_error_without_gateway() {
        let session = Session::new(MockTransport::with_results(vec![
            Err(TransportError::Unreachable),
            Ok(HttpResponse::new(200, CAREER_URL, "public")),
        ]));

        let error = session
            .send_anonymous(HttpRequest::get(CAREER_URL), RouteMode::Automatic)
            .await
            .unwrap_err();

        assert_eq!(error.code, ErrorCode::NetworkUnreachable);
        assert_eq!(session.transport().request_count(), 1);
    }

    #[tokio::test]
    async fn a_broken_transport_still_reports_the_school_side_as_unavailable() {
        let session = Session::new(MockTransport::with_results(vec![
            Err(TransportError::Unavailable),
            Err(TransportError::Unavailable),
            Ok(HttpResponse::new(200, CAREER_URL, "public")),
        ]));

        let error = session
            .send_anonymous(HttpRequest::get(CAREER_URL), RouteMode::Direct)
            .await
            .unwrap_err();

        assert_eq!(error.code, ErrorCode::ServiceUnavailable);
        // An explicit direct route never reroutes, so the failure is immediate.
        assert_eq!(session.transport().request_count(), 1);
    }
}
