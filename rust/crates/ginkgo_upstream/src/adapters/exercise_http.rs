//! On-demand read only. Use the active campus session; stop at any login UI.
use super::gateway::{check_gateway_response, resolve_gateway_aware_redirect};
use crate::{
    auth::session::Session,
    codecs::exercise,
    foundation::{
        http::{HttpRequest, HttpTransport},
        webvpn,
    },
    AppError,
};
use ginkgo_domain::features::exercise::ExerciseCounts;
use url::Url;

pub(crate) const OAUTH: &str = concat!(
    "https://app.buaa.edu.cn/uc/api/oauth/index?",
    "redirect=https%3A%2F%2Fygdk.buaa.edu.cn%2F%23%2Fhome",
    "&appid=200230221144501510&state=STATE&qrcode=1",
);
const LOGIN: &str = "https://ygdk.buaa.edu.cn/api/Front/Clockin/User/campusAppLogin";
const TYPES: &str = "https://ygdk.buaa.edu.cn/api/Front/Clockin/Classify/getList";
const COUNTS: &str = "https://ygdk.buaa.edu.cn/api/Front/Clockin/Clockin/getCount";

fn callback(location: &str, base: &str) -> Result<String, AppError> {
    let url = resolve_gateway_aware_redirect(
        location,
        base,
        AppError::changed,
        AppError::changed,
        AppError::changed,
    )?;
    if url.scheme() != "https"
        || url.host_str() != Some("ygdk.buaa.edu.cn")
        || url.port().is_some()
        || url.path() != "/"
    {
        return Err(AppError::module_auth_required());
    }
    let query = match url.fragment() {
        None | Some("/home") => url.query(),
        Some(f) if url.query().is_none() => f.strip_prefix("/home?"),
        _ => None,
    }
    .ok_or_else(AppError::changed)?;
    let mut code = None;
    for (key, value) in url::form_urlencoded::parse(query.as_bytes()) {
        match key.as_ref() {
            "state" if value != "STATE" => return Err(AppError::changed()),
            "code" if code.is_none() && !value.trim().is_empty() && value.len() <= 1024 => {
                code = Some(value.into_owned())
            }
            "code" | "error" => return Err(AppError::changed()),
            _ => {}
        }
    }
    code.ok_or_else(AppError::module_auth_required)
}

async fn request<T: HttpTransport>(
    session: &Session<T>,
    mut request: HttpRequest,
) -> Result<serde_json::Value, AppError> {
    request.response_limit = Some(128 * 1024);
    let url = request.url.clone();
    let response = session.send(request).await?;
    check_gateway_response(&response)?;
    if matches!(response.status, 301..=303 | 307 | 308 | 401 | 403) {
        return Err(AppError::module_auth_required());
    }
    if response.status != 200 {
        return Err(AppError::unavailable());
    }
    if webvpn::unwrap(&response.final_url) != url {
        return Err(AppError::changed());
    }
    exercise::result(&response.body)
}

pub(crate) async fn load<T: HttpTransport>(
    session: &Session<T>,
    check: impl Fn() -> Result<(), AppError>,
) -> Result<ExerciseCounts, AppError> {
    check()?;
    // A restored UC identity alone does not authorize campus-app OAuth.
    // Reuse only the existing activation GET. Never retry or submit credentials here.
    super::classroom_http::activate_campus_app(session)
        .await
        .map_err(|error| match error.code {
            crate::ErrorCode::SessionExpired => AppError::module_auth_required(),
            _ => error,
        })?;
    check()?;
    let mut start = HttpRequest::get(OAUTH);
    start.response_limit = Some(128 * 1024);
    let response = session.send(start).await?;
    check_gateway_response(&response)?;
    if !matches!(response.status, 301..=303 | 307 | 308) {
        return Err(if response.status >= 500 {
            AppError::unavailable()
        } else {
            AppError::module_auth_required()
        });
    }
    let code = callback(
        response.header("location").ok_or_else(AppError::changed)?,
        &response.final_url,
    )?;
    let mut login = Url::parse(LOGIN).expect("fixed login");
    login.query_pairs_mut().append_pair("code", &code);
    check()?;
    let (uid, token) =
        exercise::identity(&request(session, HttpRequest::get(login.as_str())).await?)?;
    let form = |url: &str, category: Option<u32>| {
        let mut data = url::form_urlencoded::Serializer::new(String::new());
        if let Some(id) = category {
            data.append_pair("classify_id", &id.to_string());
        }
        data.append_pair("uid", &uid.to_string())
            .append_pair("token", &token);
        HttpRequest::post_form(url, data.finish()).header(
            "Content-Type",
            "application/x-www-form-urlencoded;charset=utf-8",
        )
    };
    check()?;
    let category = exercise::sports_id(&request(session, form(TYPES, None)).await?)?;
    check()?;
    let counts = request(session, form(COUNTS, Some(category))).await?;
    check()?;
    exercise::counts(&counts)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        foundation::http::{HttpMethod, HttpResponse},
        test_support::MockTransport,
        ErrorCode,
    };
    use std::cell::Cell;

    const LANDING: &str = "https://app.buaa.edu.cn/site/classRoomQuery/index";

    fn responses() -> Vec<HttpResponse> {
        vec![
            HttpResponse::new(200, LANDING, "").with_set_cookie("campus=synthetic; Path=/; Secure"),
            HttpResponse::new(302, OAUTH, "").with_header(
                "Location",
                "https://ygdk.buaa.edu.cn/#/home?code=a%2Bb&state=STATE",
            ),
            HttpResponse::new(
                200,
                format!("{LOGIN}?code=a%2Bb"),
                r#"{"code":1,"result":{"data":{"uid":"42","token":"x%2By/z"}}}"#,
            ),
            HttpResponse::new(
                200,
                TYPES,
                r#"{"code":"1","result":{"list":[{"name":"艺术","classify_id":1},{"name":"体育活动","classify_id":"7"}]}}"#,
            ),
            HttpResponse::new(
                200,
                COUNTS,
                r#"{"code":1,"result":{"term_count":27,"week_count":5,"week_num":4,"term_good_count":16,"term_good_count_show":11,"td_count":"18","match_count":3}}"#,
            ),
        ]
    }
    #[tokio::test]
    async fn exercise_read_uses_selected_category_and_only_official_read_requests() {
        // Model the cross-host hop so the campus cookie belongs to the actual issuer.
        let mut chain = responses();
        chain.insert(
            0,
            HttpResponse::new(302, crate::adapters::classroom_http::ACTIVATION_URL, "")
                .with_header("Location", LANDING),
        );
        let transport = MockTransport::with_responses(chain);
        let data = load(&Session::new(transport.clone()), || Ok(()))
            .await
            .unwrap();
        assert_eq!(data.total(), Some(32));
        assert_eq!(data.capped_week(), Some(4));
        assert_eq!(data.submitted, Some(27));
        let requests = transport.requests();
        assert_eq!(requests.len(), 6);
        let (activation, requests) = requests.split_first().unwrap();
        assert_eq!(activation.method, HttpMethod::Get);
        assert_eq!(
            activation.url,
            crate::adapters::classroom_http::ACTIVATION_URL
        );
        assert!(activation.body.is_none());
        assert_eq!(activation.header_value("Accept"), Some("application/json"));
        assert!(activation.header_value("User-Agent").is_some());
        let (landing, requests) = requests.split_first().unwrap();
        assert_eq!(landing.url, LANDING);
        assert_eq!(landing.method, HttpMethod::Get);
        assert!(landing.body.is_none());
        assert_eq!(requests[0].header_value("Cookie"), Some("campus=synthetic"));
        assert!(requests[1..]
            .iter()
            .all(|r| r.header_value("Cookie").is_none()));
        assert_eq!(requests[0].url, OAUTH);
        assert_eq!(requests[1].url, format!("{LOGIN}?code=a%2Bb"));
        assert!(requests[..2]
            .iter()
            .all(|r| r.method == HttpMethod::Get && r.body.is_none()));
        assert_eq!(requests[2].url, TYPES);
        assert_eq!(requests[3].url, COUNTS);
        assert_eq!(requests[2].body.as_deref(), Some("uid=42&token=x%2By%2Fz"));
        assert_eq!(
            requests[3].body.as_deref(),
            Some("classify_id=7&uid=42&token=x%2By%2Fz")
        );
        assert!(requests[2..].iter().all(|r| r.method == HttpMethod::Post
            && r.header_value("Content-Type")
                == Some("application/x-www-form-urlencoded;charset=utf-8")));
    }
    #[tokio::test]
    async fn exercise_owner_change_and_expiry_stop_without_replay() {
        let transport = MockTransport::with_responses(responses());
        let n = Cell::new(0);
        let err = load(&Session::new(transport.clone()), || {
            n.set(n.get() + 1);
            if n.get() > 2 {
                Err(AppError::session_expired())
            } else {
                Ok(())
            }
        })
        .await
        .unwrap_err();
        assert_eq!(err.code, ErrorCode::SessionExpired);
        assert_eq!(transport.request_count(), 2);
        let mut chain = responses();
        chain[3] = HttpResponse::new(200, TYPES, r#"{"code":-98}"#);
        let transport = MockTransport::with_responses(chain);
        assert_eq!(
            load(&Session::new(transport.clone()), || Ok(()))
                .await
                .unwrap_err()
                .code,
            ErrorCode::ModuleAuthRequired
        );
        assert_eq!(transport.request_count(), 4);
    }
    #[tokio::test]
    async fn exercise_stops_before_oauth_on_campus_login_or_owner_change() {
        let challenge = HttpResponse::new(200, "https://sso.buaa.edu.cn/login", "统一身份认证");
        let transport = MockTransport::with_responses(vec![challenge]);
        let err = load(&Session::new(transport.clone()), || Ok(()))
            .await
            .unwrap_err();
        assert_eq!(err.code, ErrorCode::ModuleAuthRequired);
        assert_eq!(transport.request_count(), 1);
        assert_eq!(
            transport.requests()[0].url,
            crate::adapters::classroom_http::ACTIVATION_URL
        );

        let transport = MockTransport::with_responses(responses());
        let first = Cell::new(true);
        let err = load(&Session::new(transport.clone()), || {
            if first.replace(false) {
                Ok(())
            } else {
                Err(AppError::session_expired())
            }
        })
        .await
        .unwrap_err();
        assert_eq!(err.code, ErrorCode::SessionExpired);
        assert_eq!(transport.request_count(), 1);
    }

    #[test]
    fn exercise_refuses_ambiguous_or_external_callbacks() {
        for target in [
            "https://example.org/?code=x",
            "https://ygdk.buaa.edu.cn@example.org/?code=x",
            "https://ygdk.buaa.edu.cn/?code=a&code=b",
            "https://ygdk.buaa.edu.cn/?code=a&state=other",
            "https://app.buaa.edu.cn/uc/wap/login",
            "http://ygdk.buaa.edu.cn/?code=a",
        ] {
            assert!(callback(target, OAUTH).is_err());
        }
        assert_eq!(
            callback("https://ygdk.buaa.edu.cn/?code=ok#/home", OAUTH).unwrap(),
            "ok"
        );
    }
}
