//! Shared bounded redirect-following helpers for campus SSO/CAS adapter chains.
use super::gateway::{check_gateway_response, has_userinfo};
use crate::{
    auth::session::Session,
    foundation::http::{HttpRequest, HttpResponse, HttpTransport},
    AppError, ErrorCode,
};

pub(crate) enum RedirectStep<T> {
    Continue(String),
    Stop(T),
}

pub(crate) enum RedirectOutcome<T> {
    Response(HttpResponse),
    ShortCircuit(T),
}

/// Follow up to `max_hops` GET redirects using `Session::send_with_fallback`,
/// rejecting WebVPN gateway login responses on every hop.
pub(crate) async fn follow_get_redirects<T: HttpTransport, R>(
    session: &Session<T>,
    initial_url: String,
    max_hops: usize,
    mut build_request: impl FnMut(&str) -> HttpRequest,
    mut on_redirect: impl FnMut(&str, &str) -> Result<RedirectStep<R>, AppError>,
) -> Result<RedirectOutcome<R>, AppError> {
    let mut current = initial_url;
    for _ in 0..max_hops {
        let response = session.send_with_fallback(build_request(&current)).await?;
        check_gateway_response(&response)?;
        if matches!(response.status, 301 | 302 | 303 | 307 | 308) {
            let location = response.header("location").ok_or_else(AppError::changed)?;
            match on_redirect(location, &response.final_url)? {
                RedirectStep::Continue(next) => {
                    current = next;
                    continue;
                }
                RedirectStep::Stop(value) => return Ok(RedirectOutcome::ShortCircuit(value)),
            }
        }
        return Ok(RedirectOutcome::Response(response));
    }
    Err(AppError::new(ErrorCode::RedirectLimit))
}

/// Follow up to `max_hops` direct HTTPS campus redirects (`buaa.edu.cn` /
/// `*.buaa.edu.cn`), rejecting non-HTTPS targets and embedded userinfo.
pub(crate) async fn follow_direct_campus_redirects<T: HttpTransport>(
    session: &Session<T>,
    mut response: HttpResponse,
    max_hops: usize,
) -> Result<HttpResponse, AppError> {
    for _ in 0..max_hops {
        if !(300..400).contains(&response.status) {
            return Ok(response);
        }
        let location = response.header("location").ok_or_else(AppError::changed)?;
        let next = url::Url::parse(&response.final_url)
            .and_then(|u| u.join(location))
            .map_err(|_| AppError::changed())?;
        if next.scheme() != "https"
            || has_userinfo(location, &next)
            || has_userinfo(next.as_str(), &next)
            || !next.host_str().is_some_and(|h| {
                h.eq_ignore_ascii_case("buaa.edu.cn")
                    || h.to_ascii_lowercase().ends_with(".buaa.edu.cn")
            })
        {
            return Err(AppError::changed());
        }
        response = session.send_direct(HttpRequest::get(next.as_str())).await?;
    }
    Err(AppError::new(ErrorCode::RedirectLimit))
}
