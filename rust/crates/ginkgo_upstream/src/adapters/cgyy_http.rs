//! CGYY fixed direct routing, signed read-only endpoints (API §6B).
use super::redirect_chain::follow_direct_campus_redirects;
use crate::{
    auth::{cas, session::Session, Credentials},
    codecs::cgyy,
    foundation::http::{HttpRequest, HttpResponse, HttpTransport},
    AppError, ErrorCode,
};
use md5::{Digest, Md5};
use serde_json::Value;
use std::collections::BTreeMap;
const BASE: &str = "https://cgyy.buaa.edu.cn/venue-zhjs-server";
const PREFIX: &str = "c640ca392cd45fb3a55b00a63a86c618";
pub fn sign(path: &str, params: &BTreeMap<String, String>, timestamp: i64) -> String {
    let mut payload = format!("{PREFIX}/{}", path.trim_start_matches('/'));
    for (key, value) in params {
        if ![
            "gmtCreate",
            "gmtModified",
            "creator",
            "modifier",
            "id",
            "_index",
            "_rowKey",
        ]
        .contains(&key.as_str())
            && !value.is_empty()
        {
            payload.push_str(key);
            payload.push_str(value);
        }
    }
    payload.push_str(&format!("{timestamp} {PREFIX}"));
    format!("{:x}", Md5::digest(payload.as_bytes()))
}
fn request(
    path: &str,
    mut params: BTreeMap<String, String>,
    token: Option<&str>,
    sso: Option<&str>,
) -> HttpRequest {
    let timestamp = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis() as i64;
    let post = path == "/api/login"
        || path.starts_with("/api/reservation/order/")
        || path.starts_with("/api/orders/new/cancel/")
        || path == "/api/captcha/check";
    if !post {
        params
            .entry("nocache".into())
            .or_insert_with(|| timestamp.to_string());
    }
    let signature = sign(path, &params, timestamp);
    let query = url::form_urlencoded::Serializer::new(String::new())
        .extend_pairs(&params)
        .finish();
    let mut request = if post {
        HttpRequest::post_form(format!("{BASE}{path}"), query)
    } else {
        HttpRequest::get(format!("{BASE}{path}?{query}"))
    };
    request = request
        .header("Accept", "application/json, text/plain, */*")
        .header(
            "Referer",
            "https://cgyy.buaa.edu.cn/venue-zhjs/mobileReservation",
        )
        .header("app-key", "8fceb735082b5a529312040b58ea780b")
        .header("timestamp", &timestamp.to_string())
        .header("sign", &signature);
    if let Some(token) = token {
        request = request.header("cgAuthorization", token);
    }
    if let Some(sso) = sso {
        request = request.header("Sso-Token", sso);
    }
    request
}
fn parse_response(response: HttpResponse) -> Result<Value, AppError> {
    if response.status == 401 || cas::is_login_redirect(&response.final_url, &response.body) {
        return Err(AppError::session_expired());
    }
    if response.status != 200 {
        return Err(AppError::unavailable());
    }
    let value: Value = serde_json::from_str(&response.body).map_err(|_| AppError::changed())?;
    cgyy::envelope(&value)?;
    Ok(value)
}
async fn decode<T: HttpTransport>(
    session: &Session<T>,
    request: HttpRequest,
) -> Result<Value, AppError> {
    let response = session.send_direct(request).await?;
    parse_response(response)
}
async fn decode_anonymous<T: HttpTransport + Sync>(
    session: &Session<T>,
    request: HttpRequest,
) -> Result<Value, AppError> {
    let response = session
        .send_anonymous(request, crate::auth::session::RouteMode::Direct)
        .await?;
    parse_response(response)
}
fn validated_cas_action(base_url: &str, raw_action: Option<&str>) -> Result<url::Url, AppError> {
    let raw = raw_action.unwrap_or(base_url);
    let action = url::Url::parse(base_url)
        .and_then(|u| u.join(raw))
        .map_err(|_| AppError::changed())?;
    if action.scheme() != "https"
        || action.host_str() != Some("sso.buaa.edu.cn")
        || !action.username().is_empty()
        || action.password().is_some()
        || !matches!(action.port(), None | Some(443))
    {
        return Err(AppError::changed());
    }
    Ok(action)
}
async fn follow<T: HttpTransport>(
    session: &Session<T>,
    response: HttpResponse,
) -> Result<HttpResponse, AppError> {
    follow_direct_campus_redirects(session, response, 10).await
}
pub async fn login<T: HttpTransport>(
    session: &Session<T>,
    credentials: Option<&Credentials>,
) -> Result<String, AppError> {
    let response = session
        .send_direct(HttpRequest::get(format!("{BASE}/sso/manageLogin")))
        .await?;
    let response = follow(session, response).await?;
    if cas::extract_execution(&response.body).is_some() {
        if cas::detect_captcha(&response.body).is_some() {
            return Err(AppError::new(ErrorCode::CaptchaRequired));
        }
        let credential = credentials.ok_or_else(AppError::session_expired)?;
        let raw_action = cas::extract_login_form_action(&response.body);
        let action = validated_cas_action(&response.final_url, raw_action.as_deref())?;
        let form = cas::form_urlencode(&cas::login_fields(
            &response.body,
            &credential.username,
            &credential.password,
            None,
        ));
        let posted = session
            .send_direct(HttpRequest::post_form(action.as_str(), form))
            .await?;
        let posted = follow(session, posted).await?;
        if cas::detect_captcha(&posted.body).is_some() {
            return Err(AppError::new(ErrorCode::CaptchaRequired));
        }
        if cas::extract_execution(&posted.body).is_some() {
            return Err(AppError::session_expired());
        }
        let refreshed = session
            .send_direct(HttpRequest::get(format!("{BASE}/sso/manageLogin")))
            .await?;
        follow(session, refreshed).await?;
    }
    let sso = session
        .direct_cookie_value(
            "https://cgyy.buaa.edu.cn/venue-zhjs-server/",
            "sso_buaa_zhjs_token",
        )
        .ok_or_else(AppError::session_expired)?;
    let value = decode(
        session,
        request("/api/login", BTreeMap::new(), None, Some(&sso)),
    )
    .await?;
    value["data"]["token"]["access_token"]
        .as_str()
        .filter(|s| !s.is_empty())
        .map(str::to_owned)
        .ok_or_else(AppError::changed)
}
const PAGE: &str = "page";
const SIZE: &str = "size";
/// Official mobile page size for `/api/orders/mine` (§6B.1).
pub const ORDERS_PAGE_SIZE: i64 = 5;
/// Hard bound on the pages one read may walk. This is deliberately small: a
/// short visible history is reported as such instead of scanning everything.
pub const ORDERS_MAX_PAGES: i64 = 4;

pub async fn load<T: HttpTransport + Sync>(
    session: &Session<T>,
    kind: &str,
    site: i64,
    date: &str,
    token: Option<&str>,
) -> Result<Value, AppError> {
    if kind == "venues" {
        let params = BTreeMap::from([
            ("page".into(), "-1".into()),
            ("size".into(), "-1".into()),
            ("reservationRoleId".into(), "3".into()),
        ]);
        return decode_anonymous(
            session,
            request("/api/front/website/venues", params, None, None),
        )
        .await;
    }
    if kind == "order" {
        if site <= 0 {
            return Err(AppError::invalid());
        }
        return decode(
            session,
            request(&format!("/api/orders/{site}"), BTreeMap::new(), token, None),
        )
        .await;
    }
    if kind == "lockCode" {
        return decode(
            session,
            request("/api/orders/lock/code", BTreeMap::new(), token, None),
        )
        .await;
    }
    let (path, params) = match kind {
        "day" => (
            "/api/reservation/day/info",
            vec![
                ("searchDate", date.into()),
                ("venueSiteId", site.to_string()),
            ],
        ),
        "orders" => {
            let token = token.ok_or_else(AppError::invalid)?;
            return read_orders(session, token).await;
        }
        _ => return Err(AppError::invalid()),
    };
    decode(
        session,
        request(
            path,
            params.into_iter().map(|(k, v)| (k.into(), v)).collect(),
            token,
            None,
        ),
    )
    .await
}

/// One explicit `page`/`size` orders read. Callers own the bounded paging loop.
pub async fn load_orders<T: HttpTransport>(
    session: &Session<T>,
    page: i64,
    size: i64,
    token: &str,
) -> Result<Value, AppError> {
    if page < 0 || !(1..=50).contains(&size) {
        return Err(AppError::invalid());
    }
    decode(
        session,
        request(
            "/api/orders/mine",
            BTreeMap::from([
                (PAGE.to_owned(), page.to_string()),
                (SIZE.to_owned(), size.to_string()),
            ]),
            Some(token),
            None,
        ),
    )
    .await
}

/// Bounded orders read. Starts at the official page 0 / size 5 and merges at
/// most [`ORDERS_MAX_PAGES`] pages, stopping on a short page, a reported
/// `totalElements` or a repeated id (which means the server re-sorted between
/// pages). The merged rows keep the raw upstream fields so cancellation and
/// read-back checks keep their existing gates.
pub async fn read_orders<T: HttpTransport>(
    session: &Session<T>,
    token: &str,
) -> Result<Value, AppError> {
    let mut rows: Vec<Value> = Vec::new();
    let mut seen = std::collections::HashSet::new();
    let mut total: Option<i64> = None;
    for page in 0..ORDERS_MAX_PAGES {
        let value = load_orders(session, page, ORDERS_PAGE_SIZE, token).await?;
        let data = cgyy::envelope(&value)?;
        let page_rows = match data["content"]
            .as_array()
            .or_else(|| data["list"].as_array())
        {
            Some(rows) => rows,
            None => return Err(AppError::changed()),
        };
        total = cgyy::number(&data["totalElements"]).filter(|count| *count >= 0);
        let mut merged = 0;
        let mut repeated = false;
        for row in page_rows {
            let id = cgyy::number(&row["id"]);
            if let Some(id) = id
                && !seen.insert(id)
            {
                repeated = true;
                break;
            }
            rows.push(row.clone());
            merged += 1;
        }
        let short = (merged as i64) < ORDERS_PAGE_SIZE;
        if repeated || short || total.is_some_and(|count| rows.len() as i64 >= count) {
            break;
        }
    }
    let mut data = serde_json::Map::new();
    data.insert("content".into(), Value::Array(rows));
    if let Some(total) = total {
        data.insert("totalElements".into(), Value::from(total));
    }
    Ok(serde_json::json!({"code": 200, "data": Value::Object(data)}))
}
/// Signed business request; caller owns mutation confirmation and retry policy.
pub async fn business<T: HttpTransport>(
    session: &Session<T>,
    path: &str,
    params: BTreeMap<String, String>,
    token: &str,
) -> Result<Value, AppError> {
    decode(session, request(path, params, Some(token), None)).await
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn signature_matches_apple_vector() {
        assert_eq!(
            sign(
                "/api/front/website/venues",
                &[
                    ("page".into(), "-1".into()),
                    ("size".into(), "-1".into()),
                    ("reservationRoleId".into(), "3".into())
                ]
                .into(),
                1_700_000_000_000
            ),
            "e5293206cc00281c757eed3674ab37ea"
        );
    }

    #[tokio::test]
    async fn venues_read_is_anonymous_and_does_not_carry_or_mutate_direct_cookies() {
        use crate::test_support::MockTransport;

        let transport = MockTransport::with_responses(vec![HttpResponse::new(
            200,
            "https://cgyy.buaa.edu.cn/venue-zhjs-server/api/front/website/venues",
            r#"{"code":200,"data":{"content":[]}}"#,
        )
        .with_set_cookie("SESSION=mutated; Path=/; Secure")]);
        let session = Session::new(transport.clone());
        // Seed a direct cookie on cgyy.buaa.edu.cn; anonymous venues read must
        // neither send it nor import the response's Set-Cookie into direct_jar.
        let mut seeded = crate::foundation::cookie::CookieJar::new();
        seeded.store(
            "https://cgyy.buaa.edu.cn/",
            "SESSION=existing; Path=/; Secure",
            crate::foundation::cookie::CookieJar::now_ms(),
        );
        session.restore_cookies(crate::auth::session::SessionCookies {
            direct: seeded,
            webvpn: crate::foundation::cookie::CookieJar::new(),
        });

        let result = load(&session, "venues", 0, "", Some("should-not-send"))
            .await
            .expect("anonymous venues read");
        assert_eq!(result["code"], 200);
        let requests = transport.requests();
        assert_eq!(requests.len(), 1);
        assert!(
            requests[0].header_value("Cookie").is_none(),
            "public venues read must not carry direct_jar cookies"
        );
        assert!(
            requests[0].header_value("cgAuthorization").is_none(),
            "public venues read must not carry auth token"
        );
        let mut after = session.cookie_snapshot().direct;
        assert_eq!(
            after
                .header_for(
                    "https://cgyy.buaa.edu.cn/",
                    crate::foundation::cookie::CookieJar::now_ms()
                )
                .as_deref(),
            Some("SESSION=existing"),
            "public venues read must not mutate direct_jar"
        );
    }

    #[tokio::test]
    async fn login_rejects_hostile_form_actions_before_posting_credentials() {
        use crate::{foundation::http::HttpMethod, test_support::MockTransport};

        let creds = Credentials {
            username: "sy2501001".into(),
            password: "synthetic-secret".into(),
            captcha_text: None,
        };
        for hostile in [
            "http://sso.buaa.edu.cn/login",
            "https://evil.example/login",
            "https://user@sso.buaa.edu.cn/login",
            "https://user:pass@sso.buaa.edu.cn/login",
            "https://:pass@sso.buaa.edu.cn/login",
            "https://sso.buaa.edu.cn:8443/login",
            "https://sso.buaa.edu.cn.evil.example/login",
        ] {
            assert_eq!(
                validated_cas_action("https://sso.buaa.edu.cn/login", Some(hostile))
                    .expect_err("hostile action must be rejected")
                    .code,
                ErrorCode::ChangedResponse,
                "expected rejection for {hostile}"
            );
            let form =
                format!(r#"<form action="{hostile}"><input name="execution" value="e1s1"></form>"#);
            let transport = MockTransport::with_responses(vec![HttpResponse::new(
                200,
                "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fcgyy.buaa.edu.cn%2F",
                form,
            )]);
            let session = Session::new(transport.clone());
            let err = login(&session, Some(&creds))
                .await
                .expect_err("hostile form must fail closed");
            assert_eq!(err.code, ErrorCode::ChangedResponse);
            assert!(
                transport
                    .requests()
                    .iter()
                    .all(|r| r.method != HttpMethod::Post),
                "credentials must never be POSTed to {hostile}"
            );
        }

        // Valid relative, default-port, and explicit :443 actions are accepted.
        for valid in [
            None,
            Some("/login?service=https%3A%2F%2Fcgyy.buaa.edu.cn%2F"),
            Some("https://sso.buaa.edu.cn/login"),
            Some("https://sso.buaa.edu.cn:443/login"),
        ] {
            assert!(
                validated_cas_action("https://sso.buaa.edu.cn/login", valid).is_ok(),
                "expected acceptance for {valid:?}"
            );
        }
    }

    #[tokio::test]
    async fn follow_rejects_redirect_with_embedded_userinfo() {
        use crate::test_support::MockTransport;
        for hostile in [
            "https://attacker:secret@cgyy.buaa.edu.cn/venue-zhjs-server/",
            "https://attacker@sso.buaa.edu.cn/login",
            "https://:secret@sso.buaa.edu.cn/login",
        ] {
            let transport = MockTransport::with_responses(vec![HttpResponse::new(
                302,
                format!("{BASE}/sso/manageLogin"),
                "",
            )
            .with_header("Location", hostile)]);
            let session = Session::new(transport.clone());
            let err = login(&session, None)
                .await
                .expect_err("redirect with userinfo must fail closed");
            assert_eq!(err.code, ErrorCode::ChangedResponse);
            assert_eq!(transport.request_count(), 1);
        }
    }
}
