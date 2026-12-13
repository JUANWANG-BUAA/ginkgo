//! WebVPN gateway URL codec, ported from the Apple router so both clients
//! speak the same `d.buaa.edu.cn` URL shape.
use aes::Aes128;
use cfb_mode::{Decryptor, Encryptor};
use cipher::{AsyncStreamCipher, KeyIvInit};
use url::Url;

pub const GATEWAY_HOST: &str = "d.buaa.edu.cn";
const KEY: &[u8; 16] = b"wrdvpnisthebest!";

type Aes128CfbEnc = Encryptor<Aes128>;
type Aes128CfbDec = Decryptor<Aes128>;

pub fn should_route(url: &str) -> bool {
    let Ok(url) = Url::parse(url) else {
        return false;
    };
    if !matches!(url.scheme(), "http" | "https") {
        return false;
    }
    let Some(host) = url.host_str() else {
        return false;
    };
    let host = host.to_ascii_lowercase();
    (host == "buaa.edu.cn" || host.ends_with(".buaa.edu.cn")) && host != GATEWAY_HOST
}

pub fn wrap(upstream: &str) -> Result<String, WebVpnError> {
    let url = Url::parse(upstream).map_err(|_| WebVpnError::InvalidUrl)?;
    if !matches!(url.scheme(), "http" | "https" | "ws" | "wss") {
        return Err(WebVpnError::InvalidUrl);
    }
    let host = url.host_str().ok_or(WebVpnError::InvalidUrl)?;
    if host.eq_ignore_ascii_case(GATEWAY_HOST) {
        return Ok(upstream.to_string());
    }

    let protocol = match (url.scheme(), url.port()) {
        ("http", None | Some(80)) => "http".to_string(),
        ("https", None | Some(443)) => "https".to_string(),
        (scheme, Some(port)) => format!("{scheme}-{port}"),
        (scheme, None) => scheme.to_string(),
    };
    let encoded_host = encrypt_host(host);
    // URL normalizes a missing path to '/', while Ktor preserves the empty
    // path used by UBAA's library Origin and Referer. Retain that distinction.
    let explicit_path = upstream
        .split_once("://")
        .map(|(_, tail)| {
            tail.split(['?', '#'])
                .next()
                .unwrap_or_default()
                .contains('/')
        })
        .unwrap_or(false);
    let path = if url.path() == "/" && !explicit_path {
        ""
    } else {
        url.path()
    };
    let mut wrapped = format!("https://{GATEWAY_HOST}/{protocol}/{encoded_host}{path}");
    if let Some(query) = url.query() {
        wrapped.push('?');
        wrapped.push_str(query);
    }
    if let Some(fragment) = url.fragment() {
        wrapped.push('#');
        wrapped.push_str(fragment);
    }
    Ok(wrapped)
}

/// Unwrap a gateway URL. Gateway-owned paths that cannot be decoded are kept
/// intact, mirroring the Apple implementation.
pub fn unwrap(gateway: &str) -> String {
    let Ok(url) = Url::parse(gateway) else {
        return gateway.to_string();
    };
    if !url
        .host_str()
        .is_some_and(|host| host.eq_ignore_ascii_case(GATEWAY_HOST))
    {
        return gateway.to_string();
    }
    let Some(segments) = url
        .path_segments()
        .map(|segments| segments.collect::<Vec<_>>())
    else {
        return gateway.to_string();
    };
    if segments.len() < 2 {
        return gateway.to_string();
    }
    let Some((scheme, port)) = parse_protocol(segments[0]) else {
        return gateway.to_string();
    };
    let Some(host) = decrypt_host(segments[1]) else {
        return gateway.to_string();
    };

    let prefix = format!("/{}/{}", segments[0], segments[1]);
    let remainder = url.path().strip_prefix(&prefix).unwrap_or("");
    let mut upstream = format!("{scheme}://{host}");
    if let Some(port) = port {
        upstream.push(':');
        upstream.push_str(&port.to_string());
    }
    upstream.push_str(remainder);
    if let Some(query) = url.query() {
        upstream.push('?');
        upstream.push_str(query);
    }
    if let Some(fragment) = url.fragment() {
        upstream.push('#');
        upstream.push_str(fragment);
    }
    upstream
}

/// Resolve a `Location` value that may be absolute, gateway-relative, or
/// relative to the current upstream URL.
pub fn resolve_redirect(location: &str, base: &str) -> Option<String> {
    let location = location.trim();
    if location.is_empty() {
        return None;
    }
    if Url::parse(location).is_ok() {
        return Some(unwrap(location));
    }
    if [
        "/https/", "/http/", "/https-", "/http-", "/wss/", "/ws/", "/wss-", "/ws-",
    ]
    .iter()
    .any(|prefix| location.starts_with(prefix))
    {
        let gateway_candidate = format!("https://{GATEWAY_HOST}{location}");
        let unwrapped = unwrap(&gateway_candidate);
        let base_is_gateway = Url::parse(base).ok().is_some_and(|url| {
            url.host_str()
                .is_some_and(|host| host.eq_ignore_ascii_case(GATEWAY_HOST))
        });
        // Only treat `/http(s)/...` as gateway-relative if it actually decodes
        // an encrypted upstream host or the response came directly from the gateway;
        // otherwise resolve it normally against `base` so direct hosts are never hijacked.
        if unwrapped != gateway_candidate || base_is_gateway {
            return Some(unwrapped);
        }
    }
    Url::parse(base)
        .ok()?
        .join(location)
        .ok()
        .map(|url| unwrap(url.as_str()))
}

fn parse_protocol(segment: &str) -> Option<(&str, Option<u16>)> {
    match segment.split_once('-') {
        Some((scheme, port)) if ["http", "https", "ws", "wss"].contains(&scheme) => {
            Some((scheme, Some(port.parse().ok()?)))
        }
        None if ["http", "https", "ws", "wss"].contains(&segment) => Some((segment, None)),
        _ => None,
    }
}

fn encrypt_host(host: &str) -> String {
    let mut buffer = host.as_bytes().to_vec();
    let remainder = buffer.len() % 16;
    if remainder != 0 {
        buffer.resize(buffer.len() + 16 - remainder, 0);
    }
    let cipher = Aes128CfbEnc::new(KEY.into(), KEY.into());
    cipher.encrypt(&mut buffer);
    buffer.truncate(host.len());
    format!("{}{}", hex(KEY), hex(&buffer))
}

fn decrypt_host(encoded: &str) -> Option<String> {
    let bytes = encoded.as_bytes();
    if bytes.len() < 32 || !bytes.len().is_multiple_of(2) {
        return None;
    }
    let iv = unhex_bytes(&bytes[..32])?;
    if iv.len() != 16 {
        return None;
    }
    let ciphertext = unhex_bytes(&bytes[32..])?;
    let host_length = ciphertext.len();
    if host_length == 0 || host_length > 253 {
        return None;
    }
    let mut buffer = ciphertext;
    let remainder = buffer.len() % 16;
    if remainder != 0 {
        buffer.resize(buffer.len() + 16 - remainder, 0);
    }
    let cipher = Aes128CfbDec::new(KEY.into(), iv.as_slice().into());
    cipher.decrypt(&mut buffer);
    buffer.truncate(host_length);
    let host = String::from_utf8(buffer).ok()?;
    if is_valid_decrypted_host(&host) {
        Some(host)
    } else {
        None
    }
}

fn is_valid_decrypted_host(host: &str) -> bool {
    if host.is_empty() || host.len() > 253 {
        return false;
    }
    if host.starts_with('[') && host.ends_with(']') {
        let inner = &host[1..host.len() - 1];
        return !inner.is_empty()
            && inner
                .bytes()
                .all(|byte| byte.is_ascii_hexdigit() || byte == b':' || byte == b'.');
    }
    !host.starts_with('.')
        && !host.ends_with('.')
        && !host.contains("..")
        && host
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'.' || byte == b'-')
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|byte| format!("{byte:02x}")).collect()
}

fn unhex_bytes(bytes: &[u8]) -> Option<Vec<u8>> {
    let (chunks, remainder) = bytes.as_chunks::<2>();
    if !remainder.is_empty() {
        return None;
    }
    chunks
        .iter()
        .map(|&[hi, lo]| Some((hex_nibble(hi)? << 4) | hex_nibble(lo)?))
        .collect()
}

fn hex_nibble(byte: u8) -> Option<u8> {
    match byte {
        b'0'..=b'9' => Some(byte - b'0'),
        b'a'..=b'f' => Some(byte - b'a' + 10),
        b'A'..=b'F' => Some(byte - b'A' + 10),
        _ => None,
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WebVpnError {
    InvalidUrl,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn matches_ubaa_host_codec_vector() {
        let upstream = "http://i.buaa.edu.cn/web/#/login?type=0&token=fixture-token";
        let wrapped = wrap(upstream).expect("wraps");
        assert_eq!(
            wrapped,
            "https://d.buaa.edu.cn/http/77726476706e69737468656265737421f9b94389263126557a1dc7af96/web/#/login?type=0&token=fixture-token"
        );
        assert_eq!(unwrap(&wrapped), upstream);
    }

    #[test]
    fn preserves_empty_origin_path_separately_from_explicit_root_slash() {
        let origin = "https://booking.lib.buaa.edu.cn";
        let encoded = "https://d.buaa.edu.cn/https/77726476706e69737468656265737421f2f84e972e3e6f1e72018be29a4022341d934536c87fa5";
        assert_eq!(wrap(origin).unwrap(), encoded);
        assert_eq!(wrap(&format!("{origin}/")).unwrap(), format!("{encoded}/"));
        assert_eq!(
            wrap(&format!("{origin}?a=1")).unwrap(),
            format!("{encoded}?a=1")
        );
        assert_eq!(unwrap(encoded), origin);
    }

    #[test]
    fn encodes_custom_port_and_resolves_gateway_redirects() {
        let upstream = "https://iclass.buaa.edu.cn:8346/?type=jumpMyCenter";
        let wrapped = wrap(upstream).expect("wraps");
        assert!(wrapped.starts_with("https://d.buaa.edu.cn/https-8346/"));
        assert_eq!(unwrap(&wrapped), upstream);

        let login = "https://iclass.buaa.edu.cn:8346/?loginName=abc%2Bdef%2Fghi%3D#/MyCenter";
        let wrapped_login = wrap(login).expect("wraps");
        assert_eq!(
            resolve_redirect(&wrapped_login, upstream).as_deref(),
            Some(login)
        );
    }

    #[test]
    fn gateway_owned_paths_survive_undecodable_redirects() {
        let gateway = "https://d.buaa.edu.cn/login?next=%2Fportal";
        assert_eq!(unwrap(gateway), gateway);
        assert_eq!(
            resolve_redirect(gateway, "https://iclass.buaa.edu.cn:8346/").as_deref(),
            Some(gateway)
        );
    }

    #[test]
    fn only_campus_hosts_are_routed() {
        assert!(should_route("https://uc.buaa.edu.cn/api/uc/status"));
        assert!(should_route("https://buaa.edu.cn/"));
        assert!(!should_route("https://d.buaa.edu.cn/login"));
        assert!(!should_route("https://github.com/JUANWANG-BUAA/ginkgo"));
    }

    #[test]
    fn protocol_relative_gateway_redirect_is_unwrapped() {
        let upstream = "https://uc.buaa.edu.cn/api/uc/status?x=1";
        let wrapped = wrap(upstream).expect("wraps");
        let protocol_relative = wrapped.strip_prefix("https:").expect("https prefix");
        assert!(protocol_relative.starts_with("//d.buaa.edu.cn/https/"));
        assert_eq!(
            resolve_redirect(protocol_relative, "https://sso.buaa.edu.cn/login").as_deref(),
            Some(upstream)
        );
    }

    #[test]
    fn decrypt_host_rejects_injected_host_characters() {
        for bad_host in [
            "user:pass@evil.example",
            "evil.example/injected",
            "evil.example?q=1",
            "evil.example#frag",
            "evil.example:8443",
            "bad host",
            ".leading.dot",
            "trailing.dot.",
            "double..dot",
        ] {
            let encoded = encrypt_host(bad_host);
            assert!(
                decrypt_host(&encoded).is_none(),
                "must reject decrypted host {bad_host:?}"
            );
            let gateway = format!("https://{GATEWAY_HOST}/https/{encoded}/path");
            assert_eq!(unwrap(&gateway), gateway);
        }
    }

    #[test]
    fn direct_http_prefix_redirect_and_non_http_schemes_are_handled_safely() {
        // Direct non-WebVPN relative path starting with `/http/` must stay on `base`,
        // never be hijacked to `https://d.buaa.edu.cn/http/...`.
        assert_eq!(
            resolve_redirect("/http/status", "https://app.buaa.edu.cn/home").as_deref(),
            Some("https://app.buaa.edu.cn/http/status")
        );
        // Gateway-origin relative undecodable path still resolves on gateway.
        assert_eq!(
            resolve_redirect("/https/0000/bad", "https://d.buaa.edu.cn/login").as_deref(),
            Some("https://d.buaa.edu.cn/https/0000/bad")
        );
        // Non-http(s) schemes are neither routed nor wrapped.
        assert!(!should_route("javascript://sso.buaa.edu.cn/login"));
        assert!(!should_route("ftp://sso.buaa.edu.cn/file"));
        assert!(wrap("javascript://sso.buaa.edu.cn/login").is_err());
        assert!(wrap("ftp://sso.buaa.edu.cn/file").is_err());
        // Byte-safe hex decoder rejects non-ASCII input cleanly without panicking.
        assert!(decrypt_host("中文中文中文中文中文中文中文中文中文中文中文中文").is_none());
    }
}
