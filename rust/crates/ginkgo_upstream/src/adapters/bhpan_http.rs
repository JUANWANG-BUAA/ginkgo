//! BUAA Cloud Drive protocol adapter (`bhpan.buaa.edu.cn`, AnyShare 7.0.6.3, API §6L).
//!
//! Zero-freeze Phase 1 implementation:
//! - Reuses the single frozen `HttpTransport` via `BorrowTransport` (`GET` / `POST` only).
//! - Runs Direct CAS → AnyShare OAuth2 in an isolated in-memory `Session` so `CASTGC`
//!   never reaches `bhpan.buaa.edu.cn` and AnyShare cookies never pollute the main jar.
//! - Opens anonymous received shares in a separate isolated session without requiring
//!   personal login or modifying the active route.
//! - Sends dynamic object storage downloads (`GET`) and single-file uploads (`POST`
//!   `multipart/form-data` from `osbeginupload(reqmethod: "POST")`) directly via bare
//!   `HttpTransport::send` with zero school cookies, zero Bearer tokens, strict HTTPS
//!   URL validation, and zero redirect following.
use crate::{
    auth::session::{RouteMode, Session, SessionCookies},
    codecs::bhpan as codec,
    foundation::{
        cookie::CookieJar,
        http::{HttpMethod, HttpRequest, HttpResponse, HttpTransport, TransportError},
    },
    AppError, ErrorCode,
};
use ginkgo_domain::features::{
    bhpan::{
        crc32_hex, validate_bhpan_doc_id, validate_bhpan_name, validate_bhpan_search_query,
        validate_bhpan_share_id, BhpanDirListing, BhpanDirSize, BhpanDownloadBytes, BhpanItem,
        BhpanItemKind, BhpanQuota, BhpanReceivedShare, BhpanRootKind, BhpanScope,
        BhpanSearchResult, BHPAN_FAST_SLICE_BYTES, BHPAN_SINGLE_UPLOAD_MAX_BYTES,
    },
    mutation::{MutationOutcome, MutationState},
};
use md5::{Digest as _, Md5};
use serde_json::json;
use std::net::{IpAddr, Ipv4Addr};
use std::time::{SystemTime, UNIX_EPOCH};
use url::Url;

/// Result of a single-attempt Bhpan mutation alongside whether the upstream
/// rejected the personal OAuth2 token (`401` / `401001001`) so the service can
/// evict the stale token without auto-replaying the write.
#[derive(Debug, Clone)]
pub struct BhpanWriteResult {
    pub outcome: MutationOutcome,
    pub auth_expired: bool,
}

impl BhpanWriteResult {
    fn of(outcome: MutationOutcome) -> Self {
        Self {
            outcome,
            auth_expired: false,
        }
    }

    fn from_error_response(status: u16, body: &str, action_label: &str) -> Self {
        Self {
            outcome: codec::classify_mutation_error(status, body, action_label),
            auth_expired: codec::is_auth_expired_response(status, body),
        }
    }
}

pub const HOST: &str = "bhpan.buaa.edu.cn";
pub const ORIGIN: &str = "https://bhpan.buaa.edu.cn";
const SSO_HOST: &str = "sso.buaa.edu.cn";
const OAUTH_LOGIN_URL: &str =
    "https://bhpan.buaa.edu.cn/anyshare/oauth2/login?redirect=%2Fanyshare%2Fzh-cn%2Fportal";
const OAUTH_CAS_SERVICE_URL: &str =
    "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fbhpan.buaa.edu.cn%2Foauth2%2Fsignin";
const OAUTH_CALLBACK_PATH: &str = "/anyshare/oauth2/login/callback";
const OAUTH_REFRESH_URL: &str = "https://bhpan.buaa.edu.cn/anyshare/oauth2/login/refreshToken";

const MAX_JSON_LIMIT: usize = 8 * 1024 * 1024;
const MAX_OAUTH_HOPS: usize = 10;
const MAX_SHARE_HOPS: usize = 4;
const MAX_SUB_OBJECTS_PAGES: usize = 10;
const SUB_OBJECTS_PAGE_LIMIT: usize = 1000;
const MAX_DOWNLOAD_BYTES: usize = BHPAN_SINGLE_UPLOAD_MAX_BYTES as usize;

struct BorrowTransport<'a, T>(&'a T);

impl<T: HttpTransport + Sync> HttpTransport for BorrowTransport<'_, T> {
    async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
        self.0.send(request).await
    }
}

fn efast(path: &str) -> String {
    format!("{ORIGIN}/api/efast/v1/{path}")
}

fn now_micros() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_micros() as i64)
        .unwrap_or(0)
}

fn md5_hex(bytes: &[u8]) -> String {
    let digest = Md5::digest(bytes);
    let mut out = String::with_capacity(32);
    for b in digest {
        use std::fmt::Write as _;
        let _ = write!(out, "{b:02x}");
    }
    out
}

fn percent_encode_segment(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len() + 16);
    for byte in raw.bytes() {
        if byte.is_ascii_alphanumeric() || matches!(byte, b'-' | b'_' | b'.' | b'~') {
            out.push(char::from(byte));
        } else {
            use std::fmt::Write as _;
            let _ = write!(out, "%{byte:02X}");
        }
    }
    out
}

fn is_https_host(url: &Url, host: &str) -> bool {
    url.scheme() == "https"
        && url
            .host_str()
            .is_some_and(|candidate| candidate.eq_ignore_ascii_case(host))
        && url.port_or_known_default() == Some(443)
        && url.username().is_empty()
        && url.password().is_none()
        && url.fragment().is_none()
}

fn resolve_same_scheme_redirect(location: &str, base: &Url) -> Result<Url, AppError> {
    let resolved = base
        .join(location.trim())
        .map_err(|_| AppError::changed())?;
    if resolved.scheme() != "https"
        || !resolved.username().is_empty()
        || resolved.password().is_some()
        || resolved.fragment().is_some()
    {
        return Err(AppError::changed());
    }
    Ok(resolved)
}

fn is_non_global_ipv4(v4: Ipv4Addr) -> bool {
    let [a, b, _, _] = v4.octets();
    let is_cgnat = a == 100 && (b & 0xc0) == 64;
    v4.is_private()
        || v4.is_loopback()
        || v4.is_unspecified()
        || v4.is_link_local()
        || v4.is_broadcast()
        || v4.is_multicast()
        || v4.is_documentation()
        || is_cgnat
}

/// Strict validation for dynamic object-storage signed URLs from AnyShare
/// (`osdownload` and `osbeginupload`): HTTPS only, no credentials/fragment,
/// and no loopback/private/link-local/ULA/CGNAT/unspecified literal IP targets.
pub(crate) fn validate_object_url(raw: &str) -> Result<String, AppError> {
    let url = Url::parse(raw.trim()).map_err(|_| AppError::changed())?;
    if url.scheme() != "https"
        || !url.username().is_empty()
        || url.password().is_some()
        || url.fragment().is_some()
    {
        return Err(AppError::changed());
    }
    let host = url.host_str().ok_or_else(AppError::changed)?;
    let normalized = host.trim_end_matches('.');
    if normalized.is_empty()
        || normalized.eq_ignore_ascii_case("localhost")
        || normalized.ends_with(".localhost")
    {
        return Err(AppError::changed());
    }
    if let Ok(ip) = normalized.trim_matches(['[', ']']).parse::<IpAddr>() {
        let forbidden = match ip {
            IpAddr::V4(v4) => is_non_global_ipv4(v4),
            IpAddr::V6(v6) => {
                let first = v6.segments()[0];
                let is_link_local = (first & 0xffc0) == 0xfe80;
                let is_ula = (first & 0xfe00) == 0xfc00;
                v6.is_loopback()
                    || v6.is_unspecified()
                    || v6.is_multicast()
                    || is_link_local
                    || is_ula
                    || v6.to_ipv4_mapped().is_some_and(is_non_global_ipv4)
            }
        };
        if forbidden {
            return Err(AppError::changed());
        }
    }
    Ok(url.into())
}

fn is_forbidden_object_header(name: &str) -> bool {
    matches!(
        name.to_ascii_lowercase().as_str(),
        "cookie"
            | "host"
            | "authorization"
            | "proxy-authorization"
            | "content-length"
            | "transfer-encoding"
            | "range"
    )
}

fn extract_set_cookie_value(set_cookies: &[String], target_name: &str) -> Option<String> {
    let encoded_colon = target_name.replace(':', "%3A");
    for header in set_cookies.iter().rev() {
        let mut parts = header.split(';');
        let pair = parts.next()?.trim();
        let Some((name, value)) = pair.split_once('=') else {
            continue;
        };
        let name = name.trim();
        if name == target_name || name.eq_ignore_ascii_case(&encoded_colon) {
            let deleted = parts.any(|attr| {
                attr.trim().split_once('=').is_some_and(|(k, v)| {
                    k.trim().eq_ignore_ascii_case("max-age")
                        && v.trim().parse::<i64>().is_ok_and(|secs| secs <= 0)
                })
            });
            if deleted {
                continue;
            }
            let trimmed = value.trim().trim_matches('"').trim();
            if !trimmed.is_empty() {
                return Some(trimmed.to_owned());
            }
        }
    }
    None
}

fn extract_jar_cookie_value(
    session: &Session<impl HttpTransport>,
    url: &str,
    name: &str,
) -> Option<String> {
    let mut jar = session.cookie_snapshot().direct;
    let header = jar.header_for(url, CookieJar::now_ms())?;
    for pair in header.split(';') {
        let Some((k, v)) = pair.trim().split_once('=') else {
            continue;
        };
        if k.trim() == name {
            let val = v.trim();
            if !val.is_empty() {
                return Some(val.to_owned());
            }
        }
    }
    None
}

fn build_isolated_direct_session<T: HttpTransport + Sync>(
    main: &Session<T>,
    copy_main_direct_cookies: bool,
) -> Session<BorrowTransport<'_, T>> {
    let isolated = Session::new(BorrowTransport(main.transport()));
    isolated.set_route(RouteMode::Direct);
    if copy_main_direct_cookies {
        isolated.restore_cookies(SessionCookies {
            direct: main.cookie_snapshot().direct,
            webvpn: CookieJar::new(),
        });
    }
    isolated
}

fn build_api_request(method: HttpMethod, url: String, bearer_token: &str) -> HttpRequest {
    let mut req = HttpRequest::new(method, url)
        .header("Authorization", &format!("Bearer {bearer_token}"))
        .header("Accept", "application/json, text/plain, */*");
    req.response_limit = Some(MAX_JSON_LIMIT);
    req
}

fn build_json_post(url: String, bearer_token: &str, payload: &serde_json::Value) -> HttpRequest {
    let mut req = build_api_request(HttpMethod::Post, url, bearer_token)
        .header("Content-Type", "application/json");
    req.body = Some(payload.to_string());
    req
}

async fn send_bare<T: HttpTransport + Sync>(
    main: &Session<T>,
    request: HttpRequest,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<HttpResponse, AppError> {
    check_owner()?;
    let response = main.transport().send(request).await?;
    check_owner()?;
    Ok(response)
}

async fn send_session<T: HttpTransport + Sync>(
    session: &Session<T>,
    request: HttpRequest,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<HttpResponse, AppError> {
    check_owner()?;
    let response = session.send(request).await?;
    check_owner()?;
    Ok(response)
}

fn is_allowed_bhpan_oauth_path(path: &str) -> bool {
    path.starts_with("/oauth2/") || path.starts_with("/anyshare/oauth2/")
}

/// Establishes a memory-only AnyShare OAuth2 Bearer token by relaying the main
/// session's Direct `CASTGC` through `sso.buaa.edu.cn` without ever sending
/// `CASTGC` to `bhpan.buaa.edu.cn` or mutating the main cookie jar.
pub async fn establish_token<T: HttpTransport + Sync>(
    main: &Session<T>,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<String, AppError> {
    let bhpan_session = build_isolated_direct_session(main, false);
    let sso_session = build_isolated_direct_session(main, true);

    let mut observed_token: Option<String> = None;
    let mut current = Url::parse(OAUTH_LOGIN_URL).map_err(|_| AppError::invalid())?;
    let mut login_challenge: Option<String> = None;
    let mut reached_callback = false;

    // Phase 1: Walk bhpan OAuth login hops until `/oauth2/signin?login_challenge=...`
    // (or direct callback if an edge already issued a token).
    for _ in 0..MAX_OAUTH_HOPS {
        if !is_https_host(&current, HOST) || !is_allowed_bhpan_oauth_path(current.path()) {
            return Err(AppError::changed());
        }
        let mut req = HttpRequest::get(current.as_str());
        req.response_limit = Some(MAX_JSON_LIMIT);
        let resp = send_session(&bhpan_session, req, check_owner).await?;
        if let Some(tok) = extract_set_cookie_value(&resp.set_cookies, "client.oauth2_token") {
            observed_token = Some(tok);
        }
        if current.path() == OAUTH_CALLBACK_PATH {
            reached_callback = true;
            break;
        }
        if matches!(resp.status, 301 | 302 | 303 | 307 | 308) {
            let loc = resp.header("location").ok_or_else(AppError::changed)?;
            let next = resolve_same_scheme_redirect(loc, &current)?;
            if is_https_host(&next, HOST) && next.path() == "/oauth2/signin" {
                login_challenge = next
                    .query_pairs()
                    .find(|(k, _)| k == "login_challenge")
                    .map(|(_, v)| v.into_owned())
                    .filter(|v| {
                        !v.is_empty()
                            && v.len() <= 256
                            && !v.bytes().any(|b| b <= 0x20 || b == b';' || b >= 0x7f)
                    });
                break;
            }
            current = next;
        } else {
            return Err(AppError::changed());
        }
    }

    if let Some(challenge) = login_challenge {
        // Inject the temporary `login_challenge` cookie ONLY into the isolated bhpan jar.
        let mut cookies = bhpan_session.cookie_snapshot();
        cookies.direct.store(
            &format!("{ORIGIN}/oauth2/signin"),
            &format!("login_challenge={challenge}; Path=/; Secure"),
            CookieJar::now_ms(),
        );
        bhpan_session.restore_cookies(cookies);

        // Phase 2: Relay Direct `CASTGC` to `sso.buaa.edu.cn` and follow whitelisted
        // redirects back to `bhpan.buaa.edu.cn/anyshare/oauth2/login/callback`.
        let mut hop_url = Url::parse(OAUTH_CAS_SERVICE_URL).map_err(|_| AppError::invalid())?;
        for _ in 0..MAX_OAUTH_HOPS {
            let on_sso = is_https_host(&hop_url, SSO_HOST) && hop_url.path() == "/login";
            let on_bhpan =
                is_https_host(&hop_url, HOST) && is_allowed_bhpan_oauth_path(hop_url.path());
            if !on_sso && !on_bhpan {
                return Err(AppError::changed());
            }
            let mut req = HttpRequest::get(hop_url.as_str());
            req.response_limit = Some(MAX_JSON_LIMIT);
            let resp = if on_sso {
                send_session(&sso_session, req, check_owner).await?
            } else {
                send_session(&bhpan_session, req, check_owner).await?
            };
            if on_bhpan
                && let Some(tok) =
                    extract_set_cookie_value(&resp.set_cookies, "client.oauth2_token")
            {
                observed_token = Some(tok);
            }
            if on_sso && resp.status == 200 {
                // CAS showed a login page instead of issuing a ticket: Direct CASTGC is gone.
                return Err(AppError::session_expired());
            }
            if on_bhpan && hop_url.path() == OAUTH_CALLBACK_PATH {
                reached_callback = true;
                break;
            }
            if matches!(resp.status, 301 | 302 | 303 | 307 | 308) {
                let loc = resp.header("location").ok_or_else(AppError::changed)?;
                hop_url = resolve_same_scheme_redirect(loc, &hop_url)?;
            } else {
                return Err(AppError::changed());
            }
        }
    }

    if !reached_callback {
        return Err(AppError::module_auth_required());
    }

    let token = observed_token.or_else(|| {
        extract_jar_cookie_value(&bhpan_session, &format!("{ORIGIN}/"), "client.oauth2_token")
    });
    if let Some(tok) = token {
        return Ok(tok);
    }

    // Fallback when callback redirects without freshly issuing the token cookie.
    let mut refresh_req = HttpRequest::get(OAUTH_REFRESH_URL);
    refresh_req.response_limit = Some(MAX_JSON_LIMIT);
    let refresh_resp = send_session(&bhpan_session, refresh_req, check_owner).await?;
    extract_set_cookie_value(&refresh_resp.set_cookies, "client.oauth2_token")
        .or_else(|| {
            extract_jar_cookie_value(&bhpan_session, &format!("{ORIGIN}/"), "client.oauth2_token")
        })
        .ok_or_else(AppError::module_auth_required)
}

/// Opens a public/anonymous received share link in an isolated session (no personal
/// cookies or Bearer token required) and returns `(share_meta, share_link_token)`.
pub async fn open_share<T: HttpTransport + Sync>(
    main: &Session<T>,
    share_id: &str,
    password: Option<&str>,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<(BhpanReceivedShare, String), AppError> {
    let share_id = validate_bhpan_share_id(share_id)?;
    let share_session = build_isolated_direct_session(main, false);

    // 1. Inspect share link metadata.
    let mut meta_req = HttpRequest::get(format!("{ORIGIN}/api/shared-link/v1/links/{share_id}"))
        .header("Accept", "application/json, text/plain, */*");
    meta_req.response_limit = Some(MAX_JSON_LIMIT);
    let meta_resp = send_session(&share_session, meta_req, check_owner).await?;
    let meta_json = codec::parse_read_json(meta_resp.status, &meta_resp.body)?;
    let meta = codec::parse_share_link_meta(&meta_json)?;

    if !meta.is_anonymous {
        return Err(AppError::with_detail(
            ErrorCode::AccessPolicyDenied,
            "bhpan_share_realname_unsupported",
        ));
    }
    if meta.password_required && password.is_none() {
        return Err(AppError::with_detail(
            ErrorCode::AccessPolicyDenied,
            "bhpan_share_password_required",
        ));
    }

    // 2. Obtain `link_token:{share_id}` directly from `Set-Cookie` (because `CookieJar`
    // strictly enforces RFC 6265 token names and rejects colons in cookie names).
    let cookie_name = format!("link_token:{share_id}");
    let mut link_token: Option<String> = None;

    let (first_resp, initial_url) = if let Some(pw) = password.filter(|_| meta.password_required) {
        let post_url = format!("{ORIGIN}/link");
        let mut req = HttpRequest::new(HttpMethod::Post, post_url.clone())
            .header("Content-Type", "application/json")
            .header("Accept", "application/json, text/plain, */*");
        req.body = Some(
            json!({
                "id": share_id,
                "type": "anonymous",
                "password_required": true,
                "password": pw,
            })
            .to_string(),
        );
        req.response_limit = Some(MAX_JSON_LIMIT);
        let resp = send_session(&share_session, req, check_owner).await?;
        if resp.status >= 500 {
            return Err(AppError::unavailable());
        }
        if matches!(resp.status, 400 | 401 | 403) {
            return Err(AppError::with_detail(
                ErrorCode::BusinessRejected,
                "bhpan_share_password_wrong",
            ));
        }
        (resp, post_url)
    } else {
        let get_url = format!("{ORIGIN}/link/{share_id}");
        let mut req = HttpRequest::get(get_url.clone());
        req.response_limit = Some(MAX_JSON_LIMIT);
        let resp = send_session(&share_session, req, check_owner).await?;
        if resp.status >= 500 {
            return Err(AppError::unavailable());
        }
        (resp, get_url)
    };

    if let Some(tok) = extract_set_cookie_value(&first_resp.set_cookies, &cookie_name) {
        link_token = Some(tok);
    }

    // Follow at most a few same-origin redirects if AnyShare issues the token on a redirect hop.
    let mut current_url = Url::parse(&initial_url).map_err(|_| AppError::invalid())?;
    let mut last_resp = first_resp;
    for _ in 0..MAX_SHARE_HOPS {
        if link_token.is_some() || !matches!(last_resp.status, 301 | 302 | 303 | 307 | 308) {
            break;
        }
        let Some(loc) = last_resp.header("location") else {
            break;
        };
        let next = resolve_same_scheme_redirect(loc, &current_url)?;
        if !is_https_host(&next, HOST) {
            return Err(AppError::changed());
        }
        let mut req = HttpRequest::get(next.as_str());
        req.response_limit = Some(MAX_JSON_LIMIT);
        last_resp = send_session(&share_session, req, check_owner).await?;
        if last_resp.status >= 500 {
            return Err(AppError::unavailable());
        }
        if let Some(tok) = extract_set_cookie_value(&last_resp.set_cookies, &cookie_name) {
            link_token = Some(tok);
        }
        current_url = next;
    }

    let token = match link_token {
        Some(t) => t,
        None if meta.password_required => {
            return Err(AppError::with_detail(
                ErrorCode::BusinessRejected,
                "bhpan_share_password_wrong",
            ));
        }
        None => {
            return Err(AppError::with_detail(
                ErrorCode::BusinessRejected,
                "bhpan_share_not_found",
            ));
        }
    };

    // 3. Resolve share root entry via the share token.
    let entry_req = build_api_request(HttpMethod::Get, efast("entry-item"), &token);
    let entry_resp = send_bare(main, entry_req, check_owner).await?;
    let entry_json = codec::parse_read_json(entry_resp.status, &entry_resp.body)?;
    let root = codec::parse_entry_item(&entry_json)?;

    // 4. Probe share permissions (fail-closed to false if permission endpoint is denied).
    let can_download = check_share_perm(main, &token, &root.id, "download", check_owner).await;
    let can_create = check_share_perm(main, &token, &root.id, "create", check_owner).await;
    let can_modify = check_share_perm(main, &token, &root.id, "modify", check_owner).await;
    let can_upload = can_create && can_modify;
    let title = if meta.title.is_empty() {
        root.name.clone()
    } else {
        meta.title
    };

    let share = BhpanReceivedShare {
        share_id: share_id.to_owned(),
        title,
        root,
        password_required: meta.password_required,
        can_download,
        can_save: can_download,
        can_upload,
        expires_at: meta.expires_at,
    };
    Ok((share, token))
}

async fn check_share_perm<T: HttpTransport + Sync>(
    main: &Session<T>,
    share_token: &str,
    doc_id: &str,
    perm: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> bool {
    let req = build_json_post(
        format!("{ORIGIN}/api/eacp/v1/perm1/check"),
        share_token,
        &json!({ "docid": doc_id, "perm": perm }),
    );
    let Ok(resp) = send_bare(main, req, check_owner).await else {
        return false;
    };
    let Ok(val) = codec::parse_read_json(resp.status, &resp.body) else {
        return false;
    };
    codec::parse_perm_check(&val).unwrap_or(false)
}

pub async fn load_quota<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanQuota, AppError> {
    let req = build_api_request(HttpMethod::Get, efast("quota/user"), token);
    let resp = send_bare(main, req, check_owner).await?;
    if resp.status == 404 {
        // Fallback to personal doc-lib quota if user-level quota endpoint is absent.
        let roots = load_roots(main, token, BhpanRootKind::Personal, check_owner).await?;
        let root = roots.first().ok_or_else(AppError::changed)?;
        let encoded = percent_encode_segment(&root.id);
        let fallback_req = build_api_request(
            HttpMethod::Get,
            efast(&format!("quota/doc-lib/{encoded}")),
            token,
        );
        let fallback_resp = send_bare(main, fallback_req, check_owner).await?;
        let json = codec::parse_read_json(fallback_resp.status, &fallback_resp.body)?;
        return codec::parse_quota(&json);
    }
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    codec::parse_quota(&json)
}

pub async fn load_roots<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    kind: BhpanRootKind,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<Vec<BhpanItem>, AppError> {
    let query = match kind {
        BhpanRootKind::All => "sort=doc_lib_name&direction=asc",
        BhpanRootKind::Personal => "sort=doc_lib_name&direction=asc&type=user_doc_lib",
        BhpanRootKind::Shared => "sort=doc_lib_name&direction=asc&type=shared_user_doc_lib",
        BhpanRootKind::Department => "sort=doc_lib_name&direction=asc&type=department_doc_lib",
        BhpanRootKind::Group => "sort=doc_lib_name&direction=asc&type=custom_doc_lib",
    };
    let req = build_api_request(
        HttpMethod::Get,
        format!("{}?{query}", efast("entry-doc-lib")),
        token,
    )
    .header("Cache-Control", "no-store");
    let resp = send_bare(main, req, check_owner).await?;
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    codec::parse_roots(&json, kind)
}

pub async fn list_dir<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    folder_id: &str,
    scope: BhpanScope,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanDirListing, AppError> {
    validate_bhpan_doc_id(folder_id)?;
    if scope == BhpanScope::ReceivedShare {
        return list_dir_legacy(main, token, folder_id, scope, check_owner).await;
    }

    let encoded = percent_encode_segment(folder_id);
    let mut all_items = Vec::new();
    let mut marker: Option<String> = None;
    let mut complete = false;

    for page in 0..MAX_SUB_OBJECTS_PAGES {
        let url = match marker.as_deref() {
            Some(cursor) => format!(
                "{}?limit={SUB_OBJECTS_PAGE_LIMIT}&marker={}",
                efast(&format!("folders/{encoded}/sub_objects")),
                percent_encode_segment(cursor),
            ),
            None => format!(
                "{}?limit={SUB_OBJECTS_PAGE_LIMIT}",
                efast(&format!("folders/{encoded}/sub_objects")),
            ),
        };
        let req = build_api_request(HttpMethod::Get, url, token);
        let resp = send_bare(main, req, check_owner).await?;
        if page == 0
            && (resp.status == 405
                || (resp.status == 404 && codec::parse_api_error_code(&resp.body).is_none()))
        {
            return list_dir_legacy(main, token, folder_id, scope, check_owner).await;
        }
        let json = codec::parse_read_json(resp.status, &resp.body)?;
        let (items, next_marker) = codec::parse_sub_objects(&json, scope)?;
        all_items.extend(items);
        match next_marker {
            Some(next) if marker.as_deref() == Some(next.as_str()) => {
                // Defensive cursor-loop guard: never repeat the same marker.
                break;
            }
            Some(next) => marker = Some(next),
            None => {
                complete = true;
                break;
            }
        }
    }

    let total_hint = Some(all_items.len() as u64);
    Ok(BhpanDirListing {
        items: all_items,
        complete,
        total_hint,
    })
}

async fn list_dir_legacy<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    folder_id: &str,
    scope: BhpanScope,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanDirListing, AppError> {
    let req = build_json_post(
        efast("dir/list"),
        token,
        &json!({ "by": "name", "docid": folder_id, "sort": "asc" }),
    );
    let resp = send_bare(main, req, check_owner).await?;
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    let items = codec::parse_dir_list(&json, scope)?;
    let total_hint = Some(items.len() as u64);
    // `dir/list` carries no cursor/completeness proof; report `complete: false` honestly
    // only when large, or wait: keep complete: true for small responses? No—follow
    // UBAA honesty: `dir/list` has no pagination proof, so `complete: false`.
    Ok(BhpanDirListing {
        items,
        complete: false,
        total_hint,
    })
}

pub async fn stat_dir<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    folder_id: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanDirSize, AppError> {
    validate_bhpan_doc_id(folder_id)?;
    let req = build_json_post(
        efast("dir/size"),
        token,
        &json!({ "docid": folder_id, "onlyrecycle": false }),
    );
    let resp = send_bare(main, req, check_owner).await?;
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    codec::parse_dir_size(&json)
}

pub async fn search_files<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    query: &str,
    scope_folder_id: Option<&str>,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanSearchResult, AppError> {
    let keyword = validate_bhpan_search_query(query)?;
    let range: Vec<String> = match scope_folder_id {
        Some(folder_id) => {
            validate_bhpan_doc_id(folder_id)?;
            vec![format!("{folder_id}*")]
        }
        None => Vec::new(),
    };
    let req = build_json_post(
        format!("{ORIGIN}/api/ecosearch/v1/file-search"),
        token,
        &json!({
            "quick_search": true,
            "dimension": ["basename"],
            "keyword": keyword,
            "rows": 25,
            "range": range,
            "start": 0,
            "type": "doc",
        }),
    );
    let resp = send_bare(main, req, check_owner).await?;
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    codec::parse_search_result(&json)
}

pub async fn suggest_name<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    parent_id: &str,
    name: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<String, AppError> {
    validate_bhpan_doc_id(parent_id)?;
    validate_bhpan_name(name)?;
    let req = build_json_post(
        efast("file/getsuggestname"),
        token,
        &json!({ "docid": parent_id, "name": name }),
    );
    let resp = send_bare(main, req, check_owner).await?;
    let json = codec::parse_read_json(resp.status, &resp.body)?;
    codec::parse_suggest_name(&json)
}

pub async fn download_file<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    item_id: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> Result<BhpanDownloadBytes, AppError> {
    validate_bhpan_doc_id(item_id)?;
    let auth_req = build_json_post(
        efast("file/osdownload"),
        token,
        &json!({
            "docid": item_id,
            "authtype": "QUERY_STRING",
            "usehttps": true,
        }),
    );
    let auth_resp = send_bare(main, auth_req, check_owner).await?;
    let auth_json = codec::parse_read_json(auth_resp.status, &auth_resp.body)?;
    let auth = codec::parse_osdownload(&auth_json)?;

    if auth.size.is_some_and(|s| s > BHPAN_SINGLE_UPLOAD_MAX_BYTES) {
        return Err(AppError::with_detail(
            ErrorCode::BusinessRejected,
            "bhpan_download_too_large",
        ));
    }
    let object_url = validate_object_url(&auth.url)?;

    // Isolated bare object GET: zero school cookies, zero Bearer token, no redirects.
    let mut obj_req = HttpRequest::get(object_url);
    obj_req.binary_response = true;
    obj_req.response_limit = Some(MAX_DOWNLOAD_BYTES);
    for (k, v) in auth.headers {
        if !is_forbidden_object_header(&k) {
            obj_req.set_header(&k, &v);
        }
    }
    let obj_resp = send_bare(main, obj_req, check_owner).await?;
    if obj_resp.status != 200 {
        return Err(AppError::unavailable());
    }
    let bytes = obj_resp.bytes.ok_or_else(AppError::unavailable)?;
    let name = auth.name.unwrap_or_default();
    Ok(BhpanDownloadBytes { name, bytes })
}

pub async fn create_dir<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    parent_id: &str,
    name: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(parent_id).is_err() || validate_bhpan_name(name).is_err() {
        return BhpanWriteResult::of(MutationOutcome::not_submitted(
            "文件夹名称或目标目录无效，未创建",
        ));
    }
    let req = build_json_post(
        efast("dir/create"),
        token,
        &json!({ "docid": parent_id, "name": name, "ondup": 1 }),
    );
    let resp = match send_bare(main, req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "新建文件夹结果待核实，请刷新目录核对，切勿重复提交",
            ));
        }
    };
    if (200..300).contains(&resp.status) {
        let ok_doc = serde_json::from_str::<serde_json::Value>(&resp.body)
            .ok()
            .and_then(|v| codec::parse_docid_field(&v).ok());
        if ok_doc.is_some() {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Accepted,
                &format!("已新建文件夹“{name}”"),
            ));
        }
        return BhpanWriteResult::of(MutationOutcome::new(
            MutationState::Uncertain,
            "新建文件夹返回结构待核实，请刷新目录确认",
        ));
    }
    BhpanWriteResult::from_error_response(resp.status, &resp.body, "新建文件夹")
}

fn kind_segment(kind: BhpanItemKind) -> &'static str {
    match kind {
        BhpanItemKind::Folder => "dir",
        BhpanItemKind::File => "file",
    }
}

pub async fn rename_item<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    item_id: &str,
    kind: BhpanItemKind,
    new_name: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(item_id).is_err() || validate_bhpan_name(new_name).is_err() {
        return BhpanWriteResult::of(MutationOutcome::not_submitted("新名称无效，未重命名"));
    }
    let endpoint = format!("{}/rename", kind_segment(kind));
    let req = build_json_post(
        efast(&endpoint),
        token,
        &json!({ "docid": item_id, "name": new_name, "ondup": 1 }),
    );
    let resp = match send_bare(main, req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "重命名结果待核实，请刷新目录核对，切勿重复提交",
            ));
        }
    };
    if (200..300).contains(&resp.status) {
        return BhpanWriteResult::of(MutationOutcome::new(
            MutationState::Accepted,
            &format!("已重命名为“{new_name}”"),
        ));
    }
    BhpanWriteResult::from_error_response(resp.status, &resp.body, "重命名")
}

pub async fn move_item<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    item_id: &str,
    kind: BhpanItemKind,
    dest_parent_id: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(item_id).is_err()
        || validate_bhpan_doc_id(dest_parent_id).is_err()
        || item_id == dest_parent_id
    {
        return BhpanWriteResult::of(MutationOutcome::not_submitted("移动参数无效，未提交"));
    }
    let endpoint = format!("{}/move", kind_segment(kind));
    let req = build_json_post(
        efast(&endpoint),
        token,
        &json!({ "docid": item_id, "destparent": dest_parent_id, "ondup": 1 }),
    );
    let resp = match send_bare(main, req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "移动结果待核实，请刷新目录核对，切勿重复提交",
            ));
        }
    };
    if (200..300).contains(&resp.status) {
        return BhpanWriteResult::of(MutationOutcome::new(MutationState::Accepted, "移动完成"));
    }
    BhpanWriteResult::from_error_response(resp.status, &resp.body, "移动")
}

pub async fn copy_item<T: HttpTransport + Sync>(
    main: &Session<T>,
    personal_token: &str,
    share_token: Option<&str>,
    item_id: &str,
    kind: BhpanItemKind,
    dest_parent_id: &str,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(item_id).is_err()
        || validate_bhpan_doc_id(dest_parent_id).is_err()
        || item_id == dest_parent_id
    {
        return BhpanWriteResult::of(MutationOutcome::not_submitted("复制参数无效，未提交"));
    }
    let endpoint = format!("{}/copy", kind_segment(kind));
    let mut req = build_json_post(
        efast(&endpoint),
        personal_token,
        &json!({ "docid": item_id, "destparent": dest_parent_id, "ondup": 1 }),
    );
    if let Some(st) = share_token {
        req.set_header("X-AS-Authorization", &format!("Bearer {st}"));
    }
    let resp = match send_bare(main, req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "复制/另存结果待核实，请刷新目录核对，切勿重复提交",
            ));
        }
    };
    if (200..300).contains(&resp.status) {
        let label = if share_token.is_some() {
            "已另存到我的北航云盘"
        } else {
            "复制完成"
        };
        return BhpanWriteResult::of(MutationOutcome::new(MutationState::Accepted, label));
    }
    BhpanWriteResult::from_error_response(resp.status, &resp.body, "复制/另存")
}

pub async fn delete_item<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    item_id: &str,
    kind: BhpanItemKind,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(item_id).is_err() {
        return BhpanWriteResult::of(MutationOutcome::not_submitted("目标条目无效，未移入回收站"));
    }
    let endpoint = format!("{}/delete", kind_segment(kind));
    let req = build_json_post(efast(&endpoint), token, &json!({ "docid": item_id }));
    let resp = match send_bare(main, req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "移入回收站结果待核实，请刷新目录核对，切勿重复提交",
            ));
        }
    };
    if (200..300).contains(&resp.status) {
        return BhpanWriteResult::of(MutationOutcome::new(
            MutationState::Accepted,
            "已移入回收站",
        ));
    }
    BhpanWriteResult::from_error_response(resp.status, &resp.body, "移入回收站")
}

/// Uploads a file ≤ 100 MiB without requiring `PUT` or frozen transport changes:
/// 1. For personal folders, probes `predupload` (leading 200 KiB MD5) and tries
///    `dupload` (full MD5 + IEEE CRC32) for zero-transfer fast upload.
/// 2. Otherwise executes AnyShare Web's official single-file POST flow:
///    `osbeginupload(reqmethod: "POST", usehttps: true)` → isolated bare `POST
///    multipart/form-data` (skipped for 0-byte empty `authrequest`) → `osendupload`.
pub async fn upload_file<T: HttpTransport + Sync>(
    main: &Session<T>,
    token: &str,
    parent_id: &str,
    scope: BhpanScope,
    name: &str,
    bytes: Vec<u8>,
    check_owner: &(impl Fn() -> Result<(), AppError> + Sync),
) -> BhpanWriteResult {
    if validate_bhpan_doc_id(parent_id).is_err() || validate_bhpan_name(name).is_err() {
        return BhpanWriteResult::of(MutationOutcome::not_submitted(
            "文件名或目标目录无效，未上传",
        ));
    }
    if scope == BhpanScope::Recycle {
        return BhpanWriteResult::of(MutationOutcome::not_submitted("回收站不支持上传文件"));
    }
    if (bytes.len() as u64) > BHPAN_SINGLE_UPLOAD_MAX_BYTES {
        return BhpanWriteResult::of(MutationOutcome::not_submitted(
            "单文件超过 100 MiB 上限，当前暂不支持分片上传，请前往北航云盘网页端上传",
        ));
    }

    let mtime = now_micros();
    let length = bytes.len() as u64;

    // Channel 1: Personal fast upload (`predupload` → `dupload`).
    if scope == BhpanScope::Personal {
        let slice_len = bytes.len().min(BHPAN_FAST_SLICE_BYTES as usize);
        let slice_md5 = md5_hex(&bytes[..slice_len]);
        let pre_req = build_json_post(
            efast("file/predupload"),
            token,
            &json!({ "slice_md5": slice_md5, "length": length }),
        );
        if let Ok(pre_resp) = send_bare(main, pre_req, check_owner).await {
            if codec::is_auth_expired_response(pre_resp.status, &pre_resp.body) {
                return BhpanWriteResult::from_error_response(
                    pre_resp.status,
                    &pre_resp.body,
                    "上传文件",
                );
            }
            if (200..300).contains(&pre_resp.status)
                && serde_json::from_str::<serde_json::Value>(&pre_resp.body)
                    .ok()
                    .and_then(|v| codec::parse_predupload(&v).ok())
                    .unwrap_or(false)
            {
                let full_md5 = md5_hex(&bytes);
                let crc = crc32_hex(&bytes);
                let dup_req = build_json_post(
                    efast("file/dupload"),
                    token,
                    &json!({
                        "client_mtime": mtime,
                        "crc32": crc,
                        "docid": parent_id,
                        "length": length,
                        "md5": full_md5,
                        "name": name,
                        "ondup": 1,
                    }),
                );
                let dup_resp = match send_bare(main, dup_req, check_owner).await {
                    Ok(r) => r,
                    Err(_) => {
                        return BhpanWriteResult::of(MutationOutcome::new(
                            MutationState::Uncertain,
                            "秒传结果待核实，请刷新目录核对，切勿重复上传",
                        ));
                    }
                };
                if (200..300).contains(&dup_resp.status) {
                    match serde_json::from_str::<serde_json::Value>(&dup_resp.body)
                        .ok()
                        .map(|v| codec::parse_dupload(&v))
                    {
                        Some(Ok(true)) => {
                            return BhpanWriteResult::of(MutationOutcome::new(
                                MutationState::Accepted,
                                &format!("已通过秒传完成“{name}”上传"),
                            ));
                        }
                        Some(Ok(false)) => {
                            // Explicit `success: false` means fast upload missed; safely proceed.
                        }
                        None | Some(Err(_)) => {
                            // Never issue a second write when `dupload` 200 payload drifted.
                            return BhpanWriteResult::of(MutationOutcome::new(
                                MutationState::Uncertain,
                                "秒传返回结构待核实，请刷新目录核对，切勿重复上传",
                            ));
                        }
                    }
                } else {
                    return BhpanWriteResult::from_error_response(
                        dup_resp.status,
                        &dup_resp.body,
                        "秒传上传",
                    );
                }
            }
        }
    }

    // Channel 2: Official AnyShare Web `osbeginupload(reqmethod: "POST", usehttps: true)` flow.
    let begin_req = build_json_post(
        efast("file/osbeginupload"),
        token,
        &json!({
            "client_mtime": mtime,
            "docid": parent_id,
            "length": length,
            "name": name,
            "ondup": 1,
            "reqmethod": "POST",
            "usehttps": true,
        }),
    );
    let begin_resp = match send_bare(main, begin_req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "上传初始化结果待核实，请刷新目录核对，切勿重复上传",
            ));
        }
    };
    if !(200..300).contains(&begin_resp.status) {
        return BhpanWriteResult::from_error_response(
            begin_resp.status,
            &begin_resp.body,
            "上传文件",
        );
    }
    let begin_auth = match serde_json::from_str::<serde_json::Value>(&begin_resp.body)
        .ok()
        .and_then(|v| codec::parse_osbeginupload(&v, length == 0).ok())
    {
        Some(auth) => auth,
        None => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "上传授权返回结构异常，请刷新目录核对",
            ));
        }
    };
    if let Some(raw_url) = begin_auth.url.as_deref() {
        let Ok(object_url) = validate_object_url(raw_url) else {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Rejected,
                "对象存储上传地址未通过安全校验，已中止上传",
            ));
        };

        let (boundary, multipart_body) =
            build_multipart_upload(&begin_auth.form_fields, name, bytes);
        let mut obj_req = HttpRequest::new(HttpMethod::Post, object_url).header(
            "Content-Type",
            &format!("multipart/form-data; boundary={boundary}"),
        );
        obj_req.binary_body = Some(multipart_body);
        obj_req.response_limit = Some(MAX_JSON_LIMIT);

        let obj_resp = match send_bare(main, obj_req, check_owner).await {
            Ok(r) => r,
            Err(_) => {
                return BhpanWriteResult::of(MutationOutcome::new(
                    MutationState::Uncertain,
                    "文件传输中断，上传结果待核实，请刷新目录核对，切勿重复上传",
                ));
            }
        };
        if obj_resp.status == 413 {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Rejected,
                "文件大小超过北航云盘单次上传限制",
            ));
        }
        if !(200..300).contains(&obj_resp.status) {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "对象存储返回异常，上传结果待核实，请刷新目录核对，切勿重复上传",
            ));
        }
    }

    let end_req = build_json_post(
        efast("file/osendupload"),
        token,
        &json!({ "docid": begin_auth.docid, "rev": begin_auth.rev }),
    );
    let end_resp = match send_bare(main, end_req, check_owner).await {
        Ok(r) => r,
        Err(_) => {
            return BhpanWriteResult::of(MutationOutcome::new(
                MutationState::Uncertain,
                "上传登记超时，结果待核实，请刷新目录核对，切勿重复上传",
            ));
        }
    };
    if (200..300).contains(&end_resp.status) {
        return BhpanWriteResult::of(MutationOutcome::new(
            MutationState::Accepted,
            &format!("已上传“{name}”"),
        ));
    }
    BhpanWriteResult::from_error_response(end_resp.status, &end_resp.body, "完成上传登记")
}

fn build_multipart_upload(
    form_fields: &[(String, String)],
    file_name: &str,
    bytes: Vec<u8>,
) -> (String, Vec<u8>) {
    let boundary = format!(
        "----GinkgoBhpan{:016x}{:016x}",
        rand::random::<u64>(),
        rand::random::<u64>()
    );
    let mut prefix = Vec::with_capacity(form_fields.len() * 64 + 256);

    for (k, v) in form_fields {
        let escaped_k = k.replace('"', "_");
        prefix.extend_from_slice(b"--");
        prefix.extend_from_slice(boundary.as_bytes());
        prefix.extend_from_slice(b"\r\nContent-Disposition: form-data; name=\"");
        prefix.extend_from_slice(escaped_k.as_bytes());
        prefix.extend_from_slice(b"\"\r\n\r\n");
        prefix.extend_from_slice(v.as_bytes());
        prefix.extend_from_slice(b"\r\n");
    }

    let safe_name = file_name.replace(['"', '\r', '\n'], "_");
    prefix.extend_from_slice(b"--");
    prefix.extend_from_slice(boundary.as_bytes());
    prefix.extend_from_slice(b"\r\nContent-Disposition: form-data; name=\"file\"; filename=\"");
    prefix.extend_from_slice(safe_name.as_bytes());
    prefix.extend_from_slice(b"\"\r\nContent-Type: application/octet-stream\r\n\r\n");
    let trailer = format!("\r\n--{boundary}--\r\n");
    let body = super::upload_body::wrap(bytes, &prefix, trailer.as_bytes());
    (boundary, body)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn upload_envelope_preserves_binary_payload_and_reuses_spare_capacity() {
        let mut bytes = Vec::with_capacity(65536);
        let data = [0, 255, 13, 10, 34, 0];
        bytes.extend_from_slice(&data);
        let allocation = bytes.as_ptr();
        let (boundary, body) =
            build_multipart_upload(&[("x".into(), "value".into())], "试验.bin", bytes);
        let mut expected = format!(
            "--{boundary}\r\nContent-Disposition: form-data; name=\"x\"\r\n\r\nvalue\r\n--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"试验.bin\"\r\nContent-Type: application/octet-stream\r\n\r\n"
        ).into_bytes();
        expected.extend_from_slice(&data);
        expected.extend_from_slice(format!("\r\n--{boundary}--\r\n").as_bytes());
        assert_eq!(body, expected);
        assert_eq!(body.as_ptr(), allocation);
    }

    use crate::foundation::mutex::Mutex;
    use std::collections::VecDeque;

    struct ScriptedTransport {
        responses: Mutex<VecDeque<Result<HttpResponse, TransportError>>>,
        recorded: Mutex<Vec<HttpRequest>>,
    }

    impl ScriptedTransport {
        fn new(responses: Vec<Result<HttpResponse, TransportError>>) -> Self {
            Self {
                responses: Mutex::new(responses.into()),
                recorded: Mutex::new(Vec::new()),
            }
        }

        fn requests(&self) -> Vec<HttpRequest> {
            self.recorded.lock().clone()
        }
    }

    impl HttpTransport for ScriptedTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            self.recorded.lock().push(request);
            self.responses
                .lock()
                .pop_front()
                .unwrap_or(Err(TransportError::Unavailable))
        }
    }

    fn main_session_with_castgc(transport: ScriptedTransport) -> Session<ScriptedTransport> {
        let session = Session::new(transport);
        session.set_route(RouteMode::Direct);
        let mut cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };
        cookies.direct.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-SECRET-123; Path=/; Secure",
            CookieJar::now_ms(),
        );
        session.restore_cookies(cookies);
        session
    }

    #[tokio::test]
    async fn oauth_handshake_relays_castgc_only_to_sso_and_isolates_main_jar() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(302, OAUTH_LOGIN_URL, "")
                .with_header("Location", "/oauth2/auth?client_id=test&state=abc")
                .with_set_cookie("state=abc; Path=/; Secure")),
            Ok(
                HttpResponse::new(302, "https://bhpan.buaa.edu.cn/oauth2/auth", "")
                    .with_header(
                        "Location",
                        "https://bhpan.buaa.edu.cn:443/oauth2/signin?login_challenge=chal-42",
                    )
                    .with_set_cookie("ory_hydra_login_csrf=csrf1; Path=/; Secure"),
            ),
            // SSO hop returns ticket redirect back to bhpan
            Ok(
                HttpResponse::new(302, OAUTH_CAS_SERVICE_URL, "").with_header(
                    "Location",
                    "https://bhpan.buaa.edu.cn/oauth2/signin?ticket=ST-9",
                ),
            ),
            // bhpan signin consumes ticket + login_challenge cookie → /oauth2/auth
            Ok(HttpResponse::new(
                302,
                "https://bhpan.buaa.edu.cn/oauth2/signin?ticket=ST-9",
                "",
            )
            .with_header(
                "Location",
                "https://bhpan.buaa.edu.cn/oauth2/auth?login_verifier=v1",
            )),
            // bhpan auth → callback
            Ok(HttpResponse::new(
                302,
                "https://bhpan.buaa.edu.cn/oauth2/auth?login_verifier=v1",
                "",
            )
            .with_header(
                "Location",
                "https://bhpan.buaa.edu.cn/anyshare/oauth2/login/callback?code=c1",
            )),
            // callback sets client.oauth2_token
            Ok(HttpResponse::new(
                200,
                "https://bhpan.buaa.edu.cn/anyshare/oauth2/login/callback",
                "ok",
            )
            .with_set_cookie("client.oauth2_token=BHPAN-TOK-99; Path=/; Secure")),
        ]);
        let main = main_session_with_castgc(transport);
        let token = establish_token(&main, &|| Ok(()))
            .await
            .expect("oauth token");
        assert_eq!(token, "BHPAN-TOK-99");

        // Verify CASTGC was sent ONLY to sso.buaa.edu.cn and NEVER to bhpan.buaa.edu.cn.
        let reqs = main.transport().requests();
        assert_eq!(reqs.len(), 6);
        assert!(reqs[2].url.starts_with("https://sso.buaa.edu.cn/login"));
        assert!(reqs[2]
            .header_value("Cookie")
            .unwrap_or("")
            .contains("CASTGC=TGT-SECRET-123"));
        for req in reqs.iter().filter(|r| {
            Url::parse(&r.url)
                .ok()
                .and_then(|u| u.host_str().map(str::to_owned))
                .as_deref()
                == Some(HOST)
        }) {
            assert!(!req.header_value("Cookie").unwrap_or("").contains("CASTGC"));
        }
        // bhpan signin hop carried injected login_challenge cookie.
        assert!(reqs[3]
            .header_value("Cookie")
            .unwrap_or("")
            .contains("login_challenge=chal-42"));
        // Main session cookie jar stayed clean (no AnyShare tokens leaked back).
        assert!(!main
            .cookie_snapshot()
            .direct
            .contains("client.oauth2_token"));
        assert!(!main.cookie_snapshot().direct.contains("login_challenge"));
    }

    #[tokio::test]
    async fn open_share_extracts_colon_link_token_from_set_cookie_and_checks_perms() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(
                200,
                "https://bhpan.buaa.edu.cn/api/shared-link/v1/links/S123",
                r#"{"title":"高数讲义","password_required":true,"type":"anonymous","expires_at":"2027-01-01T00:00:00+08:00"}"#,
            )),
            Ok(
                HttpResponse::new(200, "https://bhpan.buaa.edu.cn/link", "{}")
                    .with_set_cookie("link_token:S123=SHARE-TOK-7; Path=/; Secure"),
            ),
            Ok(HttpResponse::new(
                200,
                "https://bhpan.buaa.edu.cn/api/efast/v1/entry-item",
                r#"[{"id":"gns://SH/ROOT","name":"王老师\\高数讲义","created_at":"2026-09-01T00:00:00Z","modified_at":"2026-09-02T00:00:00Z"}]"#,
            )),
            Ok(HttpResponse::new(200, "", r#"{"result":0}"#)),
            Ok(HttpResponse::new(200, "", r#"{"result":0}"#)),
            Ok(HttpResponse::new(200, "", r#"{"result":1}"#)),
        ]);
        let main = main_session_with_castgc(transport);
        let (share, tok) = open_share(&main, "S123", Some("buaa"), &|| Ok(()))
            .await
            .expect("open share");
        assert_eq!(tok, "SHARE-TOK-7");
        assert_eq!(share.title, "高数讲义");
        assert!(share.can_download);
        assert!(share.can_save);
        assert!(!share.can_upload);
        assert_eq!(share.root.name, "高数讲义");
        // Verify CASTGC was NEVER sent on any share request.
        for req in main.transport().requests() {
            assert!(!req.header_value("Cookie").unwrap_or("").contains("CASTGC"));
        }
    }

    #[tokio::test]
    async fn sub_objects_paginates_and_marks_complete_when_marker_ends() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"dirs":[{"id":"gns://R/D1","name":"目录一","size":-1}],"files":[],"next_marker":"m2"}"#,
            )),
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"dirs":[],"files":[{"id":"gns://R/F1","name":"a.pdf","size":512}],"next_marker":""}"#,
            )),
        ]);
        let main = main_session_with_castgc(transport);
        let listing = list_dir(&main, "TOK", "gns://R", BhpanScope::Personal, &|| Ok(()))
            .await
            .expect("listing");
        assert!(listing.complete);
        assert_eq!(listing.items.len(), 2);
        let reqs = main.transport().requests();
        assert!(reqs[0].url.contains("gns%3A%2F%2FR/sub_objects?limit=1000"));
        assert!(reqs[1].url.contains("marker=m2"));
    }

    #[tokio::test]
    async fn upload_uses_fast_upload_then_falls_back_to_post_multipart_with_zero_auth_leak() {
        // 1. Fast upload hit
        let fast_transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(200, "", r#"{"match":true}"#)),
            Ok(HttpResponse::new(200, "", r#"{"success":true}"#)),
        ]);
        let main_fast = main_session_with_castgc(fast_transport);
        let out = upload_file(
            &main_fast,
            "PERSONAL-TOK",
            "gns://P/DIR",
            BhpanScope::Personal,
            "fast.txt",
            b"hello bhpan".to_vec(),
            &|| Ok(()),
        )
        .await;
        assert_eq!(out.outcome.state, MutationState::Accepted);
        assert_eq!(main_fast.transport().requests().len(), 2);

        // 2. Fast upload miss → osbeginupload(reqmethod: POST, usehttps: true) → bare multipart POST → osendupload
        let single_transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(200, "", r#"{"match":false}"#)),
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"docid":"gns://P/DIR/NEW","rev":"REV9","authrequest":["POST","https://oss.bhpan.buaa.edu.cn/bucket","key: obj/1","policy: pol123"]}"#,
            )),
            Ok(HttpResponse::new(
                204,
                "https://oss.bhpan.buaa.edu.cn/bucket",
                "",
            )),
            Ok(HttpResponse::new(200, "", r#"{"editor":"sy2501001"}"#)),
        ]);
        let main_single = main_session_with_castgc(single_transport);
        let out = upload_file(
            &main_single,
            "PERSONAL-TOK",
            "gns://P/DIR",
            BhpanScope::Personal,
            "notes.pdf",
            b"%PDF-1.4".to_vec(),
            &|| Ok(()),
        )
        .await;
        assert_eq!(out.outcome.state, MutationState::Accepted);
        let reqs = main_single.transport().requests();
        assert_eq!(reqs.len(), 4);
        assert!(reqs[1]
            .body
            .as_deref()
            .unwrap_or("")
            .contains("\"usehttps\":true"));
        assert_eq!(reqs[2].method, HttpMethod::Post);
        assert_eq!(reqs[2].url, "https://oss.bhpan.buaa.edu.cn/bucket");
        assert!(reqs[2].header_value("Authorization").is_none());
        assert!(reqs[2].header_value("Cookie").is_none());
        let body = String::from_utf8_lossy(reqs[2].binary_body.as_ref().expect("multipart body"));
        assert!(body.contains("name=\"key\"\r\n\r\nobj/1"));
        assert!(body.contains("name=\"policy\"\r\n\r\npol123"));
        assert!(body.contains("name=\"file\"; filename=\"notes.pdf\""));
        assert!(body.contains("%PDF-1.4"));
    }

    #[tokio::test]
    async fn malformed_dupload_200_returns_uncertain_without_calling_osbeginupload() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(200, "", r#"{"match":true}"#)),
            Ok(HttpResponse::new(200, "", r#"{"unexpected":1}"#)),
        ]);
        let main = main_session_with_castgc(transport);
        let out = upload_file(
            &main,
            "PERSONAL-TOK",
            "gns://P/DIR",
            BhpanScope::Personal,
            "draft.pdf",
            b"abc".to_vec(),
            &|| Ok(()),
        )
        .await;
        assert_eq!(out.outcome.state, MutationState::Uncertain);
        assert_eq!(main.transport().requests().len(), 2);
    }

    #[tokio::test]
    async fn zero_byte_upload_accepts_empty_authrequest_and_commits_osendupload() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(200, "", r#"{"match":false}"#)),
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"docid":"gns://P/DIR/EMPTY","rev":"REV0","authrequest":[]}"#,
            )),
            Ok(HttpResponse::new(200, "", r#"{"editor":"sy2501001"}"#)),
        ]);
        let main = main_session_with_castgc(transport);
        let out = upload_file(
            &main,
            "PERSONAL-TOK",
            "gns://P/DIR",
            BhpanScope::Personal,
            "empty.txt",
            Vec::new(),
            &|| Ok(()),
        )
        .await;
        assert_eq!(out.outcome.state, MutationState::Accepted);
        let reqs = main.transport().requests();
        assert_eq!(reqs.len(), 3);
        assert!(reqs[2].url.ends_with("/api/efast/v1/file/osendupload"));
    }

    #[tokio::test]
    async fn download_strips_forbidden_headers_and_rejects_insecure_object_urls() {
        assert!(validate_object_url("http://oss.example.edu/file").is_err());
        assert!(validate_object_url("https://user:pw@oss.example.edu/file").is_err());
        assert!(validate_object_url("https://127.0.0.1/file").is_err());
        assert!(validate_object_url("https://localhost/file").is_err());
        assert!(validate_object_url("https://localhost./file").is_err());
        assert!(validate_object_url("https://sub.localhost./file").is_err());
        assert!(validate_object_url("https://10.0.0.1/file").is_err());
        assert!(validate_object_url("https://172.16.0.1/file").is_err());
        assert!(validate_object_url("https://192.168.1.1/file").is_err());
        assert!(validate_object_url("https://100.64.0.1/file").is_err());
        assert!(validate_object_url("https://169.254.169.254/latest").is_err());
        assert!(validate_object_url("https://[::ffff:127.0.0.1]/file").is_err());
        assert!(validate_object_url("https://[::ffff:169.254.169.254]/file").is_err());
        assert!(validate_object_url("https://[fe80::1]/file").is_err());
        assert!(validate_object_url("https://[fc00::1]/file").is_err());
        assert!(validate_object_url("https://oss.bhpan.buaa.edu.cn/file?sig=1").is_ok());

        let mut bin_resp = HttpResponse::new(200, "https://oss.bhpan.buaa.edu.cn/dl", "");
        bin_resp.bytes = Some(b"PDFDATA".to_vec());
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"name":"doc.pdf","size":7,"authrequest":["GET","https://oss.bhpan.buaa.edu.cn/dl","Cookie: evil=1","Authorization: Bearer leak","x-amz-date: 20261218"]}"#,
            )),
            Ok(bin_resp),
        ]);
        let main = main_session_with_castgc(transport);
        let dl = download_file(&main, "PERSONAL-TOK", "gns://P/DOC", &|| Ok(()))
            .await
            .expect("download");
        assert_eq!(dl.name, "doc.pdf");
        assert_eq!(dl.bytes, b"PDFDATA");
        let obj_req = &main.transport().requests()[1];
        assert!(obj_req.header_value("Cookie").is_none());
        assert!(obj_req.header_value("Authorization").is_none());
        assert_eq!(obj_req.header_value("x-amz-date"), Some("20261218"));
    }

    #[tokio::test]
    async fn mutations_route_dir_vs_file_endpoints_by_item_kind() {
        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(200, "", "{}")),
            Ok(HttpResponse::new(200, "", "{}")),
            Ok(HttpResponse::new(200, "", "{}")),
            Ok(HttpResponse::new(200, "", "{}")),
            Ok(HttpResponse::new(200, "", r#"{"docid":"gns://P/C1"}"#)),
            Ok(HttpResponse::new(200, "", r#"{"docid":"gns://P/C2"}"#)),
            Ok(HttpResponse::new(200, "", "{}")),
            Ok(HttpResponse::new(200, "", "{}")),
        ]);
        let main = main_session_with_castgc(transport);

        assert_eq!(
            rename_item(
                &main,
                "T",
                "gns://F1",
                BhpanItemKind::File,
                "a.pdf",
                &|| Ok(())
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            rename_item(
                &main,
                "T",
                "gns://D1",
                BhpanItemKind::Folder,
                "目录",
                &|| Ok(())
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            move_item(
                &main,
                "T",
                "gns://F1",
                BhpanItemKind::File,
                "gns://P",
                &|| Ok(())
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            move_item(
                &main,
                "T",
                "gns://D1",
                BhpanItemKind::Folder,
                "gns://P",
                &|| Ok(())
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            copy_item(
                &main,
                "PERSONAL-TOK",
                Some("SHARE-TOK"),
                "gns://SH/FILE",
                BhpanItemKind::File,
                "gns://P/DEST",
                &|| Ok(()),
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            copy_item(
                &main,
                "PERSONAL-TOK",
                None,
                "gns://P/DIR",
                BhpanItemKind::Folder,
                "gns://P/DEST",
                &|| Ok(()),
            )
            .await
            .outcome
            .state,
            MutationState::Accepted
        );
        assert_eq!(
            delete_item(&main, "T", "gns://F1", BhpanItemKind::File, &|| Ok(()))
                .await
                .outcome
                .state,
            MutationState::Accepted
        );
        assert_eq!(
            delete_item(&main, "T", "gns://D1", BhpanItemKind::Folder, &|| Ok(()))
                .await
                .outcome
                .state,
            MutationState::Accepted
        );

        let reqs = main.transport().requests();
        assert_eq!(reqs.len(), 8);
        assert!(reqs[0].url.ends_with("/api/efast/v1/file/rename"));
        assert!(reqs[1].url.ends_with("/api/efast/v1/dir/rename"));
        assert!(reqs[2].url.ends_with("/api/efast/v1/file/move"));
        assert!(reqs[3].url.ends_with("/api/efast/v1/dir/move"));
        assert!(reqs[4].url.ends_with("/api/efast/v1/file/copy"));
        assert_eq!(
            reqs[4].header_value("Authorization"),
            Some("Bearer PERSONAL-TOK")
        );
        assert_eq!(
            reqs[4].header_value("X-AS-Authorization"),
            Some("Bearer SHARE-TOK")
        );
        assert!(reqs[5].url.ends_with("/api/efast/v1/dir/copy"));
        assert!(reqs[5].header_value("X-AS-Authorization").is_none());
        assert!(reqs[6].url.ends_with("/api/efast/v1/file/delete"));
        assert!(reqs[7].url.ends_with("/api/efast/v1/dir/delete"));
    }

    #[tokio::test]
    async fn open_share_propagates_5xx_as_unavailable_and_ignores_deleted_cookie() {
        assert_eq!(
            extract_set_cookie_value(
                &[
                    "link_token:S1=\"REAL-TOK\"; Path=/".into(),
                    "link_token:S1=; Max-Age=0; Path=/".into(),
                ],
                "link_token:S1",
            )
            .as_deref(),
            Some("REAL-TOK")
        );

        let transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"title":"资料","password_required":true,"type":"anonymous"}"#,
            )),
            Ok(HttpResponse::new(503, "", "service unavailable")),
        ]);
        let main = main_session_with_castgc(transport);
        let err = open_share(&main, "S1", Some("1234"), &|| Ok(()))
            .await
            .expect_err("503 unavailable");
        assert_eq!(err.code, ErrorCode::ServiceUnavailable);
    }

    #[tokio::test]
    async fn sub_objects_breaks_on_repeated_cursor_and_does_not_fallback_on_api_404() {
        let loop_transport = ScriptedTransport::new(vec![
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"dirs":[],"files":[{"id":"gns://R/F1","name":"a.txt","size":1}],"next_marker":"same"}"#,
            )),
            Ok(HttpResponse::new(
                200,
                "",
                r#"{"dirs":[],"files":[],"next_marker":"same"}"#,
            )),
        ]);
        let main_loop = main_session_with_castgc(loop_transport);
        let listing = list_dir(&main_loop, "TOK", "gns://R", BhpanScope::Personal, &|| {
            Ok(())
        })
        .await
        .expect("cursor loop guarded");
        assert!(!listing.complete);
        assert_eq!(main_loop.transport().requests().len(), 2);

        let api_404_transport = ScriptedTransport::new(vec![Ok(HttpResponse::new(
            404,
            "",
            r#"{"code":404002005,"message":"not found"}"#,
        ))]);
        let main_404 = main_session_with_castgc(api_404_transport);
        let err = list_dir(
            &main_404,
            "TOK",
            "gns://R",
            BhpanScope::Personal,
            &|| Ok(()),
        )
        .await
        .expect_err("api 404");
        assert_eq!(err.code, ErrorCode::BusinessRejected);
        assert_eq!(main_404.transport().requests().len(), 1);
    }
}
