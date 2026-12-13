//! Real read-only schedule, today and grade use cases.
//!
//! The mirror keeps the Apple recovery rule: a confirmed expired session gets
//! exactly one silent re-login and one retry; refresh failures keep the last
//! snapshot instead of clearing the page.
mod grades;
mod schedule;
mod today;

use super::cache::now_shanghai;
use crate::foundation::school_time;
use chrono::{Datelike, NaiveDate};

pub use ginkgo_domain::ports::{
    GradeData, GradeOutcome, ScheduleData, ScheduleOutcome, ScheduleQueryInput, TodayData,
    TodayOutcome,
};

pub(super) fn beijing_today() -> Option<NaiveDate> {
    let day = school_time::beijing_day(&now_shanghai()).ok()?;
    NaiveDate::parse_from_str(&day.local_date, "%Y-%m-%d").ok()
}

/// Active BUAA academic `(start_year, semester_index)` inferred from a Beijing
/// calendar date so pre-opened future semesters (e.g. `20262` opened in
/// November 2026) do not override the active autumn semester (`20261`).
pub(crate) fn preferred_academic_term(today: NaiveDate) -> (i32, u8) {
    match today.month() {
        9..=12 => (today.year(), 1),
        8 if today.day() >= 20 => (today.year(), 1),
        1 => (today.year() - 1, 1),
        2..=6 => (today.year() - 1, 2),
        _ => (today.year() - 1, 3),
    }
}

pub(super) fn preferred_graduate_term_id(today: NaiveDate) -> String {
    let (year, sem) = preferred_academic_term(today);
    format!("{year}{sem}")
}

pub(super) fn preferred_undergraduate_term_id(today: NaiveDate) -> String {
    let (year, sem) = preferred_academic_term(today);
    format!("{year}-{}-{sem}", year + 1)
}
