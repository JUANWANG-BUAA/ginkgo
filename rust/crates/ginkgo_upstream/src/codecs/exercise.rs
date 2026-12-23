//! API §6D. Decode only the fields needed by the logged-in student's dashboard.
use crate::{AppError, ErrorCode};
use ginkgo_domain::features::exercise::ExerciseCounts;
use serde_json::Value;

pub(crate) fn result(body: &str) -> Result<Value, AppError> {
    let mut response: Value = serde_json::from_str(body).map_err(|_| AppError::changed())?;
    let code = response["code"]
        .as_i64()
        .or_else(|| response["code"].as_str()?.parse().ok());
    match code {
        Some(1) => {}
        Some(-98) => return Err(AppError::module_auth_required()),
        Some(_) => return Err(AppError::new(ErrorCode::BusinessRejected)),
        None => return Err(AppError::changed()),
    }
    let mut result = response
        .get_mut("result")
        .filter(|v| v.is_object())
        .ok_or_else(AppError::changed)?
        .take();
    if result["data"].is_object() {
        return Ok(result["data"].take());
    }
    Ok(result)
}

fn number(value: &Value) -> Result<Option<u32>, AppError> {
    if value.is_null() {
        return Ok(None);
    }
    let n = match value.as_str() {
        Some(s) if !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()) => s.parse().ok(),
        _ => value.as_u64().and_then(|n| u32::try_from(n).ok()),
    };
    n.map(Some).ok_or_else(AppError::changed)
}
pub(crate) fn identity(value: &Value) -> Result<(u32, String), AppError> {
    let uid = number(&value["uid"])?
        .filter(|n| *n > 0)
        .ok_or_else(AppError::changed)?;
    let raw = value["token"]
        .as_str()
        .filter(|v| !v.is_empty() && v.len() <= 4096)
        .ok_or_else(AppError::changed)?;
    // decodeURIComponent preserves literal '+'. Protect delimiters before treating it as one form value.
    let encoded = format!("v={}", raw.replace('+', "%2B").replace('&', "%26"));
    let token = url::form_urlencoded::parse(encoded.as_bytes())
        .next()
        .ok_or_else(AppError::changed)?
        .1
        .into_owned();
    if token.contains('\u{fffd}') || token.chars().any(char::is_control) {
        return Err(AppError::changed());
    }
    Ok((uid, token))
}

pub(crate) fn sports_id(value: &Value) -> Result<u32, AppError> {
    let mut rows = value["list"]
        .as_array()
        .ok_or_else(AppError::changed)?
        .iter()
        .filter(|row| row["name"].as_str().is_some_and(|s| s.contains("体育")));
    let row = rows.next().ok_or_else(AppError::changed)?;
    if rows.next().is_some() {
        return Err(AppError::changed());
    }
    number(&row["classify_id"])?
        .filter(|n| *n > 0)
        .ok_or_else(AppError::changed)
}

pub(crate) fn counts(value: &Value) -> Result<ExerciseCounts, AppError> {
    let data = ExerciseCounts {
        credited: number(&value["term_good_count_show"])?,
        submitted: number(&value["term_count"])?,
        td: number(&value["td_count"])?,
        rewards: number(&value["match_count"])?,
        week: number(&value["week_count"])?,
        week_limit: number(&value["week_num"])?,
        term_target: number(&value["term_num"])?,
    };
    if data.credited.is_none()
        && data.td.is_none()
        && data.submitted.is_none()
        && data.week.is_none()
    {
        return Err(AppError::changed());
    }
    Ok(data)
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;
    #[test]
    fn credit_after_adjustments_and_missing_td_are_distinct_from_submissions() {
        let data=counts(&json!({"term_count":25,"term_good_count":16,"term_good_count_show":"11","match_count":0})).unwrap();
        assert_eq!(data.credited, Some(11));
        assert_eq!(data.td, None);
        assert_eq!(data.total(), None);
        let partial = counts(&json!({"td_count":0,"term_good_count":16})).unwrap();
        assert_eq!(partial.credited, None);
        assert_eq!(partial.td, Some(0));
        assert!(counts(&json!({"td_count":-2})).is_err());
        assert!(counts(&json!({"td_count":1.5})).is_err());
        assert!(counts(&json!({"term_good_count":22})).is_err());
        assert!(sports_id(&json!({"list":[{"classify_id":1,"name":"艺术"}]})).is_err());
        assert!(sports_id(
            &json!({"list":[{"name":"体育","classify_id":2},{"name":"体育","classify_id":1}]})
        )
        .is_err());
    }
}
