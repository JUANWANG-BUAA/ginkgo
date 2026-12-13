//! Synthetic use cases projected through the same public DTOs.
use super::*;
use crate::api::dto_mappers;

pub(super) fn load_rule_examples() -> RuleExamples {
    match application::demo_rules() {
        Ok((day, snapshot)) => RuleExamples {
            local_date: day.local_date,
            minutes_since_midnight: day.minutes_since_midnight as i32,
            time_zone: day.time_zone,
            cached_weeks: snapshot
                .term_courses
                .as_ref()
                .into_iter()
                .flat_map(|weeks| weeks.keys())
                .filter_map(|key| key.parse::<i32>().ok())
                .collect(),
            selected_week: snapshot.week_number,
            course_names: snapshot
                .courses
                .into_iter()
                .map(|course| course.name)
                .collect(),
            failure: None,
        },
        Err(error) => RuleExamples {
            local_date: String::new(),
            minutes_since_midnight: 0,
            time_zone: String::new(),
            cached_weeks: vec![],
            selected_week: 0,
            course_names: vec![],
            failure: Some(error.code.into()),
        },
    }
}

pub(super) fn load_demo_schedule() -> ScheduleResponse {
    match application::demo_schedule::load() {
        Ok(bundle) => ScheduleResponse {
            term_id: bundle
                .terms
                .iter()
                .find(|term| term.selected)
                .or_else(|| bundle.terms.first())
                .map(|term| term.id.clone())
                .unwrap_or_default(),
            terms: bundle
                .terms
                .into_iter()
                .map(dto_mappers::schedule_term)
                .collect(),
            weeks: bundle
                .weeks
                .into_iter()
                .map(dto_mappers::schedule_week)
                .collect(),
            week_number: bundle.week_number,
            courses: bundle
                .courses
                .into_iter()
                .map(dto_mappers::schedule_course)
                .collect(),
            exams: bundle
                .exams
                .into_iter()
                .map(dto_mappers::schedule_exam)
                .collect(),
            fetched_at: None,
            failure: None,
            failure_detail: None,
        },
        Err(error) => dto_mappers::schedule_failure(error.code.into(), error.detail),
    }
}

pub(super) fn load_demo_grades() -> GradeResponse {
    match application::demo_grades::load() {
        Ok(bundle) => GradeResponse {
            term_id: bundle.term_id,
            summary: dto_mappers::grade_summary(bundle.summary),
            courses: bundle
                .courses
                .into_iter()
                .map(dto_mappers::grade_course)
                .collect(),
            fetched_at: None,
            failure: None,
            failure_detail: None,
        },
        Err(error) => dto_mappers::grade_failure(error.code.into(), error.detail),
    }
}

pub(super) fn load_demo_today() -> TodayResponse {
    match application::demo_today::load() {
        Ok(bundle) => TodayResponse {
            date: bundle.date,
            courses: bundle
                .courses
                .into_iter()
                .map(dto_mappers::today_course)
                .collect(),
            fetched_at: None,
            failure: None,
            failure_detail: None,
        },
        Err(error) => dto_mappers::today_failure(&error),
    }
}

pub(super) fn load_demo_homework() -> HomeworkResponse {
    match application::demo_homework::load() {
        Ok(bundle) => HomeworkResponse {
            fetched_at: None,
            roles_complete: None,
            term_name: bundle.term_name,
            term_code: bundle.term_code,
            items: bundle
                .page
                .items
                .into_iter()
                .map(dto_mappers::homework_item)
                .collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => dto_mappers::homework_failure(&error),
    }
}

pub(super) fn load_demo_checkin() -> CheckInResponse {
    match application::demo_checkin::load() {
        Ok(day) => CheckInResponse {
            date: day.date,
            courses: day
                .courses
                .into_iter()
                .map(dto_mappers::checkin_course)
                .collect(),
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: None,
            failure_detail: None,
        },
        Err(error) => dto_mappers::checkin_failure(error.code.into(), error.detail),
    }
}

pub(super) fn load_demo_checkin_qr(course_id: &str) -> CheckInQrResponse {
    match application::demo_checkin::prepare_qr(course_id) {
        Ok(ticket) => dto_mappers::checkin_qr_response(ticket, true),
        Err(error) => dto_mappers::checkin_qr_failure(course_id.to_owned(), true, &error),
    }
}
