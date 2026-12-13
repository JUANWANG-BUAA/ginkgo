//! Fixed-point binary traffic quantity parsing and summation (`byte`/`K`/`M`/`G`/`T`).
use crate::AppError;

#[derive(Debug, Clone, Copy)]
pub(super) struct TrafficQuantity {
    micro_bytes: u128,
    unit_rank: u32,
}

pub(super) fn parse_traffic_quantity(raw: &str) -> Result<TrafficQuantity, AppError> {
    let trimmed = raw.split_whitespace().collect::<String>().replace(',', "");
    if trimmed.is_empty() || trimmed.starts_with('-') {
        return Err(AppError::changed());
    }
    let Some(split_idx) = trimmed.find(|c: char| !c.is_ascii_digit() && c != '.') else {
        let (w, f) = trimmed.split_once('.').unwrap_or((trimmed.as_str(), ""));
        if !w.is_empty()
            && f.len() <= 6
            && w.bytes().all(|b| b == b'0')
            && f.bytes().all(|b| b == b'0')
        {
            return Ok(TrafficQuantity {
                micro_bytes: 0,
                unit_rank: 0,
            });
        }
        return Err(AppError::changed());
    };
    let (num_part, unit_part) = trimmed.split_at(split_idx);
    let num_part = num_part.trim();
    let unit_part = unit_part.trim();
    if num_part.is_empty() || unit_part.is_empty() {
        return Err(AppError::changed());
    }
    let unit_rank = match unit_part.to_ascii_lowercase().as_str() {
        "byte" | "bytes" | "b" => 0,
        "k" | "kb" | "kib" => 1,
        "m" | "mb" | "mib" => 2,
        "g" | "gb" | "gib" => 3,
        "t" | "tb" | "tib" => 4,
        _ => return Err(AppError::changed()),
    };
    let (whole_str, frac_str) = num_part.split_once('.').unwrap_or((num_part, ""));
    if whole_str.is_empty()
        || frac_str.len() > 6
        || !whole_str.bytes().all(|b| b.is_ascii_digit())
        || !frac_str.bytes().all(|b| b.is_ascii_digit())
    {
        return Err(AppError::changed());
    }
    let whole: u128 = whole_str.parse().map_err(|_| AppError::changed())?;
    let mut padded_frac = frac_str.to_owned();
    while padded_frac.len() < 6 {
        padded_frac.push('0');
    }
    let frac: u128 = padded_frac.parse().map_err(|_| AppError::changed())?;
    let micro_units = whole
        .checked_mul(1_000_000)
        .and_then(|v| v.checked_add(frac))
        .ok_or_else(AppError::changed)?;
    let factor = 1024_u128.pow(unit_rank);
    let micro_bytes = micro_units
        .checked_mul(factor)
        .ok_or_else(AppError::changed)?;
    Ok(TrafficQuantity {
        micro_bytes,
        unit_rank,
    })
}

pub(super) fn sum_and_format_quantities(items: &[TrafficQuantity]) -> Result<String, AppError> {
    let max_rank = items
        .iter()
        .map(|q| q.unit_rank)
        .max()
        .ok_or_else(AppError::changed)?;
    let mut total_micro_bytes: u128 = 0;
    for item in items {
        total_micro_bytes = total_micro_bytes
            .checked_add(item.micro_bytes)
            .ok_or_else(AppError::changed)?;
    }
    let divisor = 1024_u128.pow(max_rank);
    let rounded_micro = total_micro_bytes
        .checked_add(divisor / 2)
        .ok_or_else(AppError::changed)?
        / divisor;
    let whole = rounded_micro / 1_000_000;
    let frac = rounded_micro % 1_000_000;
    let suffix = match max_rank {
        0 => "byte",
        1 => "K",
        2 => "M",
        3 => "G",
        4 => "T",
        _ => return Err(AppError::changed()),
    };
    if frac == 0 {
        Ok(format!("{whole}{suffix}"))
    } else {
        let frac_text = format!("{frac:06}");
        let trimmed = frac_text.trim_end_matches('0');
        Ok(format!("{whole}.{trimmed}{suffix}"))
    }
}
