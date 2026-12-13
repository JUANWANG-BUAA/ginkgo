//! Whitelist parser for library desk seat QR codes and catalog ISBN-13 barcodes.
use crate::{foundation::webvpn, AppError, ErrorCode};
use ginkgo_domain::features::library::parse_isbn13;

const LIBRARY_HOST: &str = "booking.lib.buaa.edu.cn";

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ParsedQrInput {
    ShortSeatCode(String),
    DirectSeat { area_id: String, seat_id: String },
    BookIsbn(String),
    Unsupported,
}

pub fn is_valid_short_code(code: &str) -> bool {
    !code.is_empty()
        && code.len() <= 32
        && code
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
}

fn is_valid_numeric_id(value: &str) -> bool {
    !value.is_empty() && value.len() <= 12 && value.bytes().all(|b| b.is_ascii_digit())
}

fn is_trusted_library_url(url: &url::Url) -> bool {
    url.scheme() == "https"
        && url
            .host_str()
            .is_some_and(|host| host.eq_ignore_ascii_case(LIBRARY_HOST))
        && url.username().is_empty()
        && url.password().is_none()
        && url.port().is_none()
}

fn extract_seat_params_from_url(url: &url::Url) -> Option<(String, String)> {
    if !matches!(url.path(), "/h5" | "/h5/") {
        return None;
    }
    let mut area_id: Option<String> = None;
    let mut seat_id: Option<String> = None;
    if let Some(fragment) = url.fragment() {
        if let Some((route, query)) = fragment.split_once('?') {
            if route == "/booking" || route == "booking" {
                for (key, value) in url::form_urlencoded::parse(query.as_bytes()) {
                    if key == "area_id" {
                        area_id = Some(value.into_owned());
                    } else if key == "seat_id" {
                        seat_id = Some(value.into_owned());
                    }
                }
            }
        }
    }
    if area_id.is_none() || seat_id.is_none() {
        for (key, value) in url.query_pairs() {
            if key == "area_id" && area_id.is_none() {
                area_id = Some(value.into_owned());
            } else if key == "seat_id" && seat_id.is_none() {
                seat_id = Some(value.into_owned());
            }
        }
    }
    let area_id = area_id.filter(|v| is_valid_numeric_id(v))?;
    let seat_id = seat_id.filter(|v| is_valid_numeric_id(v))?;
    Some((area_id, seat_id))
}

pub fn parse_qr_input(raw: &str) -> ParsedQrInput {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.len() > 2048 {
        return ParsedQrInput::Unsupported;
    }
    if let Some(isbn) = parse_isbn13(trimmed) {
        return ParsedQrInput::BookIsbn(isbn);
    }
    let Ok(url) = url::Url::parse(trimmed) else {
        return ParsedQrInput::Unsupported;
    };
    if !is_trusted_library_url(&url) {
        return ParsedQrInput::Unsupported;
    }
    if url.query().is_none() && url.fragment().is_none() {
        if let Some(code) = url.path().strip_prefix("/reserve/s/") {
            if is_valid_short_code(code) {
                return ParsedQrInput::ShortSeatCode(code.to_owned());
            }
        }
    }
    if let Some((area_id, seat_id)) = extract_seat_params_from_url(&url) {
        return ParsedQrInput::DirectSeat { area_id, seat_id };
    }
    ParsedQrInput::Unsupported
}

/// Validates and extracts `(area_id, seat_id)` from the `Location` header
/// returned by `/reserve/s/<code>`, unwrapping WebVPN redirects if present.
pub fn parse_short_redirect_location(
    location: &str,
    base: &str,
) -> Result<(String, String), AppError> {
    let resolved = webvpn::resolve_redirect(location, base).ok_or_else(AppError::changed)?;
    let url = url::Url::parse(&resolved).map_err(|_| AppError::changed())?;
    if url
        .host_str()
        .is_some_and(|host| host.eq_ignore_ascii_case("sso.buaa.edu.cn"))
    {
        return Err(AppError::with_detail(
            ErrorCode::SessionExpired,
            "library_login",
        ));
    }
    if !is_trusted_library_url(&url) {
        return Err(AppError::with_detail(
            ErrorCode::ChangedResponse,
            "library_qr_redirect_host",
        ));
    }
    extract_seat_params_from_url(&url)
        .ok_or_else(|| AppError::with_detail(ErrorCode::ChangedResponse, "library_qr_redirect_url"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_real_short_link_and_direct_fragment_url() {
        assert_eq!(
            parse_qr_input("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP"),
            ParsedQrInput::ShortSeatCode("8irDuP".into())
        );
        assert_eq!(
            parse_qr_input(
                "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081&t=52111687924&m=1440"
            ),
            ParsedQrInput::DirectSeat {
                area_id: "23".into(),
                seat_id: "5081".into(),
            }
        );
    }

    #[test]
    fn parses_valid_and_rejects_invalid_isbn13() {
        assert_eq!(
            parse_qr_input("978-7-111-42190-0"),
            ParsedQrInput::BookIsbn("9787111421900".into())
        );
        assert_eq!(
            parse_qr_input("9791032305690"),
            ParsedQrInput::BookIsbn("9791032305690".into())
        );
        // Invalid check digit
        assert_eq!(parse_qr_input("9787111421901"), ParsedQrInput::Unsupported);
        // Non-ISBN EAN-13 (400...)
        assert_eq!(parse_qr_input("4006381333931"), ParsedQrInput::Unsupported);
    }

    #[test]
    fn rejects_traversal_foreign_hosts_and_unsafe_urls() {
        for bad in [
            "http://booking.lib.buaa.edu.cn/reserve/s/8irDuP",
            "https://booking.lib.buaa.edu.cn:8443/reserve/s/8irDuP",
            "https://user@booking.lib.buaa.edu.cn/reserve/s/8irDuP",
            "https://booking.lib.buaa.edu.cn.evil.example/reserve/s/8irDuP",
            "https://booking.lib.buaa.edu.cn/reserve/s/../../etc/passwd",
            "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP/extra",
            "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP?x=1",
            "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=abc&seat_id=5081",
            "https://example.com/",
            "",
        ] {
            assert_eq!(parse_qr_input(bad), ParsedQrInput::Unsupported, "{bad}");
        }
    }

    #[test]
    fn resolves_direct_relative_and_webvpn_redirect_locations() {
        assert_eq!(
            parse_short_redirect_location(
                "https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081&t=52111687924&m=1440",
                "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP"
            )
            .expect("direct redirect"),
            ("23".into(), "5081".into())
        );
        assert_eq!(
            parse_short_redirect_location(
                "/h5/#/booking?area_id=23&seat_id=5081",
                "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP"
            )
            .expect("relative redirect"),
            ("23".into(), "5081".into())
        );
        let vpn_loc =
            webvpn::wrap("https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081")
                .expect("wrap location");
        let vpn_base =
            webvpn::wrap("https://booking.lib.buaa.edu.cn/reserve/s/8irDuP").expect("wrap base");
        assert_eq!(
            parse_short_redirect_location(&vpn_loc, &vpn_base).expect("webvpn redirect"),
            ("23".into(), "5081".into())
        );
        assert_eq!(
            parse_short_redirect_location(
                "https://evil.example/h5/#/booking?area_id=23&seat_id=5081",
                "https://booking.lib.buaa.edu.cn/reserve/s/8irDuP"
            )
            .expect_err("foreign host")
            .code,
            ErrorCode::ChangedResponse
        );
    }
}
