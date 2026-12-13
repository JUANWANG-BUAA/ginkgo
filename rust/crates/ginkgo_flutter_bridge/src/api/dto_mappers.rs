//! Shared pure domain-to-DTO mappers reused by both `api::live` and `api::mirror`.
use super::mirror::{
    CheckInCourse, CheckInQrResponse, CheckInResponse, CheckInStatus, ClassroomBuilding,
    ClassroomResponse, ClassroomRow, ClassroomSort, FailureCode, GradeCourse, GradeResponse,
    GradeSummary, HomeworkItem, HomeworkResponse, HomeworkStatus, LibraryArea, LibraryBooking,
    LibrarySeat, LibrarySlot, LibraryVenue, ScheduleCourse, ScheduleExam, ScheduleResponse,
    ScheduleTerm, ScheduleWeek, SectionState, TodayCourse, TodayResponse,
};
use ginkgo_core::{features::classroom as classroom_domain, AppError};

pub(crate) fn failure(error: &AppError) -> (Option<FailureCode>, Option<String>) {
    (Some(error.code.clone().into()), error.detail.clone())
}

pub(crate) fn classroom_sort(sort: ClassroomSort) -> classroom_domain::Sort {
    match sort {
        ClassroomSort::Name => classroom_domain::Sort::Name,
        ClassroomSort::Availability => classroom_domain::Sort::Availability,
        ClassroomSort::Consecutive => classroom_domain::Sort::Consecutive,
    }
}

pub(crate) fn classroom_response_from_filter(
    data: classroom_domain::FilterResult,
    fetched_at: Option<String>,
    from_cache: bool,
    error: Option<&AppError>,
) -> ClassroomResponse {
    let (failure, failure_detail) = error.map(failure).unwrap_or((None, None));
    ClassroomResponse {
        buildings: data
            .buildings
            .into_iter()
            .map(|(name, rooms)| ClassroomBuilding {
                name,
                rooms: rooms
                    .into_iter()
                    .map(|room| ClassroomRow {
                        section_states: room
                            .section_states()
                            .into_iter()
                            .map(|(number, available)| SectionState { number, available })
                            .collect(),
                        id: room.room.id,
                        name: room.room.name,
                        floor: room.room.floorid,
                        sections: room.sections,
                        longest_run: room.longest_run as i32,
                    })
                    .collect(),
            })
            .collect(),
        room_count: data.summary.room_count as i32,
        building_count: data.summary.building_count as i32,
        free_slot_count: data.summary.free_slot_count as i32,
        fetched_at,
        from_cache,
        failure,
        failure_detail,
    }
}

pub(crate) fn classroom_failure(error: &AppError) -> ClassroomResponse {
    let (failure, failure_detail) = failure(error);
    ClassroomResponse {
        buildings: vec![],
        room_count: 0,
        building_count: 0,
        free_slot_count: 0,
        fetched_at: None,
        from_cache: false,
        failure,
        failure_detail,
    }
}

pub(crate) fn schedule_term(term: ginkgo_core::features::schedule::Term) -> ScheduleTerm {
    ScheduleTerm {
        id: term.id,
        name: term.name,
        selected: term.selected,
    }
}

pub(crate) fn schedule_week(week: ginkgo_core::features::schedule::Week) -> ScheduleWeek {
    ScheduleWeek {
        number: week.number,
        start_date: week.start_date.to_string(),
        end_date: week.end_date.to_string(),
        current: week.current,
    }
}

pub(crate) fn schedule_course(
    course: ginkgo_core::features::schedule::CourseMeeting,
) -> ScheduleCourse {
    ScheduleCourse {
        id: course.id,
        name: course.name,
        day: course.day,
        start_section: course.start_section,
        end_section: course.end_section,
        start_time: course.start_time,
        end_time: course.end_time,
        place: course.place,
        teacher: course.teacher,
        color: course.color,
    }
}

pub(crate) fn schedule_exam(exam: ginkgo_core::features::schedule::Exam) -> ScheduleExam {
    ScheduleExam {
        id: exam.id,
        course_name: exam.course_name,
        course_no: exam.course_no,
        exam_time_description: exam.exam_time_description,
        exam_date: exam.exam_date,
        start_time: exam.start_time,
        end_time: exam.end_time,
        exam_place: exam.exam_place,
        exam_seat_no: exam.exam_seat_no,
        week: exam.week,
        exam_status: exam.exam_status,
        exam_type: exam.exam_type,
    }
}

pub(crate) fn schedule_failure(failure: FailureCode, detail: Option<String>) -> ScheduleResponse {
    ScheduleResponse {
        terms: vec![],
        weeks: vec![],
        term_id: String::new(),
        week_number: 0,
        courses: vec![],
        exams: vec![],
        fetched_at: None,
        failure: Some(failure),
        failure_detail: detail,
    }
}

pub(crate) fn grade_summary(summary: ginkgo_core::features::grades::GradeSummary) -> GradeSummary {
    GradeSummary {
        course_count: summary.course_count,
        credit_total: summary.credit_total,
        weighted_average: summary.weighted_average,
        grade_point_average: summary.grade_point_average,
    }
}

pub(crate) fn grade_course(course: ginkgo_core::features::grades::GradeCourse) -> GradeCourse {
    GradeCourse {
        id: course.id,
        name: course.name,
        code: course.code,
        credit: course.credit,
        score: course.score,
        score_value: course.score_value,
        score_type: course.score_type,
        course_type: course.course_type,
    }
}

pub(crate) fn grade_failure(failure: FailureCode, detail: Option<String>) -> GradeResponse {
    GradeResponse {
        term_id: String::new(),
        courses: vec![],
        summary: GradeSummary {
            course_count: 0,
            credit_total: 0.0,
            weighted_average: None,
            grade_point_average: None,
        },
        fetched_at: None,
        failure: Some(failure),
        failure_detail: detail,
    }
}

pub(crate) fn today_course(course: ginkgo_core::features::today::TodayCourse) -> TodayCourse {
    TodayCourse {
        name: course.name,
        place: course.place,
        time: course.time,
        short_name: course.short_name,
    }
}

pub(crate) fn today_failure(error: &AppError) -> TodayResponse {
    let (failure, failure_detail) = failure(error);
    TodayResponse {
        date: String::new(),
        courses: vec![],
        fetched_at: None,
        failure,
        failure_detail,
    }
}

pub(crate) fn homework_status(
    status: ginkgo_core::features::homework::HomeworkStatus,
) -> HomeworkStatus {
    match status {
        ginkgo_core::features::homework::HomeworkStatus::Pending => HomeworkStatus::Pending,
        ginkgo_core::features::homework::HomeworkStatus::Submitted => HomeworkStatus::Submitted,
        ginkgo_core::features::homework::HomeworkStatus::Unknown => HomeworkStatus::Unknown,
    }
}

pub(crate) fn homework_item(item: ginkgo_core::features::homework::HomeworkItem) -> HomeworkItem {
    HomeworkItem {
        course_role: item.course_role,
        id: item.id,
        course_id: item.course_id,
        course_name: item.course_name,
        teacher_name: item.teacher_name,
        title: item.title,
        published_at: item.published_at,
        due_at: item.due_at,
        status: homework_status(item.status),
        status_detail: item.status_detail,
        score: item.score,
    }
}

pub(crate) fn homework_failure(error: &AppError) -> HomeworkResponse {
    let (failure, failure_detail) = failure(error);
    HomeworkResponse {
        fetched_at: None,
        roles_complete: None,
        term_name: String::new(),
        term_code: String::new(),
        items: vec![],
        failure,
        failure_detail,
    }
}

pub(crate) fn checkin_course(
    course: ginkgo_core::features::checkin::CheckInCourse,
) -> CheckInCourse {
    CheckInCourse {
        id: course.id,
        course_id: course.course_id,
        course_num: course.course_num,
        course_name: course.course_name,
        begins_at: course.begins_at,
        ends_at: course.ends_at,
        status: match course.status {
            ginkgo_core::features::checkin::CheckInStatus::NotSigned => CheckInStatus::NotSigned,
            ginkgo_core::features::checkin::CheckInStatus::Signed => CheckInStatus::Signed,
            ginkgo_core::features::checkin::CheckInStatus::Unknown => CheckInStatus::Unknown,
        },
        teacher_name: course.teacher_name,
        classroom_name: course.classroom_name,
        merged_record_count: course.merged_record_count as i32,
        conflicting: course.conflicting,
        sign_in_allowed: Some(course.sign_in_allowed),
    }
}

pub(crate) fn checkin_failure(failure: FailureCode, detail: Option<String>) -> CheckInResponse {
    CheckInResponse {
        date: String::new(),
        courses: vec![],
        fetched_at: None,
        from_cache: false,
        stale: false,
        failure: Some(failure),
        failure_detail: detail,
    }
}

pub(crate) fn checkin_qr_response(
    ticket: ginkgo_core::features::checkin::CheckInQrTicket,
    demo: bool,
) -> CheckInQrResponse {
    CheckInQrResponse {
        course_id: ticket.course_id,
        fetched_at: Some(ticket.fetched_at),
        refresh_seconds: i32::from(ticket.refresh_seconds),
        matrix_size: i32::from(ticket.matrix_size),
        modules: ticket.modules,
        demo,
        failure: None,
        failure_detail: None,
    }
}

pub(crate) fn checkin_qr_failure(
    course_id: String,
    demo: bool,
    error: &AppError,
) -> CheckInQrResponse {
    let (failure, failure_detail) = failure(error);
    CheckInQrResponse {
        course_id,
        fetched_at: None,
        refresh_seconds: 0,
        matrix_size: 0,
        modules: vec![],
        demo,
        failure,
        failure_detail,
    }
}

pub(crate) fn library_venue(value: ginkgo_core::features::library::LibraryVenue) -> LibraryVenue {
    LibraryVenue {
        id: value.id,
        name: value.name,
        free: value.free,
        total: value.total,
    }
}

pub(crate) fn library_area(value: ginkgo_core::features::library::LibraryArea) -> LibraryArea {
    LibraryArea {
        id: value.id,
        name: value.name,
        free: value.free,
        total: value.total,
    }
}

pub(crate) fn library_slot(value: ginkgo_core::features::library::LibrarySlot) -> LibrarySlot {
    LibrarySlot {
        id: value.id,
        day: value.day,
        start: value.start,
        end: value.end,
    }
}

pub(crate) fn library_seat(value: ginkgo_core::features::library::LibrarySeat) -> LibrarySeat {
    LibrarySeat {
        id: value.id,
        name: value.name,
        status_name: value.status_name,
        available: value.available,
    }
}

pub(crate) fn library_booking(
    value: ginkgo_core::features::library::LibraryBooking,
) -> LibraryBooking {
    let actions = Some(ginkgo_core::features::library::current_actions(&value));
    LibraryBooking {
        actions,
        id: value.id,
        title: value.title,
        area_name: value.area_name,
        seat_number: value.seat_number,
        seat_id: value.seat_id,
        area_id: value.area_id,
        day: value.day,
        start_time: value.start_time,
        end_time: value.end_time,
        status_name: value.status_name,
    }
}
