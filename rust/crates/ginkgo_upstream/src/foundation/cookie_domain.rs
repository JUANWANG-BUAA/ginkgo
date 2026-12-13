//! RFC 6265 domain, IP-literal, and public-suffix matching rules for `CookieJar`.
use std::net::IpAddr;

pub(crate) const MAX_DOMAIN_LEN: usize = 253;

pub(crate) fn is_ip_literal(host: &str) -> bool {
    if host.parse::<IpAddr>().is_ok() {
        return true;
    }
    host.starts_with('[')
        && host.ends_with(']')
        && host[1..host.len() - 1].parse::<IpAddr>().is_ok()
}

pub(crate) fn is_valid_domain(domain: &str) -> bool {
    !domain.is_empty()
        && domain.len() <= MAX_DOMAIN_LEN
        && domain == domain.to_ascii_lowercase()
        && !domain.starts_with('.')
        && !domain.ends_with('.')
        && !domain.contains("..")
        && domain
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'.' || byte == b'-')
}

pub(crate) fn is_public_suffix(domain: &str) -> bool {
    if !domain.contains('.')
        || domain.starts_with('.')
        || domain.ends_with('.')
        || domain.contains("..")
    {
        return true;
    }
    matches!(
        domain,
        "edu.cn"
            | "com.cn"
            | "org.cn"
            | "net.cn"
            | "gov.cn"
            | "ac.cn"
            | "mil.cn"
            | "co.uk"
            | "org.uk"
            | "ac.uk"
            | "gov.uk"
            | "com.hk"
            | "edu.hk"
            | "com.tw"
            | "edu.tw"
            | "co.jp"
            | "ac.jp"
    )
}

/// RFC 6265 §5.1.3 domain-matching: IP addresses match only exact hostnames,
/// never suffixes such as `127.0.0.1` matching `Domain=0.1`.
pub(crate) fn domain_matches_host(host: &str, domain: &str) -> bool {
    if host == domain {
        return true;
    }
    if is_ip_literal(host) || is_ip_literal(domain) {
        return false;
    }
    host.ends_with(&format!(".{domain}"))
}
