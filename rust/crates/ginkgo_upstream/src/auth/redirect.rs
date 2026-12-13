//! Authentication GET redirect policy. Never rewrite a password POST target.
use crate::{foundation::webvpn, AppError, ErrorCode};

pub(crate) fn is_allowed_redirect_host(target: &str, initial_host: Option<&str>) -> bool {
    let Ok(url) = url::Url::parse(target) else {
        return false;
    };
    let Some(host) = url.host_str().map(str::to_ascii_lowercase) else {
        return false;
    };
    if host == "buaa.edu.cn" || host.ends_with(".buaa.edu.cn") {
        return true;
    }
    initial_host.is_some_and(|initial| host.eq_ignore_ascii_case(initial))
}

/// UC has been observed returning this exact legacy CAS login endpoint over
/// HTTP. Its HTTPS endpoint exists. Change only the scheme before sending the
/// next GET, retaining the raw query, order, duplicate keys and escape bytes.
/// Every other insecure target fails before a request or cookie is sent.
pub(crate) fn resolve_get(location: &str, base: &str) -> Result<String, AppError> {
    resolve_get_for_host(location, base, None)
}

/// Resolve a business GET redirect allowing campus hosts plus the request's
/// own explicit `initial_host` (e.g. `pass.cc-pay.cn` for campus card).
pub(crate) fn resolve_get_for_host(
    location: &str,
    base: &str,
    initial_host: Option<&str>,
) -> Result<String, AppError> {
    let target = resolve_https_redirect(location, base)?;
    if !is_allowed_redirect_host(&target, initial_host) {
        return Err(AppError::with_detail(
            ErrorCode::ChangedResponse,
            "untrusted_redirect",
        ));
    }
    reject_reported_error(&target)?;
    Ok(target)
}

/// Navigation itself does not classify CAS error queries. UBAA checks them
/// only on the completed CAS submission chain, not during UC activation.
/// Auth navigation hops are restricted strictly to `buaa.edu.cn` / `*.buaa.edu.cn`.
pub(crate) fn resolve_navigation_get(location: &str, base: &str) -> Result<String, AppError> {
    let target = resolve_https_redirect(location, base)?;
    if !is_allowed_redirect_host(&target, None) {
        return Err(AppError::with_detail(
            ErrorCode::ChangedResponse,
            "untrusted_redirect",
        ));
    }
    Ok(target)
}

fn resolve_https_redirect(location: &str, base: &str) -> Result<String, AppError> {
    let target = webvpn::resolve_redirect(location, base).ok_or_else(AppError::changed)?;
    let parsed = url::Url::parse(&target).map_err(|_| AppError::changed())?;
    let has_raw_userinfo = target
        .split_once("://")
        .and_then(|(_, rest)| rest.split(['/', '?', '#']).next())
        .is_some_and(|authority| authority.contains('@'));
    if !parsed.username().is_empty() || parsed.password().is_some() || has_raw_userinfo {
        return Err(AppError::with_detail(
            ErrorCode::ChangedResponse,
            "insecure_redirect",
        ));
    }
    if parsed.scheme() == "https" {
        return Ok(target);
    }
    let legacy = target
        .split_once("://")
        .and_then(|(_, rest)| rest.split_once('/'))
        .is_some_and(|(authority, rest)| {
            authority.eq_ignore_ascii_case("sso.buaa.edu.cn")
                && rest.split(['?', '#']).next() == Some("login")
        });
    if parsed.scheme() == "http" && legacy && parsed.path() == "/login" {
        let (_, rest) = target.split_once(':').ok_or_else(AppError::changed)?;
        let secure = format!("https:{rest}");
        return Ok(secure);
    }
    Err(AppError::with_detail(
        ErrorCode::ChangedResponse,
        "insecure_redirect",
    ))
}

/// A reported authentication error is not a successful service redirect.
/// Inspect it before requesting a target, including during UC activation.
pub(crate) fn reject_reported_error(target: &str) -> Result<(), AppError> {
    let url = url::Url::parse(target).map_err(|_| AppError::changed())?;
    if let Some((_, message)) = url
        .query_pairs()
        .find(|(name, value)| name == "exception.message" && !value.is_empty())
    {
        return Err(AppError::with_detail(
            ErrorCode::PreLoginTip,
            message.into_owned(),
        ));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn known_cas_upgrade_preserves_raw_query_and_gateway_routes() {
        let target = "http://sso.buaa.edu.cn/login?service=https%3a%2f%2fuc.buaa.edu.cn%2Fcb%3Fx%3Da%252Bb%252Fc%2525&x=&x=2+3#part%2f";
        let secure = target.replacen("http:", "https:", 1);
        for location in [target.to_owned(), webvpn::wrap(target).expect("wrapped")] {
            assert_eq!(
                resolve_get(&location, "https://uc.buaa.edu.cn/").unwrap(),
                secure
            );
        }
        assert_eq!(
            resolve_get("../login?x=%2f", "https://sso.buaa.edu.cn/cas/").unwrap(),
            "https://sso.buaa.edu.cn/login?x=%2f"
        );
    }

    #[test]
    fn only_the_evidenced_exact_authority_and_path_can_upgrade() {
        for target in [
            "http://sso.buaa.edu.cn:80/login",
            "http://sso.buaa.edu.cn:443/login",
            "http://sso.buaa.edu.cn:8080/login",
            "http://sso.buaa.edu.cn/login/",
            "http://sso.buaa.edu.cn/cas/login",
            "http://sso.buaa.edu.cn/other/../login",
            "http://sso.buaa.edu.cn/log%69n",
            "http://sso.buaa.edu.cn./login",
            "http://user:password@sso.buaa.edu.cn/login",
            "http://@sso.buaa.edu.cn/login",
            "http://sso.buaa.edu.cn.evil.example/login",
            "http://uc.buaa.edu.cn/login",
            "javascript:alert(1)",
            "ftp://sso.buaa.edu.cn/login",
        ] {
            assert_eq!(
                resolve_get(target, "https://uc.buaa.edu.cn/")
                    .unwrap_err()
                    .detail
                    .as_deref(),
                Some("insecure_redirect"),
                "must not allow {target}"
            );
        }
    }
    #[test]
    fn reported_errors_are_checked_after_unwrapping_and_only_decoded_once() {
        let target = "https://uc.buaa.edu.cn/error?exception.message=&exception.message=fixture%2Brefusal%252Bdetail";
        for location in [target.to_owned(), webvpn::wrap(target).unwrap()] {
            let error = resolve_get(&location, "https://sso.buaa.edu.cn/login").unwrap_err();
            assert_eq!(error.code, ErrorCode::PreLoginTip);
            assert_eq!(error.detail.as_deref(), Some("fixture+refusal%2Bdetail"));
        }
        let empty = "https://uc.buaa.edu.cn/cb?exception.message=&ticket=ST-synthetic";
        assert_eq!(
            resolve_get(empty, "https://sso.buaa.edu.cn/login").unwrap(),
            empty
        );
    }

    #[test]
    fn https_redirects_with_userinfo_are_rejected() {
        for target in [
            "https://user:pass@sso.buaa.edu.cn/login",
            "https://user@sso.buaa.edu.cn/login",
            "https://@sso.buaa.edu.cn/login",
        ] {
            assert_eq!(
                resolve_get(target, "https://uc.buaa.edu.cn/")
                    .unwrap_err()
                    .detail
                    .as_deref(),
                Some("insecure_redirect"),
                "must reject userinfo in {target}"
            );
        }
    }
}
