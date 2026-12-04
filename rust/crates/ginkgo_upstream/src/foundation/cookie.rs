//! Deterministic in-process cookie jar.
//!
//! CAS login depends on `CASTGC` and UC cookies staying inside Rust; the UI
//! never sees or forwards them. This jar implements the RFC 6265 subset the
//! campus hosts need: domain/path/secure matching, `Max-Age` and `Expires`.
use serde::{Deserialize, Serialize};
use std::{
    fmt,
    time::{SystemTime, UNIX_EPOCH},
};
use url::Url;

const MAX_COOKIES: usize = 512;
const MAX_NAME_LEN: usize = 256;
const MAX_VALUE_LEN: usize = 4096;
const MAX_DOMAIN_LEN: usize = 253;
const MAX_PATH_LEN: usize = 1024;

#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Cookie {
    pub name: String,
    pub value: String,
    pub domain: String,
    pub host_only: bool,
    pub path: String,
    pub secure: bool,
    pub http_only: bool,
    pub expires_at_ms: Option<i64>,
    created_at_ms: i64,
    sequence: u64,
}

impl fmt::Debug for Cookie {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("Cookie")
            .field("name", &self.name)
            .field("value", &"<redacted>")
            .field("domain", &self.domain)
            .field("host_only", &self.host_only)
            .field("path", &self.path)
            .field("secure", &self.secure)
            .field("http_only", &self.http_only)
            .field("expires_at_ms", &self.expires_at_ms)
            .field("created_at_ms", &self.created_at_ms)
            .field("sequence", &self.sequence)
            .finish()
    }
}

impl Cookie {
    pub fn is_expired(&self, now_ms: i64) -> bool {
        self.expires_at_ms.is_some_and(|expires| expires <= now_ms)
    }

    fn matches(&self, url: &Url, now_ms: i64) -> bool {
        if self.is_expired(now_ms) {
            return false;
        }
        if self.secure && url.scheme() != "https" {
            return false;
        }
        let Some(host) = url.host_str() else {
            return false;
        };
        let host = host.to_ascii_lowercase();
        let domain_matches = if self.host_only {
            host == self.domain
        } else {
            host == self.domain || host.ends_with(&format!(".{}", self.domain))
        };
        domain_matches && path_matches(url.path(), &self.path)
    }
}

#[derive(Default, Clone, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct CookieJar {
    cookies: Vec<Cookie>,
    sequence: u64,
}

impl fmt::Debug for CookieJar {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("CookieJar")
            .field("cookies", &self.cookies)
            .field("sequence", &self.sequence)
            .finish()
    }
}

impl CookieJar {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn now_ms() -> i64 {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|duration| duration.as_millis() as i64)
            .unwrap_or(0)
    }

    /// Store one `Set-Cookie` header received for `request_url`.
    pub fn store(&mut self, request_url: &str, header: &str, now_ms: i64) {
        let Ok(url) = Url::parse(request_url) else {
            return;
        };
        let Some(host) = url.host_str().map(str::to_ascii_lowercase) else {
            return;
        };

        let mut parts = header.split(';');
        let Some((name, value)) = parts.next().and_then(|pair| pair.split_once('=')) else {
            return;
        };
        let name = name.trim();
        let value = value.trim();
        if !is_valid_name(name) || !is_valid_value(value) {
            return;
        }

        let mut domain_attribute: Option<String> = None;
        let mut path_attribute: Option<String> = None;
        let mut max_age: Option<i64> = None;
        let mut expires: Option<i64> = None;
        let mut secure = false;
        let mut http_only = false;

        for attribute in parts {
            let attribute = attribute.trim();
            let (key, value) = match attribute.split_once('=') {
                Some((key, value)) => (key.trim(), value.trim()),
                None => (attribute, ""),
            };
            match key.to_ascii_lowercase().as_str() {
                "domain" => {
                    let candidate = value.trim_start_matches('.').to_ascii_lowercase();
                    if !candidate.is_empty()
                        && !is_public_suffix(&candidate)
                        && is_valid_domain(&candidate)
                        && (host == candidate || host.ends_with(&format!(".{candidate}")))
                    {
                        domain_attribute = Some(candidate);
                    } else if !candidate.is_empty() {
                        // An invalid or public-suffix Domain rejects the cookie.
                        // Treating it as host-only sends a foreign cookie back to origin.
                        return;
                    }
                }
                "path" => {
                    if is_valid_path(value) {
                        path_attribute = Some(value.to_string());
                    }
                }
                "max-age" => {
                    if let Ok(seconds) = value.parse::<i64>() {
                        max_age = Some(seconds);
                    }
                }
                "expires" => {
                    if let Some(ms) = parse_cookie_expires_ms(value) {
                        expires = Some(ms);
                    }
                }
                "secure" => secure = true,
                "httponly" => http_only = true,
                _ => {}
            }
        }

        let domain = domain_attribute.clone().unwrap_or_else(|| host.clone());
        if !is_valid_domain(&domain) {
            return;
        }
        let path = path_attribute.unwrap_or_else(|| {
            let default = default_path(url.path());
            if is_valid_path(&default) {
                default
            } else {
                "/".to_string()
            }
        });
        if !is_valid_path(&path) {
            return;
        }
        let expires_at_ms = match max_age {
            Some(seconds) if seconds <= 0 => Some(now_ms - 1),
            Some(seconds) => Some(now_ms.saturating_add(seconds.saturating_mul(1000))),
            None => expires,
        };

        let cookie = Cookie {
            name: name.to_string(),
            value: value.to_string(),
            domain,
            host_only: domain_attribute.is_none(),
            path,
            secure,
            http_only,
            expires_at_ms,
            created_at_ms: now_ms,
            sequence: self.sequence,
        };
        self.sequence = self.sequence.wrapping_add(1);

        if cookie.is_expired(now_ms) {
            self.cookies.retain(|existing| {
                !(existing.name == cookie.name
                    && existing.domain == cookie.domain
                    && existing.path == cookie.path)
            });
            return;
        }
        if let Some(existing) = self.cookies.iter_mut().find(|existing| {
            existing.name == cookie.name
                && existing.domain == cookie.domain
                && existing.path == cookie.path
        }) {
            *existing = cookie;
        } else {
            if self.cookies.len() >= MAX_COOKIES {
                self.cookies.retain(|existing| !existing.is_expired(now_ms));
            }
            while self.cookies.len() >= MAX_COOKIES {
                if let Some((index, _)) = self
                    .cookies
                    .iter()
                    .enumerate()
                    .min_by_key(|(_, existing)| (existing.name == "CASTGC", existing.sequence))
                {
                    self.cookies.remove(index);
                } else {
                    break;
                }
            }
            self.cookies.push(cookie);
        }
    }

    pub fn header_for(&mut self, url: &str, now_ms: i64) -> Option<String> {
        let parsed = Url::parse(url).ok()?;
        self.cookies.retain(|cookie| !cookie.is_expired(now_ms));
        let mut matched: Vec<&Cookie> = self
            .cookies
            .iter()
            .filter(|cookie| cookie.matches(&parsed, now_ms))
            .collect();
        // UBAA preserves storage insertion order, including after rotation.
        // Sorting by path can reverse duplicate names in an auth request.
        matched.sort_by_key(|cookie| cookie.sequence);
        if matched.is_empty() {
            return None;
        }
        Some(
            matched
                .into_iter()
                .map(|cookie| format!("{}={}", cookie.name, cookie.value))
                .collect::<Vec<_>>()
                .join("; "),
        )
    }

    pub fn contains(&self, name: &str) -> bool {
        self.cookies.iter().any(|cookie| cookie.name == name)
    }

    /// Changes on every accepted Set-Cookie, including rotation and deletion.
    pub(crate) fn revision(&self) -> u64 {
        self.sequence
    }

    pub fn len(&self) -> usize {
        self.cookies.len()
    }

    pub fn is_empty(&self) -> bool {
        self.cookies.is_empty()
    }

    pub fn clear(&mut self) {
        self.cookies.clear();
    }

    /// Reject malformed or unexpectedly large jars before restoring them from
    /// an encrypted platform store.
    pub(crate) fn is_sane(&self) -> bool {
        self.cookies.len() <= MAX_COOKIES
            && self.cookies.iter().all(|cookie| {
                is_valid_name(&cookie.name)
                    && is_valid_value(&cookie.value)
                    && is_valid_domain(&cookie.domain)
                    && is_valid_path(&cookie.path)
                    && cookie.sequence < self.sequence
            })
    }
}

fn is_valid_name(name: &str) -> bool {
    !name.is_empty()
        && name.len() <= MAX_NAME_LEN
        && name
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || b"!#$%&'*+-.^_`|~".contains(&byte))
}

fn is_valid_value(value: &str) -> bool {
    value.len() <= MAX_VALUE_LEN && !value.bytes().any(|byte| byte <= 0x20 || byte >= 0x7f)
}

fn is_valid_domain(domain: &str) -> bool {
    !domain.is_empty()
        && domain.len() <= MAX_DOMAIN_LEN
        && domain == domain.to_ascii_lowercase()
        && domain
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'.' || byte == b'-')
}

fn is_valid_path(path: &str) -> bool {
    path.starts_with('/')
        && path.len() <= MAX_PATH_LEN
        && !path.bytes().any(|byte| byte <= 0x20 || byte >= 0x7f)
}

fn is_public_suffix(domain: &str) -> bool {
    if !domain.contains('.') || domain.ends_with('.') || domain.contains("..") {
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

fn default_path(request_path: &str) -> String {
    match request_path.rfind('/') {
        Some(0) | None => "/".to_string(),
        Some(index) => request_path[..index].to_string(),
    }
}

fn parse_cookie_expires_ms(raw: &str) -> Option<i64> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return None;
    }
    if let Ok(time) = httpdate::parse_http_date(trimmed) {
        return Some(match time.duration_since(UNIX_EPOCH) {
            Ok(duration) => i64::try_from(duration.as_millis()).unwrap_or(i64::MAX),
            Err(_) => -1,
        });
    }
    // Netscape/RFC 6265 cookies frequently hyphenate DD-Mon-YYYY; normalize to
    // IMF-fixdate spacing and retry httpdate for >= 1970 dates.
    let normalized = trimmed.replace('-', " ");
    if let Ok(time) = httpdate::parse_http_date(&normalized) {
        return Some(match time.duration_since(UNIX_EPOCH) {
            Ok(duration) => i64::try_from(duration.as_millis()).unwrap_or(i64::MAX),
            Err(_) => -1,
        });
    }
    // `httpdate::parse_http_date` rejects years before 1970; map valid
    // pre-1970 HTTP/cookie dates to `-1` (expired) instead of session cookies.
    if is_valid_pre_1970_date(&normalized) {
        return Some(-1);
    }
    None
}

fn is_valid_pre_1970_date(normalized: &str) -> bool {
    let mut has_month = false;
    let mut has_day = false;
    let mut has_time = false;
    let mut pre_1970_year = false;
    for raw_token in normalized.split_whitespace() {
        let token = raw_token.trim_matches(',');
        if token.len() == 3
            && matches!(
                token.to_ascii_lowercase().as_str(),
                "jan"
                    | "feb"
                    | "mar"
                    | "apr"
                    | "may"
                    | "jun"
                    | "jul"
                    | "aug"
                    | "sep"
                    | "oct"
                    | "nov"
                    | "dec"
            )
        {
            has_month = true;
            continue;
        }
        if let Some((hh, rest)) = token.split_once(':') {
            if let Some((mm, ss)) = rest.split_once(':') {
                if matches!(hh.parse::<u8>(), Ok(0..=23))
                    && matches!(mm.parse::<u8>(), Ok(0..=59))
                    && matches!(ss.parse::<u8>(), Ok(0..=60))
                {
                    has_time = true;
                    continue;
                }
            }
        }
        if token.len() == 4 && token.bytes().all(|b| b.is_ascii_digit()) {
            if let Ok(year) = token.parse::<u16>() {
                if (1601..1970).contains(&year) {
                    pre_1970_year = true;
                    continue;
                }
            }
        }
        if (1..=2).contains(&token.len()) && token.bytes().all(|b| b.is_ascii_digit()) {
            if let Ok(day) = token.parse::<u8>() {
                if (1..=31).contains(&day) {
                    has_day = true;
                }
            }
        }
    }
    has_month && has_day && has_time && pre_1970_year
}

fn path_matches(request_path: &str, cookie_path: &str) -> bool {
    if request_path == cookie_path {
        return true;
    }
    if !request_path.starts_with(cookie_path) {
        return false;
    }
    cookie_path.ends_with('/')
        || request_path
            .as_bytes()
            .get(cookie_path.len())
            .is_some_and(|byte| *byte == b'/')
}

#[cfg(test)]
mod tests {
    use super::*;

    const NOON: i64 = 1_790_000_000_000;

    #[test]
    fn host_only_cookie_is_scoped_to_exact_host_and_path() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-fixture; Path=/; Secure; HttpOnly",
            NOON,
        );
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/cas/login", NOON)
                .as_deref(),
            Some("CASTGC=TGT-fixture")
        );
        assert!(jar
            .header_for("https://app.buaa.edu.cn/buaafreeclass", NOON)
            .is_none());
        assert!(jar
            .header_for("http://sso.buaa.edu.cn/login", NOON)
            .is_none());
    }

    #[test]
    fn domain_cookie_reaches_subdomains_and_respects_path_depth() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://app.buaa.edu.cn/a_buaa/api/cas/index",
            "SESSION=abc; Domain=.buaa.edu.cn; Path=/buaafreeclass",
            NOON,
        );
        assert_eq!(
            jar.header_for("https://app.buaa.edu.cn/buaafreeclass/wap", NOON)
                .as_deref(),
            Some("SESSION=abc")
        );
        assert!(jar
            .header_for("https://uc.buaa.edu.cn/api/uc/status", NOON)
            .is_none());
        jar.store(
            "https://app.buaa.edu.cn/",
            "GLOBAL=root; Domain=buaa.edu.cn; Path=/",
            NOON,
        );
        assert_eq!(
            jar.header_for("https://uc.buaa.edu.cn/api/uc/status", NOON)
                .as_deref(),
            Some("GLOBAL=root")
        );
        assert_eq!(
            jar.header_for("https://app.buaa.edu.cn/buaafreeclass/x", NOON)
                .as_deref(),
            Some("SESSION=abc; GLOBAL=root")
        );
    }

    #[test]
    fn max_age_and_expiry_remove_cookies() {
        let mut jar = CookieJar::new();
        jar.store("https://sso.buaa.edu.cn/login", "SHORT=1; Max-Age=60", NOON);
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "LONG=2; Max-Age=3600",
            NOON,
        );
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/", NOON + 90_000)
                .as_deref(),
            Some("LONG=2")
        );
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "LONG=gone; Max-Age=0",
            NOON + 100_000,
        );
        assert!(jar.is_empty());
    }

    #[test]
    fn ubaa_cookie_order_follows_insertion_and_rotation_not_path_length() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "SESSION=root; Path=/",
            NOON,
        );
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "SESSION=login; Path=/login",
            NOON + 1,
        );
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/login", NOON + 2)
                .as_deref(),
            Some("SESSION=root; SESSION=login")
        );
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "SESSION=rotated; Path=/",
            NOON + 3,
        );
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/login", NOON + 4)
                .as_deref(),
            Some("SESSION=login; SESSION=rotated")
        );
    }

    #[test]
    fn malformed_headers_are_ignored_without_panicking() {
        let mut jar = CookieJar::new();
        for header in [
            "",
            "no-equals",
            "=empty-name",
            "name=; Domain=evil.example",
            "name=value; Path=not-rooted",
        ] {
            jar.store("https://sso.buaa.edu.cn/login", header, NOON);
        }
        // The dotted-domain cookie is rejected because it does not match the
        // request host; the unrooted path cookie falls back to `/`.
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/login", NOON)
                .as_deref(),
            Some("name=value")
        );
    }

    #[test]
    fn empty_cookie_value_roundtrips_and_passes_is_sane() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "EMPTY=; Path=/; Secure",
            NOON,
        );
        assert!(jar.is_sane());
        assert_eq!(
            jar.header_for("https://sso.buaa.edu.cn/login", NOON)
                .as_deref(),
            Some("EMPTY=")
        );
        let serialized = serde_json::to_vec(&jar).unwrap();
        let restored: CookieJar = serde_json::from_slice(&serialized).unwrap();
        assert!(restored.is_sane());
    }

    #[test]
    fn pre_1970_expires_deletes_existing_cookie() {
        for expired in [
            "Wed, 31 Dec 1969 23:59:59 GMT",
            "Wed, 31-Dec-1969 23:59:59 GMT",
            "Thu, 01-Jan-1970 00:00:00 GMT",
        ] {
            let mut jar = CookieJar::new();
            jar.store(
                "https://sso.buaa.edu.cn/login",
                "SESSION=live; Path=/; Secure",
                NOON,
            );
            assert!(jar.contains("SESSION"));
            jar.store(
                "https://sso.buaa.edu.cn/login",
                &format!("SESSION=gone; Path=/; Expires={expired}; Secure"),
                NOON,
            );
            assert!(
                !jar.contains("SESSION"),
                "must delete for Expires={expired}"
            );
            assert!(jar.is_empty());
            assert!(jar.is_sane());
        }
        // Unparseable Expires remains a session cookie instead of deleting.
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "KEEP=live; Path=/; Expires=not-a-date; Secure",
            NOON,
        );
        assert!(jar.contains("KEEP"));
    }

    #[test]
    fn jar_enforces_512_cap_eviction_and_stays_sane() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-keep; Path=/; Secure",
            NOON,
        );
        for index in 0..600 {
            jar.store(
                "https://sso.buaa.edu.cn/login",
                &format!("C{index}=val{index}; Path=/; Secure"),
                NOON + index as i64,
            );
        }
        assert_eq!(jar.len(), MAX_COOKIES);
        assert!(jar.is_sane());
        assert!(jar.contains("CASTGC"));
        assert!(jar.contains("C599"));
        assert!(!jar.contains("C0"));
    }

    #[test]
    fn public_suffix_domains_are_rejected() {
        let mut jar = CookieJar::new();
        for domain in [
            "cn", ".cn", "edu.cn", ".edu.cn", "com.cn", "org.cn", "gov.cn", "ac.cn",
        ] {
            jar.store(
                "https://sso.buaa.edu.cn/login",
                &format!("BAD=1; Domain={domain}; Path=/; Secure"),
                NOON,
            );
        }
        assert!(jar.is_empty());
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "OK=1; Domain=.buaa.edu.cn; Path=/; Secure",
            NOON,
        );
        assert_eq!(jar.len(), 1);
        assert!(jar.is_sane());
    }

    #[test]
    fn store_rejects_insane_cookies_so_jar_stays_sane() {
        let mut jar = CookieJar::new();
        let long_name = format!("{}=ok", "a".repeat(MAX_NAME_LEN + 1));
        let long_value = format!("ok={}", "v".repeat(MAX_VALUE_LEN + 1));
        let long_path = format!("ok=1; Path=/{}", "p".repeat(MAX_PATH_LEN + 1));
        for header in [
            "bad(name)=1",
            "ok=has space",
            "ok=non\u{00ff}ascii",
            &long_name,
            &long_value,
        ] {
            jar.store("https://sso.buaa.edu.cn/login", header, NOON);
        }
        assert!(jar.is_empty());
        // Overlong path attribute is ignored and falls back to default path.
        jar.store("https://sso.buaa.edu.cn/login", &long_path, NOON);
        assert_eq!(jar.len(), 1);
        assert!(jar.is_sane());
    }

    #[test]
    fn debug_output_redacts_cookie_values() {
        let mut jar = CookieJar::new();
        jar.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-super-secret-value; Path=/; Secure",
            NOON,
        );
        let formatted = format!("{jar:?}");
        assert!(formatted.contains("CASTGC"));
        assert!(formatted.contains("<redacted>"));
        assert!(!formatted.contains("TGT-super-secret-value"));
    }
}
