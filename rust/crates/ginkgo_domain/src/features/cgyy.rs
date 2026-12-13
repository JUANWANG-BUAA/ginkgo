use serde::Serialize;

#[derive(Clone, Debug, Serialize)]
pub struct Site {
    pub id: i64,
    pub name: String,
    pub venue: String,
    pub campus: String,
    pub seats: Option<i64>,
    pub open_start: String,
    pub open_end: String,
}
#[derive(Clone, Debug, Serialize)]
pub struct Slot {
    pub time: String,
    pub status: String,
}
#[derive(Clone, Debug, Serialize)]
pub struct Space {
    pub name: String,
    pub slots: Vec<Slot>,
}
#[derive(Clone, Debug, Serialize)]
pub struct Day {
    pub site_id: i64,
    pub date: String,
    pub dates: Vec<String>,
    pub spaces: Vec<Space>,
}
#[derive(Clone, Debug, Serialize)]
pub struct Order {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub order_status: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub check_status: Option<i64>,
    pub can_cancel: bool,
    pub id: i64,
    pub place: String,
    pub date: String,
    pub time: String,
    pub status: String,
}

#[derive(Clone, Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct CgyyLockCode {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub qr_code: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub due_date: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub trade_no: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub venue_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub site_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub space_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub order_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reservation_date: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reservation_date_detail: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reservation_start_date: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reservation_end_date: Option<String>,
}

/// Hours before `reservationStartDate` when local cancellation closes.
pub const CANCEL_CUTOFF_HOURS: i64 = 4;

/// Conservative local cancellation gate: only orders with `orderStatus` in {1, 3},
/// `checkStatus` in 0..=6, and a valid `reservationStartDate` (`%Y-%m-%d %H:%M:%S`)
/// strictly more than [`CANCEL_CUTOFF_HOURS`] hours after `now_beijing` are eligible.
pub fn can_cancel_order(
    order_status: Option<i64>,
    check_status: Option<i64>,
    reservation_start: Option<&str>,
    now_beijing: chrono::NaiveDateTime,
) -> bool {
    let start = reservation_start
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .and_then(|value| chrono::NaiveDateTime::parse_from_str(value, "%Y-%m-%d %H:%M:%S").ok());
    matches!(order_status, Some(1 | 3))
        && check_status.is_some_and(|status| (0..=6).contains(&status))
        && start
            .is_some_and(|start| now_beijing < start - chrono::Duration::hours(CANCEL_CUTOFF_HOURS))
}

#[cfg(test)]
mod tests {
    use super::*;
    use chrono::NaiveDate;

    fn beijing_wall(y: i32, m: u32, d: u32, h: u32, min: u32, s: u32) -> chrono::NaiveDateTime {
        NaiveDate::from_ymd_opt(y, m, d)
            .expect("valid date")
            .and_hms_opt(h, min, s)
            .expect("valid time")
    }

    #[test]
    fn cancel_gate_enforces_four_hour_cutoff_and_status_bounds() {
        let start = Some("2026-10-25 14:00:00");
        let just_before_cutoff = beijing_wall(2026, 10, 25, 9, 59, 59);
        let exactly_at_cutoff = beijing_wall(2026, 10, 25, 10, 0, 0);
        let inside_cutoff = beijing_wall(2026, 10, 25, 10, 0, 1);

        assert!(can_cancel_order(
            Some(1),
            Some(0),
            start,
            just_before_cutoff
        ));
        assert!(can_cancel_order(
            Some(3),
            Some(6),
            start,
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(1),
            Some(0),
            start,
            exactly_at_cutoff
        ));
        assert!(!can_cancel_order(Some(1), Some(0), start, inside_cutoff));

        // Invalid order_status
        assert!(!can_cancel_order(None, Some(0), start, just_before_cutoff));
        assert!(!can_cancel_order(
            Some(0),
            Some(0),
            start,
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(2),
            Some(0),
            start,
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(4),
            Some(0),
            start,
            just_before_cutoff
        ));

        // Invalid check_status
        assert!(!can_cancel_order(Some(1), None, start, just_before_cutoff));
        assert!(!can_cancel_order(
            Some(1),
            Some(-1),
            start,
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(1),
            Some(7),
            start,
            just_before_cutoff
        ));

        // Missing or malformed start timestamp
        assert!(!can_cancel_order(
            Some(1),
            Some(0),
            None,
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(1),
            Some(0),
            Some(""),
            just_before_cutoff
        ));
        assert!(!can_cancel_order(
            Some(1),
            Some(0),
            Some("2026-10-25 14:00"),
            just_before_cutoff
        ));
    }
}
