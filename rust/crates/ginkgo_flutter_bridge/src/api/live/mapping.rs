//! Domain outcome to FFI value mapping.
use super::*;
use crate::api::dto_mappers;

pub(super) fn mutation_response(
    outcome: ginkgo_core::features::mutation::MutationOutcome,
) -> MutationResponse {
    use ginkgo_core::features::mutation::MutationState;
    MutationResponse {
        state: match outcome.state {
            MutationState::Accepted => "accepted",
            MutationState::Rejected => "rejected",
            MutationState::Uncertain => "uncertain",
            MutationState::NotSubmitted => "notSubmitted",
        }
        .into(),
        message: outcome.message,
    }
}

pub(super) fn grade_response(outcome: GradeOutcome) -> GradeResponse {
    let (failure, failure_detail) = outcome
        .failure
        .as_ref()
        .map(failure)
        .unwrap_or((None, None));
    GradeResponse {
        term_id: outcome.data.term_id,
        summary: dto_mappers::grade_summary(outcome.data.summary),
        courses: outcome
            .data
            .courses
            .into_iter()
            .map(dto_mappers::grade_course)
            .collect(),
        fetched_at: Some(outcome.fetched_at),
        failure,
        failure_detail,
    }
}

pub(super) fn grade_failure(failure: FailureCode, detail: Option<String>) -> GradeResponse {
    dto_mappers::grade_failure(failure, detail)
}

pub(super) fn checkin_response(outcome: CheckInOutcome) -> CheckInResponse {
    let (failure, failure_detail) = outcome
        .failure
        .as_ref()
        .map(failure)
        .unwrap_or((None, None));
    CheckInResponse {
        date: outcome.data.date,
        courses: outcome
            .data
            .courses
            .into_iter()
            .map(dto_mappers::checkin_course)
            .collect(),
        fetched_at: Some(outcome.fetched_at),
        from_cache: outcome.from_cache,
        stale: outcome.stale,
        failure,
        failure_detail,
    }
}

pub(super) fn checkin_failure(failure: FailureCode, detail: Option<String>) -> CheckInResponse {
    dto_mappers::checkin_failure(failure, detail)
}

pub(super) fn today_response(outcome: TodayOutcome) -> TodayResponse {
    let (failure, failure_detail) = outcome
        .failure
        .as_ref()
        .map(failure)
        .unwrap_or((None, None));
    TodayResponse {
        date: outcome.data.date,
        courses: outcome
            .data
            .courses
            .into_iter()
            .map(dto_mappers::today_course)
            .collect(),
        fetched_at: Some(outcome.fetched_at),
        failure,
        failure_detail,
    }
}

pub(super) fn schedule_response(outcome: ScheduleOutcome) -> ScheduleResponse {
    let (failure, failure_detail) = outcome
        .failure
        .as_ref()
        .map(failure)
        .unwrap_or((None, None));
    ScheduleResponse {
        terms: outcome
            .data
            .terms
            .into_iter()
            .map(dto_mappers::schedule_term)
            .collect(),
        weeks: outcome
            .data
            .weeks
            .into_iter()
            .map(dto_mappers::schedule_week)
            .collect(),
        term_id: outcome.data.term_id,
        week_number: outcome.data.week_number,
        courses: outcome
            .data
            .courses
            .into_iter()
            .map(dto_mappers::schedule_course)
            .collect(),
        exams: outcome
            .data
            .exams
            .into_iter()
            .map(dto_mappers::schedule_exam)
            .collect(),
        fetched_at: Some(outcome.fetched_at),
        failure,
        failure_detail,
    }
}

pub(super) fn schedule_failure(failure: FailureCode, detail: Option<String>) -> ScheduleResponse {
    dto_mappers::schedule_failure(failure, detail)
}

pub(super) fn classroom_response(outcome: ClassroomOutcome) -> ClassroomResponse {
    dto_mappers::classroom_response_from_filter(
        outcome.data,
        Some(outcome.fetched_at),
        outcome.from_cache,
        outcome.failure.as_ref(),
    )
}

pub(super) fn classroom_sort(sort: ClassroomSort) -> classroom_domain::Sort {
    dto_mappers::classroom_sort(sort)
}

pub(super) fn outcome_response(
    service: &LiveService,
    outcome: SessionOutcome,
    remembered: bool,
) -> SessionResponse {
    match outcome {
        SessionOutcome::SignedIn { .. } => SessionResponse {
            remembered,
            ..status_response(service.status())
        },
        SessionOutcome::CaptchaRequired(CaptchaChallenge { id, image_url, .. }) => {
            SessionResponse {
                state: SessionState::CaptchaRequired,
                captcha_id: Some(id),
                captcha_image_url: Some(image_url),
                ..signed_out()
            }
        }
        SessionOutcome::SignedOut => signed_out(),
    }
}

pub(super) fn status_response(status: SessionStatus) -> SessionResponse {
    if let (Some(account), Some(profile)) = (status.account, status.profile) {
        SessionResponse {
            state: SessionState::SignedIn,
            account: Some(account),
            name: Some(profile.name),
            route: Some(match status.route {
                ginkgo_core::application::RoutePreference::Automatic => RouteChoice::Automatic,
                ginkgo_core::application::RoutePreference::Direct => RouteChoice::Direct,
                ginkgo_core::application::RoutePreference::WebVpn => RouteChoice::WebVpn,
            }),
            ..signed_out()
        }
    } else {
        signed_out()
    }
}

pub(super) fn failure_response(error: AppError) -> SessionResponse {
    let (failure, failure_detail) = failure(&error);
    SessionResponse {
        failure,
        failure_detail,
        ..signed_out()
    }
}

pub(super) fn signed_out() -> SessionResponse {
    SessionResponse {
        state: SessionState::SignedOut,
        account: None,
        name: None,
        captcha_id: None,
        captcha_image_url: None,
        remembered: false,
        route: None,
        failure: None,
        failure_detail: None,
    }
}

pub(super) fn failure(error: &AppError) -> (Option<FailureCode>, Option<String>) {
    dto_mappers::failure(error)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::mirror::CheckInStatus as CheckInStatusDto;
    #[test]
    fn mutation_states_map_one_to_one_and_uncertainty_never_reads_accepted() {
        use ginkgo_core::features::mutation::{MutationOutcome, MutationState};
        let cases = [
            (MutationState::Accepted, "accepted"),
            (MutationState::Rejected, "rejected"),
            (MutationState::Uncertain, "uncertain"),
            (MutationState::NotSubmitted, "notSubmitted"),
        ];
        for (state, expected) in cases {
            let response = mutation_response(MutationOutcome::new(state, "合成结果"));
            assert_eq!(response.state, expected);
            assert_eq!(response.message, "合成结果");
        }
        // The write-path red line: an unknown outcome must never present as a
        // confirmed submission, or the UI would resubmit it.
        let uncertain = mutation_response(MutationOutcome::uncertain());
        assert_eq!(uncertain.state, "uncertain");
        assert_ne!(uncertain.state, "accepted");
        assert_ne!(uncertain.state, "rejected");
        assert_ne!(uncertain.state, "notSubmitted");
    }

    #[test]
    fn checkin_status_maps_per_variant_and_copies_course_fields() {
        use ginkgo_core::application::{CheckInData, CheckInOutcome};
        use ginkgo_core::features::checkin::{CheckInCourse, CheckInStatus};
        let course = |status: CheckInStatus| CheckInCourse {
            id: format!("course-{status:?}"),
            course_id: Some("CS101".into()),
            course_num: Some("01".into()),
            course_name: "操作系统".into(),
            begins_at: "08:00".into(),
            ends_at: "09:35".into(),
            status,
            teacher_name: Some("李文".into()),
            classroom_name: Some("主楼 B202".into()),
            merged_record_count: 3,
            conflicting: true,
            sign_in_allowed: true,
        };
        let cases = [
            (CheckInStatus::NotSigned, CheckInStatusDto::NotSigned),
            (CheckInStatus::Signed, CheckInStatusDto::Signed),
            (CheckInStatus::Unknown, CheckInStatusDto::Unknown),
        ];
        let outcome = CheckInOutcome {
            data: CheckInData {
                date: "2026-10-25".into(),
                courses: cases.iter().map(|(status, _)| course(*status)).collect(),
            },
            fetched_at: "2026-10-25 08:00:00".into(),
            from_cache: true,
            stale: false,
            failure: None,
        };
        let response = checkin_response(outcome);
        assert_eq!(response.date, "2026-10-25");
        assert_eq!(response.fetched_at.as_deref(), Some("2026-10-25 08:00:00"));
        assert!(response.from_cache);
        assert!(!response.stale);
        assert!(response.failure.is_none());
        assert_eq!(response.courses.len(), 3);
        for ((_, expected), dto) in cases.iter().zip(&response.courses) {
            assert_eq!(
                std::mem::discriminant(&dto.status),
                std::mem::discriminant(expected)
            );
            assert_eq!(dto.merged_record_count, 3);
            assert_eq!(dto.sign_in_allowed, Some(true));
            assert!(dto.conflicting);
            assert_eq!(dto.course_name, "操作系统");
        }
    }

    #[test]
    fn schedule_response_copies_every_field_and_week_dates_render_iso() {
        use chrono::NaiveDate;
        use ginkgo_core::application::{ScheduleData, ScheduleOutcome};
        use ginkgo_core::features::schedule::{CourseMeeting, Exam, Term, Week};
        let outcome = ScheduleOutcome {
            data: ScheduleData {
                terms: vec![Term {
                    id: "2026-1".into(),
                    name: "2026-2027学年第一学期".into(),
                    selected: true,
                }],
                weeks: vec![Week {
                    number: 6,
                    start_date: NaiveDate::from_ymd_opt(2026, 10, 19).unwrap(),
                    end_date: NaiveDate::from_ymd_opt(2026, 10, 25).unwrap(),
                    current: true,
                }],
                term_id: "2026-1".into(),
                week_number: 6,
                courses: vec![CourseMeeting {
                    id: "meeting-1".into(),
                    name: "算法设计与分析".into(),
                    day: 1,
                    start_section: 1,
                    end_section: 2,
                    start_time: Some("08:00".into()),
                    end_time: Some("09:35".into()),
                    place: Some("新主楼 A101".into()),
                    teacher: Some("李文".into()),
                    color: Some("blue".into()),
                }],
                exams: vec![Exam {
                    id: "exam-1".into(),
                    course_name: "操作系统".into(),
                    course_no: Some("CS201".into()),
                    exam_time_description: Some("第17周".into()),
                    exam_date: Some("2027-01-08".into()),
                    start_time: Some("14:00".into()),
                    end_time: Some("16:00".into()),
                    exam_place: Some("主楼 B202".into()),
                    exam_seat_no: Some("12".into()),
                    week: Some(17),
                    exam_status: Some("正常".into()),
                    exam_type: Some("闭卷".into()),
                    task_id: Some("task-hidden".into()),
                }],
            },
            fetched_at: "2026-10-25 09:00:00".into(),
            from_cache: false,
            stale: false,
            failure: None,
        };
        let response = schedule_response(outcome);
        assert_eq!(response.term_id, "2026-1");
        assert_eq!(response.week_number, 6);
        assert_eq!(response.terms.len(), 1);
        let term = &response.terms[0];
        assert_eq!(term.id, "2026-1");
        assert!(term.selected);
        let week = &response.weeks[0];
        assert_eq!(week.number, 6);
        assert_eq!(week.start_date, "2026-10-19");
        assert_eq!(week.end_date, "2026-10-25");
        assert!(week.current);
        let course = &response.courses[0];
        assert_eq!(course.id, "meeting-1");
        assert_eq!(course.name, "算法设计与分析");
        assert_eq!(course.day, 1);
        assert_eq!(course.start_section, 1);
        assert_eq!(course.end_section, 2);
        assert_eq!(course.start_time.as_deref(), Some("08:00"));
        assert_eq!(course.end_time.as_deref(), Some("09:35"));
        assert_eq!(course.place.as_deref(), Some("新主楼 A101"));
        assert_eq!(course.teacher.as_deref(), Some("李文"));
        assert_eq!(course.color.as_deref(), Some("blue"));
        let exam = &response.exams[0];
        assert_eq!(exam.id, "exam-1");
        assert_eq!(exam.course_name, "操作系统");
        assert_eq!(exam.course_no.as_deref(), Some("CS201"));
        assert_eq!(exam.exam_time_description.as_deref(), Some("第17周"));
        assert_eq!(exam.exam_date.as_deref(), Some("2027-01-08"));
        assert_eq!(exam.start_time.as_deref(), Some("14:00"));
        assert_eq!(exam.end_time.as_deref(), Some("16:00"));
        assert_eq!(exam.exam_place.as_deref(), Some("主楼 B202"));
        assert_eq!(exam.exam_seat_no.as_deref(), Some("12"));
        assert_eq!(exam.week, Some(17));
        assert_eq!(exam.exam_status.as_deref(), Some("正常"));
        assert_eq!(exam.exam_type.as_deref(), Some("闭卷"));
    }

    #[test]
    fn classroom_sort_passes_each_variant_through() {
        use classroom_domain::Sort;
        assert!(matches!(classroom_sort(ClassroomSort::Name), Sort::Name));
        assert!(matches!(
            classroom_sort(ClassroomSort::Availability),
            Sort::Availability
        ));
        assert!(matches!(
            classroom_sort(ClassroomSort::Consecutive),
            Sort::Consecutive
        ));
    }

    #[test]
    fn every_domain_error_code_keeps_its_own_failure_code() {
        use ginkgo_core::ErrorCode;
        let codes = [
            ErrorCode::InvalidRequest,
            ErrorCode::ChangedResponse,
            ErrorCode::UnsupportedContract,
            ErrorCode::SessionExpired,
            ErrorCode::ServiceUnavailable,
            ErrorCode::CaptchaRequired,
            ErrorCode::InvalidCredentials,
            ErrorCode::PreLoginTip,
            ErrorCode::AccessPolicyDenied,
            ErrorCode::RedirectLimit,
            ErrorCode::UnsupportedPortal,
            ErrorCode::CredentialStore,
            ErrorCode::BusinessRejected,
            ErrorCode::NetworkUnreachable,
            ErrorCode::ModuleAuthRequired,
        ];
        let mut seen = std::collections::HashSet::new();
        for code in &codes {
            let failure = FailureCode::from(code.clone());
            // Collapsing two domain codes onto one FailureCode silently drops a
            // distinction the UI copy depends on. `NetworkUnreachable` exists
            // because offline readers were told the school was down instead.
            assert!(
                seen.insert(std::mem::discriminant(&failure)),
                "{code:?} shares its FailureCode with an earlier code"
            );
        }
        assert_eq!(seen.len(), codes.len());
    }
}
