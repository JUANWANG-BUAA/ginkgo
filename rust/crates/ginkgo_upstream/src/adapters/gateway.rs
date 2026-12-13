//! Shared WebVPN gateway login detection and redirect-target hardening.
use crate::{
    auth::redirect,
    foundation::{http::HttpResponse, webvpn},
    AppError, ErrorCode,
};

pub(crate) fn webvpn_login_required() -> AppError {
    AppError::with_detail(ErrorCode::AccessPolicyDenied, "webvpn_login_required")
}

/// True when `raw` points to the WebVPN gateway login endpoint (case-insensitive host).
pub(crate) fn is_gateway_login_url(raw: &str) -> bool {
    url::Url::parse(raw).is_ok_and(|url| {
        url.host_str()
            .is_some_and(|h| h.eq_ignore_ascii_case(webvpn::GATEWAY_HOST))
            && url.path().trim_end_matches('/').ends_with("/login")
    })
}

/// True when `response` landed on the WebVPN gateway login page or redirected
/// there via either an absolute or relative `Location` header.
pub(crate) fn is_gateway_login(response: &HttpResponse) -> bool {
    if is_gateway_login_url(&response.final_url) {
        return true;
    }
    if matches!(response.status, 301 | 302 | 303 | 307 | 308)
        && let Some(location) = response.header("location")
    {
        let trimmed = location.trim();
        let joined = url::Url::parse(&response.final_url)
            .and_then(|base| base.join(trimmed))
            .ok();
        if is_gateway_login_url(trimmed) || joined.is_some_and(|u| is_gateway_login_url(u.as_str()))
        {
            return true;
        }
    }
    false
}

/// Reject responses that landed on or redirected to the WebVPN gateway login page.
pub(crate) fn check_gateway_response(response: &HttpResponse) -> Result<(), AppError> {
    if is_gateway_login(response) {
        return Err(webvpn_login_required());
    }
    Ok(())
}

pub(crate) fn has_userinfo(raw: &str, parsed: &url::Url) -> bool {
    let raw_at = raw
        .split_once("://")
        .and_then(|(_, rest)| rest.split(['/', '?', '#']).next())
        .is_some_and(|authority| authority.contains('@'));
    !parsed.username().is_empty() || parsed.password().is_some() || raw_at
}

/// Resolve a redirect `Location` against `base` (unwrapping WebVPN proxying),
/// fail closed on WebVPN gateway login redirects, reject CAS-reported errors,
/// parse as `url::Url`, and reject embedded userinfo (`user:pass@`).
pub(crate) fn resolve_gateway_aware_redirect(
    location: &str,
    base: &str,
    resolve_error: impl FnOnce() -> AppError,
    parse_error: impl FnOnce() -> AppError,
    userinfo_error: impl FnOnce() -> AppError,
) -> Result<url::Url, AppError> {
    let resolved = webvpn::resolve_redirect(location, base).ok_or_else(resolve_error)?;
    if is_gateway_login_url(&resolved) {
        return Err(webvpn_login_required());
    }
    redirect::reject_reported_error(&resolved)?;
    let parsed = url::Url::parse(&resolved).map_err(|_| parse_error())?;
    if has_userinfo(&resolved, &parsed) {
        return Err(userinfo_error());
    }
    Ok(parsed)
}

/// Upgrade an allowlisted HTTP campus callback URL to HTTPS, dropping explicit port 80.
pub(crate) fn upgrade_http_to_https(parsed: &mut url::Url) -> Result<(), AppError> {
    if parsed.scheme() == "http" {
        let port = parsed.port();
        parsed
            .set_scheme("https")
            .map_err(|()| AppError::changed())?;
        if port == Some(80) || port.is_none() {
            parsed.set_port(None).map_err(|()| AppError::changed())?;
        }
    }
    Ok(())
}
