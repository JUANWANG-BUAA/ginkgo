//! Coarse use cases. Decode untrusted input here; domain never sees Flutter state.
mod bhpan_service;
mod bykc_service;
mod cache;
mod campus_card_service;
pub use bykc_service::{BykcChosenOutcome, BykcOutcome, BykcStatisticsOutcome};
mod checkin_service;
mod classroom_service;
mod cloud_print_service;
pub mod demo_checkin;
pub mod demo_grades;
pub mod demo_homework;
pub mod demo_library;
pub mod demo_repository;
pub mod demo_schedule;
pub mod demo_today;
mod homework_service;
pub use homework_service::{HomeworkDetailOutcome, HomeworkOutcome};
pub mod background_session;
mod library_service;
mod schedule_service;
pub mod session_service;
use crate::{
    codecs::{classroom, schedule},
    foundation::school_time,
    AppError,
};
pub use checkin_service::{CheckInData, CheckInOutcome};
pub use classroom_service::{ClassroomOutcome, ClassroomQueryInput};
pub use library_service::{LibraryBookingsOutcome, LibraryVenuesOutcome};
pub use schedule_service::{
    GradeData, GradeOutcome, ScheduleData, ScheduleOutcome, ScheduleQueryInput, TodayData,
    TodayOutcome,
};
use serde::Deserialize;
pub use session_service::{RoutePreference, SchoolClient, SessionOutcome, SessionStatus};

/// Synthetic demo source is compiled from the shared fixture, never copied to Dart.
#[derive(Deserialize)]
struct ClassroomFixture {
    input: classroom::FilterRequest,
}

pub fn demo_classrooms(
    search: String,
    section: i32,
    minimum_free_sections: i32,
    minimum_consecutive_sections: i32,
    building: Option<String>,
    sort: classroom::Sort,
) -> Result<classroom::FilterResult, AppError> {
    let mut fixture: ClassroomFixture = serde_json::from_str(include_str!(
        "../../../../../fixtures/classroom/filter-v1.json"
    ))
    .map_err(|_| AppError::changed())?;
    fixture.input.search = search;
    fixture.input.section = section;
    fixture.input.minimum_free_sections = minimum_free_sections;
    fixture.input.minimum_consecutive_sections = minimum_consecutive_sections;
    fixture.input.building = building;
    fixture.input.sort = sort;
    classroom::filter(fixture.input)
}

pub fn demo_rules() -> Result<(school_time::SchoolDay, schedule::Snapshot), AppError> {
    #[derive(Deserialize)]
    struct TimeFixture {
        input: school_time::DayRequest,
    }
    #[derive(Deserialize)]
    struct ScheduleFixture {
        input: schedule::MergeRequest,
    }
    let time: TimeFixture = serde_json::from_str(include_str!(
        "../../../../../fixtures/time/beijing-day-v1.json"
    ))
    .map_err(|_| AppError::changed())?;
    let schedule: ScheduleFixture = serde_json::from_str(include_str!(
        "../../../../../fixtures/schedule/week-snapshot-v1.json"
    ))
    .map_err(|_| AppError::changed())?;
    let snapshot = schedule::retain_weeks(schedule.input)?;
    let selected = snapshot.select_week(5).ok_or_else(AppError::changed)?;
    Ok((school_time::beijing_day(&time.input.instant)?, selected))
}

#[cfg(test)]
mod tests;

mod graduate_service;
pub use graduate_service::{GraduateOutcome, GraduatePart};

mod campus_activities_service;
mod career_service;
mod notices_service;
pub use notices_service::NoticesOutcome;
mod cgyy_booking_service;
mod cgyy_service;
pub use cgyy_service::CgyyOutcome;

mod library_books_service;
mod library_loans_service;
mod library_stats_service;
mod shuttle_service;

pub mod updates_service;

mod library_mutation_service;

pub(crate) mod module_state;
pub mod public_client;
pub use public_client::PublicClient;
mod recovery;
mod snapshots;

pub use ginkgo_domain::ports::DataOutcome;

pub mod demo_campus;

mod homework_submission_service;

mod evaluation_service;
mod exercise_service;
mod finance_service;
mod learning_service;
mod network_account_service;
