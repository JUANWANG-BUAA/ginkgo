//! SPOC CAS authentication, redirect resolution, and shared request helpers (API.md §7.1).
use super::{
    gateway::{check_gateway_response, resolve_gateway_aware_redirect, upgrade_http_to_https},
    headers::DESKTOP_UA,
};
use crate::{
    auth::{cas, session::Session},
    codecs::homework,
    foundation::http::{HttpRequest, HttpResponse, HttpTransport},
    AppError, ErrorCode,
};

pub const SPOC_BASE: &str = "https://spoc.buaa.edu.cn/spocnewht";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpocAuth {
    pub token: String,
    pub role: String,
}

/// Classify a SPOC answer that is not the expected JSON.
pub(super) fn classify_refusal(response: &HttpResponse) -> AppError {
    cas::module_refusal(&response.final_url, &response.body)
}

pub(super) fn decode(response: &HttpResponse) -> Result<serde_json::Value, AppError> {
    check_gateway_response(response)?;
    if matches!(response.status, 401 | 403) || response.body.trim_start().starts_with('<') {
        return Err(classify_refusal(response));
    }
    if !(200..300).contains(&response.status) {
        return Err(AppError::new(ErrorCode::ServiceUnavailable));
    }
    serde_json::from_str(&response.body)
        .map_err(|_| AppError::with_detail(ErrorCode::ChangedResponse, "spoc_decode_json"))
}

pub(super) fn headers(request: HttpRequest, auth: &SpocAuth) -> HttpRequest {
    request
        .header("User-Agent", DESKTOP_UA)
        .header("Token", &format!("Inco-{}", auth.token))
        .header("RoleCode", &auth.role)
        .header("X-Requested-With", "XMLHttpRequest")
        .header("Accept", "application/json, text/javascript, */*; q=0.01")
}

pub(super) async fn get<T: HttpTransport>(
    session: &Session<T>,
    auth: &SpocAuth,
    path: &str,
) -> Result<serde_json::Value, AppError> {
    let (response, _) = follow_spoc_redirects(
        session,
        headers(HttpRequest::get(format!("{SPOC_BASE}{path}")), auth),
    )
    .await?;
    let value = decode(&response)?;
    Ok(homework::content(&value)?.clone())
}

// API.md §7.1 and SpocHomeworkClient.swift: SPA -> full CAS callback -> role.
pub async fn authenticate<T: HttpTransport>(session: &Session<T>) -> Result<SpocAuth, AppError> {
    // Match Swift's best-effort landing warmup so a transient SPA page hiccup
    // never aborts the actual CAS ticket exchange, while avoiding a second
    // 10s connect timeout when the host is already unreachable on this route.
    if let Err(err) = follow_spoc_redirects(
        session,
        HttpRequest::get("https://spoc.buaa.edu.cn/spocnew/")
            .header("User-Agent", DESKTOP_UA)
            .header("Accept", "text/html,application/xhtml+xml"),
    )
    .await
        && matches!(
            err.code,
            ErrorCode::NetworkUnreachable
                | ErrorCode::ModuleAuthRequired
                | ErrorCode::AccessPolicyDenied
        )
    {
        return Err(err);
    }
    let (callback, redirected_token) = follow_spoc_redirects(
        session,
        HttpRequest::get(format!("{SPOC_BASE}/cas"))
            .header("User-Agent", DESKTOP_UA)
            .header("Accept", "text/html,application/xhtml+xml"),
    )
    .await?;
    check_gateway_response(&callback)?;
    let url = url::Url::parse(&callback.final_url)
        .map_err(|_| AppError::with_detail(ErrorCode::ChangedResponse, "spoc_callback_url"))?;
    let token = extract_spoc_token(&url)
        .or(redirected_token)
        .ok_or_else(AppError::session_expired)?;
    let response = session
        .send_with_fallback(
            HttpRequest::post_form(
                format!("{SPOC_BASE}/sys/casLogin"),
                serde_json::json!({"token": token}).to_string(),
            )
            .header("User-Agent", DESKTOP_UA)
            .header("Content-Type", "application/json")
            .header("Token", &format!("Inco-{token}"))
            .header("X-Requested-With", "XMLHttpRequest")
            .header("Accept", "application/json, text/javascript, */*; q=0.01"),
        )
        .await?;
    let value = decode(&response)?;
    let role_data = homework::content(&value)?;
    fn role(value: &serde_json::Value) -> Option<String> {
        match value {
            serde_json::Value::String(s) if !s.is_empty() => Some(s.clone()),
            serde_json::Value::Number(n) => Some(n.to_string()),
            serde_json::Value::Array(items) => items.iter().find_map(role),
            _ => None,
        }
    }
    // The school's SPA presents role[].jsmc and sends the selected jsdm as
    // RoleCode. Prefer an explicitly named student role; never guess numeric
    // codes or infer per-course membership from the account-level role.
    let student_role = role_data["role"].as_array().and_then(|roles| {
        roles.iter().find_map(|item| {
            let label = item["jsmc"].as_str()?.trim();
            matches!(label, "学生" | "本科生" | "研究生")
                .then(|| role(&item["jsdm"]))
                .flatten()
        })
    });
    let code = student_role
        .or_else(|| {
            ["jsdm", "rolecode", "jsdmList"]
                .iter()
                .find_map(|key| role(&role_data[key]))
                .or_else(|| {
                    role_data["role"]
                        .as_array()?
                        .iter()
                        .find_map(|item| role(&item["jsdm"]))
                })
        })
        .ok_or_else(|| AppError::with_detail(ErrorCode::ChangedResponse, "spoc_role_missing"))?;
    Ok(SpocAuth { token, role: code })
}

/// Resolve a SPOC/SSO GET redirect. Like `evaluation_http` on the same
/// `spoc.buaa.edu.cn` host, INCO/Spring behind TLS-terminating nginx may emit
/// `http://spoc.buaa.edu.cn/...` callbacks; safely upgrade only `spoc.buaa.edu.cn`
/// and `sso.buaa.edu.cn/login` to HTTPS on default ports.
pub(super) fn resolve_spoc_redirect(location: &str, base: &str) -> Result<String, AppError> {
    let mut parsed = resolve_gateway_aware_redirect(
        location,
        base,
        || AppError::with_detail(ErrorCode::ChangedResponse, "spoc_redirect_resolve"),
        || AppError::with_detail(ErrorCode::ChangedResponse, "spoc_redirect_url"),
        || AppError::with_detail(ErrorCode::ChangedResponse, "spoc_redirect_userinfo"),
    )?;
    let allowed = match parsed.scheme() {
        "https" => {
            parsed.port_or_known_default() == Some(443)
                && matches!(
                    parsed.host_str(),
                    Some("spoc.buaa.edu.cn" | "sso.buaa.edu.cn")
                )
        }
        "http" => {
            parsed.port_or_known_default() == Some(80)
                && match parsed.host_str() {
                    Some("spoc.buaa.edu.cn") => true,
                    Some("sso.buaa.edu.cn") => parsed.path() == "/login",
                    _ => false,
                }
        }
        _ => false,
    };
    if !allowed {
        let tag = match parsed.scheme() {
            "https" => "spoc_redirect_https_host",
            "http" => "spoc_redirect_http_host",
            _ => "spoc_redirect_scheme",
        };
        return Err(AppError::with_detail(ErrorCode::ChangedResponse, tag));
    }
    upgrade_http_to_https(&mut parsed)?;
    Ok(parsed.into())
}

pub(super) async fn follow_spoc_redirects<T: HttpTransport>(
    session: &Session<T>,
    initial: HttpRequest,
) -> Result<(HttpResponse, Option<String>), AppError> {
    let mut current = initial;
    let mut seen_token: Option<String> = None;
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
        let response = session.send_with_fallback(current).await?;
        check_gateway_response(&response)?;
        if let Ok(parsed) = url::Url::parse(&response.final_url)
            && parsed.host_str() == Some("spoc.buaa.edu.cn")
            && let Some(token) = extract_spoc_token(&parsed)
        {
            seen_token = Some(token);
        }
        if !(300..400).contains(&response.status) {
            return Ok((response, seen_token));
        }
        let Some(location) = response.header("location") else {
            return Ok((response, seen_token));
        };
        let next = resolve_spoc_redirect(location, &response.final_url)?;
        if let Ok(parsed) = url::Url::parse(&next)
            && parsed.host_str() == Some("spoc.buaa.edu.cn")
            && let Some(token) = extract_spoc_token(&parsed)
        {
            seen_token = Some(token);
        }
        current = HttpRequest::get(next);
        current.headers.extend(negotiation);
    }
    Err(AppError::new(ErrorCode::RedirectLimit))
}

fn extract_spoc_token(url: &url::Url) -> Option<String> {
    if let Some((_, value)) = url
        .query_pairs()
        .find(|(key, value)| key == "token" && !value.is_empty())
    {
        return Some(value.into_owned());
    }
    let fragment = url.fragment()?;
    let (_, query) = fragment.split_once('?')?;
    url::form_urlencoded::parse(query.as_bytes())
        .find(|(key, value)| key == "token" && !value.is_empty())
        .map(|(_, value)| value.into_owned())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::test_support::MockTransport;
    use serde_json::json;

    #[tokio::test]
    async fn explicit_student_role_wins_without_guessing_numeric_codes() {
        for (payload, expected) in [
            (
                json!({"jsdm": "teacher-code", "role": [
                    {"jsdm": "ta-code", "jsmc": "助教"},
                    {"jsdm": "student-code", "jsmc": "学生"}
                ]}),
                "student-code",
            ),
            (
                json!({"role": [{"jsdm": "ta-code", "jsmc": "助教"}]}),
                "ta-code",
            ),
            (
                json!({"jsdm": "existing-code", "role": [
                    {"jsdm": "unknown-code", "jsmc": "未知身份"}
                ]}),
                "existing-code",
            ),
        ] {
            let transport = MockTransport::with_responses(vec![
                HttpResponse::new(200, "https://spoc.buaa.edu.cn/spocnew/", "spa"),
                HttpResponse::new(
                    404,
                    "https://spoc.buaa.edu.cn/spocnew/cas?token=fixture",
                    "",
                ),
                HttpResponse::new(
                    200,
                    "role",
                    json!({"code":200,"content":payload}).to_string(),
                ),
            ]);
            assert_eq!(
                authenticate(&Session::new(transport)).await.unwrap().role,
                expected
            );
        }
    }

    #[tokio::test]
    async fn authenticate_upgrades_http_spoc_callback_and_detects_webvpn_login_redirect() {
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(200, "https://spoc.buaa.edu.cn/spocnew/", "spa"),
            HttpResponse::new(302, format!("{SPOC_BASE}/cas"), "").with_header(
                "Location",
                "http://spoc.buaa.edu.cn/spocnew/cas?token=fixture-http-token",
            ),
            HttpResponse::new(
                404,
                "https://spoc.buaa.edu.cn/spocnew/cas?token=fixture-http-token",
                "",
            ),
            HttpResponse::new(
                200,
                format!("{SPOC_BASE}/sys/casLogin"),
                json!({"code": 200, "content": {"rolecode": "01"}}).to_string(),
            ),
        ]);
        let auth = authenticate(&Session::new(transport.clone()))
            .await
            .expect("http spoc callback upgraded");
        assert_eq!(auth.token, "fixture-http-token");
        assert_eq!(auth.role, "01");
        assert_eq!(
            transport.requests()[2].url,
            "https://spoc.buaa.edu.cn/spocnew/cas?token=fixture-http-token"
        );

        let gateway_transport = MockTransport::with_responses(vec![
            HttpResponse::new(200, "https://spoc.buaa.edu.cn/spocnew/", "spa"),
            HttpResponse::new(302, format!("{SPOC_BASE}/cas"), "")
                .with_header("Location", "https://d.buaa.edu.cn/login"),
        ]);
        let err = authenticate(&Session::new(gateway_transport))
            .await
            .expect_err("gateway redirect");
        assert_eq!(err.code, ErrorCode::AccessPolicyDenied);
        assert_eq!(err.detail.as_deref(), Some("webvpn_login_required"));

        assert_eq!(
            resolve_spoc_redirect("http://evil.example/cas?token=x", SPOC_BASE)
                .expect_err("foreign host")
                .detail
                .as_deref(),
            Some("spoc_redirect_http_host")
        );
    }
}
