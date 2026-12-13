//! Portal personal metric JSON decoders (`it.buaa.edu.cn`, API.md §6I).
use crate::{
    codecs::{finance::parse_decimal_minor, json},
    AppError, ErrorCode,
};
use ginkgo_domain::features::network_account::PortalMetricValue;
use serde_json::Value;
use std::collections::BTreeMap;

pub const KEY_NET_FEE: &str = "net.netFee";
pub const KEY_BOOK_NUM: &str = "book.bookNum";
pub const KEY_MAIL_UNREAD: &str = "mail.unread";
pub const KEY_CLOUD_DRIVE: &str = "wangPan.wangPan";

pub const TARGET_PORTAL_KEYS: [&str; 4] =
    [KEY_NET_FEE, KEY_BOOK_NUM, KEY_MAIL_UNREAD, KEY_CLOUD_DRIVE];

fn portal_envelope(value: &Value) -> Result<&Value, AppError> {
    let code = json::optional_i64(value, "e").ok_or_else(AppError::changed)?;
    match code {
        0 => value
            .get("d")
            .filter(|d| d.is_object())
            .ok_or_else(AppError::changed),
        10013 => Err(AppError::with_detail(
            ErrorCode::ModuleAuthRequired,
            "portal_login_required",
        )),
        401 | 403 => Err(AppError::module_auth_required()),
        _ => Err(AppError::new(ErrorCode::BusinessRejected)),
    }
}

pub fn parse_portal_info(value: &Value) -> Result<(), AppError> {
    let d = portal_envelope(value)?;
    if !d.get("info").is_some_and(Value::is_object) {
        return Err(AppError::changed());
    }
    Ok(())
}

pub fn parse_portal_items(
    value: &Value,
) -> Result<BTreeMap<String, Result<String, AppError>>, AppError> {
    let d = portal_envelope(value)?;
    let rows = d
        .get("data")
        .and_then(Value::as_array)
        .ok_or_else(AppError::changed)?;
    let mut seen: BTreeMap<String, usize> = BTreeMap::new();
    let mut ids: BTreeMap<String, Result<String, AppError>> = BTreeMap::new();

    for row in rows {
        let Some(obj) = row.as_object() else {
            return Err(AppError::changed());
        };
        let key_opt = obj
            .get("key")
            .or_else(|| obj.get("mark"))
            .and_then(Value::as_str)
            .map(str::trim)
            .filter(|s| !s.is_empty());
        let Some(key) = key_opt else {
            continue;
        };
        if !TARGET_PORTAL_KEYS.contains(&key) {
            continue;
        }
        let count = seen.entry(key.to_owned()).or_insert(0);
        *count += 1;
        if *count > 1 {
            ids.insert(key.to_owned(), Err(AppError::changed()));
            continue;
        }
        let id_res = obj
            .get("id")
            .and_then(json::trimmed_scalar)
            .ok_or_else(AppError::changed);
        ids.insert(key.to_owned(), id_res);
    }

    for target in TARGET_PORTAL_KEYS {
        ids.entry(target.to_owned())
            .or_insert_with(|| Err(AppError::changed()));
    }
    Ok(ids)
}

pub fn parse_portal_detail(value: &Value) -> Result<PortalMetricValue, AppError> {
    let d = portal_envelope(value)?;
    let data = d
        .get("data")
        .filter(|v| v.is_object())
        .ok_or_else(AppError::changed)?;
    let raw_val = data
        .get("value")
        .and_then(json::trimmed_scalar)
        .ok_or_else(AppError::changed)?;
    if raw_val.starts_with('-') {
        return Err(AppError::changed());
    }
    let unit = match data.get("unit") {
        None | Some(Value::Null) => None,
        Some(Value::String(s)) => {
            let trimmed = s.trim();
            (!trimmed.is_empty()).then(|| trimmed.to_owned())
        }
        Some(_) => return Err(AppError::changed()),
    };
    Ok(PortalMetricValue {
        value: raw_val,
        unit,
    })
}

pub fn parse_net_fee_minor(metric: &PortalMetricValue) -> Result<i64, AppError> {
    let minor = parse_decimal_minor(&metric.value)?;
    if minor < 0 {
        return Err(AppError::changed());
    }
    Ok(minor)
}

pub fn parse_non_negative_count(metric: &PortalMetricValue) -> Result<u64, AppError> {
    metric
        .value
        .trim()
        .parse::<u64>()
        .map_err(|_| AppError::changed())
}
