//! Shared JSON scalar extraction helpers for upstream response codecs.
use crate::AppError;
use serde_json::Value;

/// Extract a JSON string or number as an untrimmed string.
pub(crate) fn scalar_string(value: &Value) -> Option<String> {
    match value {
        Value::String(s) => Some(s.clone()),
        Value::Number(n) => Some(n.to_string()),
        _ => None,
    }
}

/// Extract a non-blank trimmed string or number as a string.
pub(crate) fn trimmed_scalar(value: &Value) -> Option<String> {
    match value {
        Value::String(s) => {
            let trimmed = s.trim();
            (!trimmed.is_empty()).then(|| trimmed.to_owned())
        }
        Value::Number(n) => Some(n.to_string()),
        _ => None,
    }
}

/// Extract an optional scalar string field from an object (`row[key]`).
pub(crate) fn optional_string(row: &Value, key: &str) -> Option<String> {
    row.get(key).and_then(scalar_string)
}

/// Extract a required non-blank scalar string field from an object.
pub(crate) fn required_string(row: &Value, key: &str) -> Result<String, AppError> {
    optional_string(row, key)
        .filter(|value| !value.trim().is_empty())
        .ok_or_else(AppError::changed)
}

/// Strictly extract an optional scalar string field (`null`/absent => `None`,
/// blank string => `None`, non-scalar type => `ChangedResponse`).
pub(crate) fn strict_optional_scalar(row: &Value, key: &str) -> Result<Option<String>, AppError> {
    match row.get(key) {
        None | Some(Value::Null) => Ok(None),
        Some(Value::String(s)) => Ok((!s.trim().is_empty()).then(|| s.clone())),
        Some(Value::Number(n)) => Ok(Some(n.to_string())),
        _ => Err(AppError::changed()),
    }
}

/// Strictly extract a required non-blank scalar string field.
pub(crate) fn strict_required_scalar(row: &Value, key: &str) -> Result<String, AppError> {
    strict_optional_scalar(row, key)?.ok_or_else(AppError::changed)
}

/// Extract an integer from either a JSON integer or a trimmed decimal string.
pub(crate) fn i64_value(value: &Value) -> Option<i64> {
    value
        .as_i64()
        .or_else(|| value.as_str()?.trim().parse().ok())
}

/// Extract an optional integer field from an object.
pub(crate) fn optional_i64(row: &Value, key: &str) -> Option<i64> {
    row.get(key).and_then(i64_value)
}

/// Extract a required integer field from an object.
pub(crate) fn required_i64(row: &Value, key: &str) -> Result<i64, AppError> {
    optional_i64(row, key).ok_or_else(AppError::changed)
}
