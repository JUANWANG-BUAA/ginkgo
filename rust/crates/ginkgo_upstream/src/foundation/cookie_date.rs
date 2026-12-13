//! RFC 6265 §5.1.1 cookie `Expires` date parser.
use chrono::NaiveDate;
use std::time::UNIX_EPOCH;

pub(crate) fn parse_cookie_expires_ms(raw: &str) -> Option<i64> {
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
    parse_rfc6265_date_ms(trimmed)
}

/// Delimiters per RFC 6265 §5.1.1 (notably keeps `:` inside time tokens).
fn is_delimiter(byte: u8) -> bool {
    byte == 0x09
        || (0x20..=0x2f).contains(&byte)
        || (0x3b..=0x40).contains(&byte)
        || (0x5b..=0x60).contains(&byte)
        || (0x7b..=0x7e).contains(&byte)
}

fn parse_rfc6265_date_ms(raw: &str) -> Option<i64> {
    let mut time: Option<(u32, u32, u32)> = None;
    let mut day: Option<u32> = None;
    let mut month: Option<u32> = None;
    let mut year: Option<i32> = None;

    for token in raw.split(|c: char| c.is_ascii() && is_delimiter(c as u8)) {
        if token.is_empty() {
            continue;
        }
        if time.is_none()
            && let Some(parsed) = parse_time_token(token)
        {
            time = Some(parsed);
            continue;
        }
        if day.is_none()
            && let Some(parsed) = parse_day_token(token)
        {
            day = Some(parsed);
            continue;
        }
        if month.is_none()
            && let Some(parsed) = parse_month_token(token)
        {
            month = Some(parsed);
            continue;
        }
        if year.is_none()
            && let Some(parsed) = parse_year_token(token)
        {
            year = Some(parsed);
        }
    }

    let (hour, minute, second) = time?;
    let day = day?;
    let month = month?;
    let mut year = year?;
    if (70..=99).contains(&year) {
        year += 1900;
    } else if (0..=69).contains(&year) {
        year += 2000;
    }
    if year < 1601 || !(1..=31).contains(&day) || hour > 23 || minute > 59 || second > 59 {
        return None;
    }

    let dt = NaiveDate::from_ymd_opt(year, month, day)?.and_hms_opt(hour, minute, second)?;
    let ms = dt.and_utc().timestamp_millis();
    if year < 1970 || ms < 0 {
        Some(-1)
    } else {
        Some(ms)
    }
}

fn parse_time_token(token: &str) -> Option<(u32, u32, u32)> {
    let mut parts = token.split(':');
    let h = parts.next()?;
    let m = parts.next()?;
    let s = parts.next()?;
    if parts.next().is_some() {
        return None;
    }
    if !(1..=2).contains(&h.len())
        || !(1..=2).contains(&m.len())
        || !(1..=2).contains(&s.len())
        || !h.bytes().all(|b| b.is_ascii_digit())
        || !m.bytes().all(|b| b.is_ascii_digit())
        || !s.bytes().all(|b| b.is_ascii_digit())
    {
        return None;
    }
    Some((h.parse().ok()?, m.parse().ok()?, s.parse().ok()?))
}

fn parse_day_token(token: &str) -> Option<u32> {
    if !(1..=2).contains(&token.len()) || !token.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    token.parse::<u32>().ok()
}

fn parse_month_token(token: &str) -> Option<u32> {
    if token.len() < 3 || !token.is_ascii() {
        return None;
    }
    match token[..3].to_ascii_lowercase().as_str() {
        "jan" => Some(1),
        "feb" => Some(2),
        "mar" => Some(3),
        "apr" => Some(4),
        "may" => Some(5),
        "jun" => Some(6),
        "jul" => Some(7),
        "aug" => Some(8),
        "sep" => Some(9),
        "oct" => Some(10),
        "nov" => Some(11),
        "dec" => Some(12),
        _ => None,
    }
}

fn parse_year_token(token: &str) -> Option<i32> {
    if !(2..=4).contains(&token.len()) || !token.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    token.parse::<i32>().ok()
}
