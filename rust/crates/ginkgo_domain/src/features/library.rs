use serde::Serialize;

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryVenue {
    pub id: String,
    pub name: String,
    pub free: i32,
    pub total: i32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryArea {
    pub id: String,
    pub name: String,
    pub free: i32,
    pub total: i32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibrarySlot {
    /// Composite key: day + "/" + upstream segment id.
    pub id: String,
    pub day: String,
    pub start: String,
    pub end: String,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibrarySeat {
    pub id: String,
    pub name: String,
    pub status_name: String,
    pub available: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryBooking {
    pub id: String,
    /// Pre-composed display title (space/area/seat), never a member identity.
    pub title: String,
    pub area_name: String,
    pub seat_number: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub seat_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub area_id: Option<String>,
    pub day: String,
    pub start_time: String,
    pub end_time: String,
    pub status: String,
    pub status_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub booking_type: Option<i32>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub can_cancel: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub flag_in: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub flag_out: Option<bool>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub flag_leave: Option<bool>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum LibraryQrKind {
    LibrarySeat,
    BookIsbn,
    Unsupported,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryQrResolution {
    pub kind: LibraryQrKind,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub isbn: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub area_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub area_name: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub seat_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub seat: Option<LibrarySeat>,
    pub slots: Vec<LibrarySlot>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub default_slot_id: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub matched_booking: Option<LibraryBooking>,
    pub active_bookings: Vec<LibraryBooking>,
    pub message: String,
}

impl LibraryQrResolution {
    pub fn isbn(isbn: String) -> Self {
        Self {
            kind: LibraryQrKind::BookIsbn,
            isbn: Some(isbn),
            area_id: None,
            area_name: None,
            seat_id: None,
            seat: None,
            slots: Vec::new(),
            default_slot_id: None,
            matched_booking: None,
            active_bookings: Vec::new(),
            message: "已识别图书 ISBN".into(),
        }
    }

    pub fn unsupported() -> Self {
        Self {
            kind: LibraryQrKind::Unsupported,
            isbn: None,
            area_id: None,
            area_name: None,
            seat_id: None,
            seat: None,
            slots: Vec::new(),
            default_slot_id: None,
            matched_booking: None,
            active_bookings: Vec::new(),
            message: "暂不支持该二维码类型".into(),
        }
    }
}

/// Validates and normalizes an ISBN-13 string (`978`/`979` + valid EAN-13 check digit).
pub fn parse_isbn13(raw: &str) -> Option<String> {
    let trimmed = raw.trim();
    if trimmed.is_empty()
        || trimmed.len() > 32
        || !trimmed.chars().all(|c| c.is_ascii_digit() || c == '-')
    {
        return None;
    }
    let digits: String = trimmed.chars().filter(char::is_ascii_digit).collect();
    if digits.len() != 13 || !(digits.starts_with("978") || digits.starts_with("979")) {
        return None;
    }
    let sum: u32 = digits
        .bytes()
        .enumerate()
        .map(|(i, b)| {
            let d = u32::from(b - b'0');
            if i % 2 == 0 {
                d
            } else {
                d * 3
            }
        })
        .sum();
    sum.is_multiple_of(10).then_some(digits)
}

fn parse_slot_time(raw: &str) -> Option<chrono::NaiveTime> {
    let trimmed = raw.trim();
    ["%H:%M:%S", "%H:%M"]
        .iter()
        .find_map(|fmt| chrono::NaiveTime::parse_from_str(trimmed, fmt).ok())
}

/// Selects the most relevant default booking slot in Beijing time.
pub fn pick_default_slot(
    slots: &[LibrarySlot],
    now: chrono::NaiveDateTime,
) -> Option<&LibrarySlot> {
    let today = now.format("%Y-%m-%d").to_string();
    let now_time = now.time();
    let today_slots: Vec<&LibrarySlot> = slots.iter().filter(|s| s.day == today).collect();
    if let Some(active) = today_slots.iter().copied().find(|slot| {
        parse_slot_time(&slot.start).is_some_and(|start| {
            parse_slot_time(&slot.end).is_some_and(|end| start <= now_time && now_time < end)
        })
    }) {
        return Some(active);
    }
    if let Some(upcoming) = today_slots
        .iter()
        .copied()
        .filter(|slot| parse_slot_time(&slot.start).is_some_and(|start| start > now_time))
        .min_by_key(|slot| parse_slot_time(&slot.start))
    {
        return Some(upcoming);
    }
    if let Some(future) = slots
        .iter()
        .filter(|slot| slot.day.as_str() > today.as_str())
        .min_by_key(|slot| (slot.day.as_str(), parse_slot_time(&slot.start)))
    {
        return Some(future);
    }
    slots.first()
}

fn area_names_match(booking_area: &str, target_area: &str) -> bool {
    let trimmed = booking_area.trim();
    if trimmed.is_empty() {
        return false;
    }
    trimmed.eq_ignore_ascii_case(target_area)
        || trimmed
            .rsplit('/')
            .next()
            .is_some_and(|leaf| leaf.trim().eq_ignore_ascii_case(target_area))
}

/// Matches the user's active booking for a scanned seat strictly by seat ID,
/// falling back to exact normalized `(area_name, seat_number)` only when `seat_id`
/// is absent from the upstream booking payload.
pub fn match_booking_for_seat(
    bookings: &[LibraryBooking],
    area_id: &str,
    area_name: Option<&str>,
    seat_id: &str,
    seat: Option<&LibrarySeat>,
    now: chrono::NaiveDateTime,
) -> Option<LibraryBooking> {
    let active: Vec<&LibraryBooking> = bookings.iter().filter(|b| b.active_at(now)).collect();
    if let Some(exact) = active.iter().copied().find(|booking| {
        booking.seat_id.as_deref() == Some(seat_id)
            && booking.area_id.as_deref().is_none_or(|aid| aid == area_id)
    }) {
        return Some(exact.clone());
    }
    let area_name = area_name.map(str::trim).filter(|name| !name.is_empty())?;
    let seat = seat?;
    let seat_name = seat.name.trim();
    if seat_name.is_empty() {
        return None;
    }
    active
        .into_iter()
        .find(|booking| {
            booking.seat_id.is_none()
                && area_names_match(&booking.area_name, area_name)
                && !booking.seat_number.trim().is_empty()
                && booking.seat_number.trim() == seat_name
        })
        .cloned()
}

#[cfg(test)]
mod qr_tests {
    use super::*;

    #[test]
    fn isbn13_validates_prefix_and_checksum() {
        assert_eq!(
            parse_isbn13("978-7-111-42190-0").as_deref(),
            Some("9787111421900")
        );
        assert_eq!(
            parse_isbn13("9791032305690").as_deref(),
            Some("9791032305690")
        );
        assert_eq!(parse_isbn13("9787111421901"), None);
        assert_eq!(parse_isbn13("4006381333931"), None);
    }

    #[test]
    fn default_slot_prefers_active_then_upcoming_today() {
        let slots = vec![
            LibrarySlot {
                id: "2026-12-11/1".into(),
                day: "2026-12-11".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
            LibrarySlot {
                id: "2026-12-11/2".into(),
                day: "2026-12-11".into(),
                start: "10:00".into(),
                end: "12:00".into(),
            },
            LibrarySlot {
                id: "2026-12-12/1".into(),
                day: "2026-12-12".into(),
                start: "08:00".into(),
                end: "10:00".into(),
            },
        ];
        let active_now =
            chrono::NaiveDateTime::parse_from_str("2026-12-11 10:30", "%Y-%m-%d %H:%M").unwrap();
        assert_eq!(
            pick_default_slot(&slots, active_now).map(|s| s.id.as_str()),
            Some("2026-12-11/2")
        );
        let early_now =
            chrono::NaiveDateTime::parse_from_str("2026-12-11 07:00", "%Y-%m-%d %H:%M").unwrap();
        assert_eq!(
            pick_default_slot(&slots, early_now).map(|s| s.id.as_str()),
            Some("2026-12-11/1")
        );
        let late_now =
            chrono::NaiveDateTime::parse_from_str("2026-12-11 22:30", "%Y-%m-%d %H:%M").unwrap();
        assert_eq!(
            pick_default_slot(&slots, late_now).map(|s| s.id.as_str()),
            Some("2026-12-12/1")
        );
    }

    #[test]
    fn match_booking_fallback_supports_slash_delimited_area_path() {
        let now =
            chrono::NaiveDateTime::parse_from_str("2026-12-11 10:30", "%Y-%m-%d %H:%M").unwrap();
        let bookings = vec![LibraryBooking {
            id: "b1".into(),
            title: "四层中文借阅室东区 501".into(),
            area_name: "学院路校区图书馆/四楼/四层中文借阅室东区".into(),
            seat_number: "501".into(),
            seat_id: None,
            area_id: None,
            day: "2026-12-11".into(),
            start_time: "08:00".into(),
            end_time: "22:00".into(),
            status: "1".into(),
            status_name: "使用中".into(),
            booking_type: Some(1),
            can_cancel: Some(true),
            flag_in: Some(false),
            flag_out: Some(true),
            flag_leave: Some(false),
        }];
        let seat = LibrarySeat {
            id: "5081".into(),
            name: "501".into(),
            status_name: "使用中".into(),
            available: false,
        };
        assert_eq!(
            match_booking_for_seat(
                &bookings,
                "23",
                Some("四层中文借阅室东区"),
                "5081",
                Some(&seat),
                now,
            )
            .map(|b| b.id),
            Some("b1".into())
        );
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LibraryHistoryPage {
    pub bookings: Vec<LibraryBooking>,
    pub page: i32,
    pub page_size: i32,
    pub total: Option<i64>,
    pub has_next: bool,
}

pub fn current_actions(booking: &LibraryBooking) -> Vec<String> {
    let now: chrono::DateTime<chrono::Utc> = std::time::SystemTime::now().into();
    let now = now.with_timezone(&chrono_tz::Asia::Shanghai).naive_local();
    ["signin", "leave", "checkout", "cancel"]
        .into_iter()
        .filter(|action| booking.allows(action, now))
        .map(str::to_owned)
        .collect()
}

impl LibraryBooking {
    pub fn active_at(&self, now: chrono::NaiveDateTime) -> bool {
        if ["6", "8"].contains(&self.status.trim())
            || ["取消", "结束", "已完成", "过期", "失效"]
                .iter()
                .any(|s| self.status_name.contains(s))
        {
            return false;
        }
        let end = format!("{} {}", self.day, self.end_time);
        ["%Y-%m-%d %H:%M:%S", "%Y-%m-%d %H:%M"]
            .iter()
            .find_map(|format| chrono::NaiveDateTime::parse_from_str(&end, format).ok())
            .is_some_and(|end| end > now)
    }
    pub fn allows(&self, action: &str, now: chrono::NaiveDateTime) -> bool {
        if !self.active_at(now) {
            return false;
        }
        if action == "cancel" {
            return self.can_cancel != Some(false);
        }
        if !matches!(self.booking_type, None | Some(1)) {
            return false;
        }
        match action {
            "signin" => self.flag_in == Some(true) || self.flag_leave == Some(true),
            "leave" => self.flag_out == Some(true) && self.flag_leave != Some(true),
            "checkout" => self.flag_out == Some(true) || self.flag_leave == Some(true),
            _ => false,
        }
    }
}
