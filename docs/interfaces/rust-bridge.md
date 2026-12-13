# 桥接（ginkgo_flutter_bridge）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
FFI DTO 与粗粒度命令；Dart 唯一可见的 Rust 面。

## 目录

- [dto_mappers](#dtomappers) (26)
- [academic](#academic) (5)
- [auth_challenge](#authchallenge) (5)
- [background_reminders](#backgroundreminders) (1)
- [bykc](#bykc) (6)
- [campus_info](#campusinfo) (6)
- [cgyy](#cgyy) (3)
- [checkin](#checkin) (3)
- [classroom](#classroom) (1)
- [evaluation](#evaluation) (1)
- [finance](#finance) (1)
- [graduate](#graduate) (4)
- [homework](#homework) (10)
- [learning](#learning) (15)
- [library](#library) (13)
- [library_loans](#libraryloans) (1)
- [mapping](#mapping) (15)
- [network_account](#networkaccount) (1)
- [public_catalog](#publiccatalog) (3)
- [runtime](#runtime) (32)
- [session](#session) (6)
- [snapshots](#snapshots) (2)
- [tasks](#tasks) (1)
- [updates](#updates) (1)
- [live](#live) (214)
- [academic](#academic) (7)
- [classroom](#classroom) (3)
- [library](#library) (1)
- [mirror](#mirror) (50)
- [reminder_planning](#reminderplanning) (8)
- [rules](#rules) (3)

## dto_mappers

- `pub(crate) fn failure(error: &AppError) -> (Option<FailureCode>, Option<String>) {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:11</sub>
- `pub(crate) fn classroom_sort(sort: ClassroomSort) -> classroom_domain::Sort {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:15</sub>
- `pub(crate) fn classroom_response_from_filter( data: classroom_domain::FilterResult, fetched_at: Option<String>, from_cache: bool, error: Option<&AppError>, ) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:23</sub>
- `pub(crate) fn classroom_failure(error: &AppError) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:63</sub>
- `pub(crate) fn schedule_term(term: ginkgo_core::features::schedule::Term) -> ScheduleTerm {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:77</sub>
- `pub(crate) fn schedule_week(week: ginkgo_core::features::schedule::Week) -> ScheduleWeek {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:85</sub>
- `pub(crate) fn schedule_course( course: ginkgo_core::features::schedule::CourseMeeting, ) -> ScheduleCourse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:94</sub>
- `pub(crate) fn schedule_exam(exam: ginkgo_core::features::schedule::Exam) -> ScheduleExam {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:111</sub>
- `pub(crate) fn schedule_failure(failure: FailureCode, detail: Option<String>) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:128</sub>
- `pub(crate) fn grade_summary(summary: ginkgo_core::features::grades::GradeSummary) -> GradeSummary {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:142</sub>
- `pub(crate) fn grade_course(course: ginkgo_core::features::grades::GradeCourse) -> GradeCourse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:151</sub>
- `pub(crate) fn grade_failure(failure: FailureCode, detail: Option<String>) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:164</sub>
- `pub(crate) fn today_course(course: ginkgo_core::features::today::TodayCourse) -> TodayCourse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:180</sub>
- `pub(crate) fn today_failure(error: &AppError) -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:189</sub>
- `pub(crate) fn homework_status( status: ginkgo_core::features::homework::HomeworkStatus, ) -> HomeworkStatus {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:200</sub>
- `pub(crate) fn homework_item(item: ginkgo_core::features::homework::HomeworkItem) -> HomeworkItem {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:210</sub>
- `pub(crate) fn homework_failure(error: &AppError) -> HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:226</sub>
- `pub(crate) fn checkin_course( course: ginkgo_core::features::checkin::CheckInCourse, ) -> CheckInCourse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:239</sub>
- `pub(crate) fn checkin_failure(failure: FailureCode, detail: Option<String>) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:262</sub>
- `pub(crate) fn checkin_qr_response( ticket: ginkgo_core::features::checkin::CheckInQrTicket, demo: bool, ) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:274</sub>
- `pub(crate) fn checkin_qr_failure( course_id: String, demo: bool, error: &AppError, ) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:290</sub>
- `pub(crate) fn library_venue(value: ginkgo_core::features::library::LibraryVenue) -> LibraryVenue {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:308</sub>
- `pub(crate) fn library_area(value: ginkgo_core::features::library::LibraryArea) -> LibraryArea {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:317</sub>
- `pub(crate) fn library_slot(value: ginkgo_core::features::library::LibrarySlot) -> LibrarySlot {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:326</sub>
- `pub(crate) fn library_seat(value: ginkgo_core::features::library::LibrarySeat) -> LibrarySeat {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:335</sub>
- `pub(crate) fn library_booking( value: ginkgo_core::features::library::LibraryBooking, ) -> LibraryBooking {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/dto_mappers.rs:344</sub>

## academic

- `pub(super) async fn load_schedule( term_id: Option<String>, week: Option<i32>, force_refresh: bool, ) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:6</sub>
- `pub(super) async fn load_today(force_refresh: bool) -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:32</sub>
- `pub(super) async fn load_checkin_today(force_refresh: bool) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:48</sub>
- `pub(super) async fn load_grade_terms() -> GradeTermsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:59</sub>
- `pub(super) async fn load_grades(term_code: Option<String>, force_refresh: bool) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:80</sub>

## auth_challenge

- `pub struct LoginChallengeResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/auth_challenge.rs:4</sub>
    - `challenge_id: Option<String>`  <sub>:5</sub>
    - `challenge_type: Option<String>`  <sub>:6</sub>
    - `text_supported: bool`  <sub>:7</sub>
    - `image: Vec<u8>`  <sub>:8</sub>
    - `failure: Option<FailureCode>`  <sub>:9</sub>
- `pub async fn load_login_challenge( expected_id: Option<String>, refresh: bool, ) -> LoginChallengeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/auth_challenge.rs:12</sub>
- `pub async fn load_gateway_challenge( expected_account: String, expected_id: Option<String>, refresh: bool, ) -> LoginChallengeResponse {…}` — Empty challenge fields with no failure mean there is no pending challenge.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/auth_challenge.rs:41</sub>
- `pub struct GatewayVerificationResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/auth_challenge.rs:77</sub>
    - `verified: bool`  <sub>:78</sub>
    - `failure: Option<FailureCode>`  <sub>:79</sub>
- `pub async fn resume_gateway_login( expected_account: String, expected_id: String, answer: String, ) -> GatewayVerificationResponse {…}` — One explicit answer, bound to the current challenge; never retried here.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/auth_challenge.rs:83</sub>

## background_reminders

- `pub(super) async fn read(owner: String, checkin: bool, homework: bool) -> BackgroundReminderRead {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/background_reminders.rs:37</sub>

## bykc

- `pub(super) async fn load_bykc(force_refresh: bool) -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:4</sub>
- `pub(super) fn load_demo_bykc() -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:15</sub>
- `pub(super) async fn load_bykc_chosen(force_refresh: bool) -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:23</sub>
- `pub(super) async fn load_bykc_statistics(force_refresh: bool) -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:28</sub>
- `pub(super) fn load_demo_bykc_chosen() -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:34</sub>
- `pub(super) fn load_demo_bykc_statistics() -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:38</sub>

## campus_info

- `pub(super) async fn load_notices(force_refresh: bool) -> NoticesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:4</sub>
- `pub(super) fn load_demo_notices() -> NoticesResponse {…}` — The demo campus data is the same typed value the native adapter produces,
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:35</sub>
- `pub(super) async fn load_career_events(month: String, force_refresh: bool) -> CareerEventsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:48</sub>
- `pub(super) async fn load_campus_activities( page: i32, force_refresh: bool, ) -> CampusActivitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:97</sub>
- `pub(super) async fn load_campus_card_balance() -> CampusCardBalanceResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:146</sub>
- `pub(super) fn load_demo_campus_card_balance() -> CampusCardBalanceResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:167</sub>

## cgyy

- `pub(super) async fn load_cgyy( kind: String, site_id: i64, date: String, force_refresh: bool, ) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:144</sub>
- `pub(super) async fn execute_cgyy(command: String) -> CgyyActionResultResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:229</sub>
- `pub(super) fn load_demo_cgyy(kind: String) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:253</sub>

## checkin

- `pub(super) async fn checkin_load_progress() -> CheckinLoadProgressResponse {…}` — Local observation only: never initialize the live runtime or credential vault.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:5</sub>
- `pub(super) async fn load_checkin_on_date(date: String, force_refresh: bool) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:32</sub>
- `pub(super) async fn prepare_checkin_qr( course_id: String, revalidate_course: bool, offset_ms: u32, ) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:43</sub>

## classroom

- `pub(super) async fn load_classrooms(scope: LiveScope, query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/classroom.rs:4</sub>

## evaluation

- `pub(super) async fn load( expected_account: String, force_refresh: bool, ) -> TeachingEvaluationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:4</sub>

## finance

- `pub(super) async fn load(expected_account: String) -> FinanceIncomeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/finance.rs:4</sub>

## graduate

- `pub(super) async fn load_graduate_part(report: bool, force_refresh: bool) -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:4</sub>
- `pub(super) fn load_demo_graduate_status() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:20</sub>
- `pub(super) fn load_demo_graduate() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:31</sub>
- `pub(super) async fn credit_map(expected: String, force: bool) -> GraduateCreditMapResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:84</sub>

## homework

- `pub(super) async fn load_homework(force_refresh: bool) -> crate::api::mirror::HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:6</sub>
- `pub(super) fn homework_response( result: Result<ginkgo_core::application::HomeworkOutcome, AppError>, ) -> crate::api::mirror::HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:19</sub>
- `pub(super) async fn load_homework_detail( assignment_id: String, force_refresh: bool, ) -> HomeworkDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:42</sub>
- `pub(super) async fn file_workspace(expected: String, id: String) -> HomeworkFileWorkspaceResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:143</sub>
- `pub(super) async fn upload_file( expected: String, id: String, name: String, bytes: Vec<u8>, ) -> HomeworkUploadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:162</sub>
- `pub(super) async fn submit_file( expected: String, handle: String, confirmed: bool, reconcile: bool, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:212</sub>
- `pub(super) async fn download_file( expected: String, id: String, attachment: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:241</sub>
- `pub(super) async fn configure_recovery(expected: String, root: String) -> HomeworkRecoveryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:265</sub>
- `pub(super) async fn pending_submissions( expected: String, assignment: Option<String>, ) -> HomeworkPendingResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:286</sub>
- `pub(super) async fn capabilities(expected: String, id: String) -> HomeworkCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:316</sub>

## learning

- `pub(super) async fn courses(expected: String, force: bool) -> LearningCoursesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:4</sub>
- `pub(super) async fn announcements( expected: String, course: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:26</sub>
- `pub(super) async fn resources( expected: String, course: String, folder: Option<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:53</sub>
- `pub(super) async fn assessments( expected: String, course: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:83</sub>
- `pub(super) async fn announcement_detail( expected: String, course: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:113</sub>
- `pub(super) async fn resource_download( expected: String, course: String, folder: Option<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:153</sub>
- `pub(super) async fn announcement_attachment( expected: String, course: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:170</sub>
- `pub(super) async fn columns( expected: String, course: String, force: bool, ) -> LearningColumnsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:186</sub>
- `pub(super) async fn capabilities(expected: String, course: String) -> LearningCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:220</sub>
- `pub(super) async fn announcements_in( expected: String, course: String, column: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:239</sub>
- `pub(super) async fn assessments_in( expected: String, course: String, column: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:267</sub>
- `pub(super) async fn detail_in( expected: String, course: String, column: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:298</sub>
- `pub(super) async fn attachment_in( expected: String, course: String, column: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:322</sub>
- `pub(super) async fn resources_at( expected: String, course: String, path: Vec<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:339</sub>
- `pub(super) async fn download_at( expected: String, course: String, path: Vec<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:360</sub>

## library

- `pub(super) async fn load_library_venues(force_refresh: bool) -> LibraryVenuesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:4</sub>
- `pub(super) async fn load_library_areas(library_id: String) -> LibraryAreasResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:36</sub>
- `pub(super) async fn load_library_slots(area_id: String) -> LibrarySlotsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:55</sub>
- `pub(super) async fn load_library_seats( area_id: String, slot_id: String, day: String, start: String, end: String, ) -> LibrarySeatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:74</sub>
- `pub(super) async fn load_library_bookings(force_refresh: bool) -> LibraryBookingsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:101</sub>
- `pub(super) async fn load_library_history(page: i32, force_refresh: bool) -> LibraryHistoryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:133</sub>
- `pub(super) fn load_demo_library_history(page: i32) -> LibraryHistoryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:178</sub>
- `pub(super) fn resolve_demo_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:208</sub>
- `pub(super) async fn resolve_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:218</sub>
- `pub(super) async fn load_library_stats(force_refresh: bool) -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:287</sub>
- `pub(super) fn load_demo_library_stats() -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:334</sub>
- `pub(super) async fn reserve_library_seat( area_id: String, seat_id: String, slot: crate::api::mirror::LibrarySlot, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:351</sub>
- `pub(super) async fn perform_library_action(booking_id: String, action: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:393</sub>

## library_loans

- `pub(super) async fn load_library_loans(expected: String, page: u32) -> LibraryLoansResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:4</sub>

## mapping

- `pub(super) fn mutation_response( outcome: ginkgo_core::features::mutation::MutationOutcome, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:5</sub>
- `pub(super) fn grade_response(outcome: GradeOutcome) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:21</sub>
- `pub(super) fn grade_failure(failure: FailureCode, detail: Option<String>) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:42</sub>
- `pub(super) fn checkin_response(outcome: CheckInOutcome) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:46</sub>
- `pub(super) fn checkin_failure(failure: FailureCode, detail: Option<String>) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:68</sub>
- `pub(super) fn today_response(outcome: TodayOutcome) -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:72</sub>
- `pub(super) fn schedule_response(outcome: ScheduleOutcome) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:92</sub>
- `pub(super) fn schedule_failure(failure: FailureCode, detail: Option<String>) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:131</sub>
- `pub(super) fn classroom_response(outcome: ClassroomOutcome) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:135</sub>
- `pub(super) fn classroom_sort(sort: ClassroomSort) -> classroom_domain::Sort {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:144</sub>
- `pub(super) fn outcome_response( service: &LiveService, outcome: SessionOutcome, remembered: bool, ) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:148</sub>
- `pub(super) fn status_response(status: SessionStatus) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:170</sub>
- `pub(super) fn failure_response(error: AppError) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:188</sub>
- `pub(super) fn signed_out() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:197</sub>
- `pub(super) fn failure(error: &AppError) -> (Option<FailureCode>, Option<String>) {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/mapping.rs:211</sub>

## network_account

- `pub(super) async fn load(expected_account: String) -> NetworkAccountResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:4</sub>

## public_catalog

- `pub(super) async fn load_library_books( query: String, page: i64, sort: String, descending: bool, ) -> BookPageResponse {…}` — Public OPAC search. Read-only, anonymous and bounded by the public service.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:5</sub>
- `pub(super) async fn load_shuttle_timetable() -> ShuttleTimetableResponse {…}` — Published shuttle timetable. Public page, no identity, no ticketing.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:53</sub>
- `pub(super) async fn load_library_holdings(bib_id: String) -> BookHoldingsResponse {…}` — Public holdings for one bib id. The nested JSON string is decoded in Rust.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:102</sub>

## runtime

- `pub(super) type LiveService = ginkgo_runtime::AppService;`
  <sub>type · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:4</sub>
- `pub(super) static SESSION_ACCESS: tokio::sync::RwLock<()> = tokio::sync::RwLock::const_new(());`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:8</sub>
- `pub(super) static CHECKIN_ACCESS: tokio::sync::RwLock<()> = tokio::sync::RwLock::const_new(());`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:13</sub>
- `pub(super) static LIBRARY_ACCESS: tokio::sync::RwLock<()> = tokio::sync::RwLock::const_new(());`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:14</sub>
- `pub(super) static CGYY_ACCESS: tokio::sync::RwLock<()> = tokio::sync::RwLock::const_new(());`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:15</sub>
- `pub(super) static SERVICE: OnceLock<LiveService> = OnceLock::new();`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:17</sub>
- `pub(super) static PUBLIC_SERVICE: OnceLock<ginkgo_runtime::PublicService> = OnceLock::new();`
  <sub>static · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:19</sub>
- `pub(super) enum ModuleAccess` — The business module a command belongs to.
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:33</sub>
- `pub(super) const GATE_BUDGET: std::time::Duration = std::time::Duration::from_secs(45);` — Budget for taking a concurrency gate.
  <sub>const · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:63</sub>
- `pub(super) async fn bounded_read<T>( future: impl std::future::Future<Output = Result<T, AppError>>, ) -> Result<T, AppError> {…}` — Total budget for a read including SSO redirects and fallback. Mutations
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:88</sub>
- `pub(super) async fn bounded_session<T>( future: impl std::future::Future<Output = Result<T, AppError>>, ) -> Result<T, AppError> {…}` — Budget for session commands (sign-in/restore). The CAS chain alone can
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:101</sub>
- `pub(super) async fn bounded_submit<T>(future: impl std::future::Future<Output = T>) -> Option<T> {…}` — Budget for a school write. A timed-out write is dropped, never retried:
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:113</sub>
- `pub(super) async fn with_session_read<T, F, Fut>(body: F) -> Result<T, AppError> where` — Take the session read gate and run a read under the read budget.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:124</sub>
- `pub(super) async fn with_session_read_in<T, F, Fut>( budget: std::time::Duration, body: F, ) -> Result<T, AppError>` — Same as [`with_session_read`] with an explicit work budget. A file upload
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:135</sub>
- `pub(super) async fn with_session_write<T, F, Fut>(body: F) -> Result<T, AppError> where` — Take the session write gate and run a session command under the session
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:152</sub>
- `pub(super) async fn try_coalesce( gate: &'static tokio::sync::Mutex<()>, ) -> Option<tokio::sync::MutexGuard<'static, ()>> {…}` — Coalesces fast concurrent startup reads within a short window so healthy
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:164</sub>
- `pub(super) async fn with_session_read_service<T, F, Fut>(body: F) -> Result<T, AppError> where` — Take the session read gate and run a read against the lazy native service,
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:174</sub>
- `pub(super) async fn with_public_read<T, F, Fut>(body: F) -> Result<T, AppError> where` — Run an anonymous public read against the lightweight `PublicService`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:188</sub>
- `pub(super) async fn with_session_submit<T, F, Fut>(body: F) -> SubmitOutcome<T> where` — Take the session read gate and run a submitted write under the submit
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:200</sub>
- `pub(super) async fn with_module_read_service<T, F, Fut>( module: ModuleAccess, body: F, ) -> Result<T, AppError>` — Take the session read gate and a module read gate, then run a read against
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:216</sub>
- `pub(super) async fn with_module_read<T, F, Fut>( module: ModuleAccess, body: F, ) -> Result<T, AppError>` — Take the session read gate and a module read gate, then run a read.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:232</sub>
- `pub(super) enum SubmitOutcome<T>` — Distinguishes a lock-wait timeout before the write was ever sent from a
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:249</sub>
- `pub(super) async fn with_module_submit<T, F, Fut>(module: ModuleAccess, body: F) -> SubmitOutcome<T> where` — Take the session read gate and a module write gate, then run a submitted
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:259</sub>
- `pub(super) fn service() -> Result<&'static LiveService, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:276</sub>
- `pub(super) fn public_service() -> Result<&'static ginkgo_runtime::PublicService, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:280</sub>
- `pub(super) fn route_preference(route: RouteChoice) -> ginkgo_core::application::RoutePreference {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:290</sub>
- `pub(super) fn sync_public_route(route: RouteChoice) {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:298</sub>
- `pub(super) fn clear_public_cache() {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:304</sub>
- `pub(super) fn bound_service(expected: &str) -> Result<&'static LiveService, AppError> {…}` — Validates an account-bound command against the live session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:315</sub>
- `pub(super) fn bound_existing_service(expected: &str) -> Result<&'static LiveService, AppError> {…}` — Same account binding check as [`bound_service`], but never creates a new
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:334</sub>
- `pub(super) fn split_result<T>(result: Result<T, AppError>) -> (Option<T>, Option<FailureCode>) {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:351</sub>
- `pub(super) fn split_outcome<T>( result: Result<ginkgo_core::application::DataOutcome<T>, AppError>, ) -> (Option<T>, Option<FailureCode>) {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/runtime.rs:358</sub>

## session

- `pub(super) async fn login( account: String, password: String, captcha: Option<String>, remember: bool, ) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:11</sub>
- `pub(super) async fn restore_session() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:38</sub>
- `pub(super) async fn sign_out() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:106</sub>
- `pub(super) async fn set_route(route: RouteChoice) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:143</sub>
- `pub(super) async fn clear_cache() -> bool {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:164</sub>
- `pub(super) fn verify_credential_storage(account: String, secret: String) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs:177</sub>

## snapshots

- `pub(super) async fn export_learning_snapshots(expected: String) -> LearningSnapshotResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:4</sub>
- `pub(super) async fn import_learning_snapshots( expected: String, bytes: Vec<u8>, ) -> SnapshotImportResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:22</sub>

## tasks

- `pub(super) async fn edit_tasks( root: String, demo: bool, action: String, id: Option<String>, title: Option<String>, due: Option<String>, completed: Option<bool>, ) -> LocalTasksResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/tasks.rs:4</sub>

## updates

- `pub(super) async fn check_android_update(current: String) -> UpdateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:4</sub>

## live

- `pub enum RouteChoice`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:26</sub>
- `pub enum SessionState`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:33</sub>
- `pub struct SessionResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:39</sub>
    - `state: SessionState`  <sub>:40</sub>
    - `account: Option<String>`  <sub>:41</sub>
    - `name: Option<String>`  <sub>:42</sub>
    - `captcha_id: Option<String>`  <sub>:43</sub>
    - `captcha_image_url: Option<String>`  <sub>:44</sub>
    - `remembered: bool`  <sub>:45</sub>
    - `route: Option<RouteChoice>`  <sub>:46</sub>
    - `failure: Option<FailureCode>`  <sub>:47</sub>
    - `failure_detail: Option<String>`  <sub>:48</sub>
- `pub struct LiveScope`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:51</sub>
    - `campus: i32`  <sub>:52</sub>
    - `date: String`  <sub>:53</sub>
    - `force_refresh: bool`  <sub>:54</sub>
- `pub async fn login( account: String, password: String, captcha: Option<String>, remember: bool, ) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:57</sub>
- `pub async fn restore_session() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:66</sub>
- `pub struct SavedCredentialResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:70</sub>
    - `account: Option<String>`  <sub>:71</sub>
    - `password: Option<String>`  <sub>:72</sub>
    - `failure: Option<FailureCode>`  <sub>:73</sub>
- `pub async fn load_saved_credential() -> SavedCredentialResponse {…}` — Reads the single saved credential from the platform secure vault on a
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:79</sub>
- `pub async fn last_verified_route() -> Option<RouteChoice> {…}` — Local observation only: never initialize a client or probe the school.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:110</sub>
- `pub async fn switch_verified_route( expected_account: String, route: RouteChoice, ) -> Option<FailureCode> {…}` — Explicit workspace action. Unlike login setup, never discards a valid session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:120</sub>
- `pub struct BackgroundReminderRead`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:135</sub>
    - `account: Option<String>`  <sub>:136</sub>
    - `checkin: Option<CheckInResponse>`  <sub>:137</sub>
    - `homework: Option<super::mirror::HomeworkResponse>`  <sub>:138</sub>
    - `failure: Option<FailureCode>`  <sub>:139</sub>
- `pub async fn read_background_reminders( owner: String, checkin: bool, homework: bool, ) -> BackgroundReminderRead {…}` — Cookie-only reads; never calls the interactive/saved-password restore API.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:143</sub>
- `pub async fn sign_out() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:151</sub>
- `pub async fn set_route(route: RouteChoice) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:157</sub>
- `pub async fn clear_cache() -> bool {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:165</sub>
- `pub async fn load_classrooms(scope: LiveScope, query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:173</sub>
- `pub async fn load_schedule( term_id: Option<String>, week: Option<i32>, force_refresh: bool, ) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:177</sub>
- `pub async fn load_today(force_refresh: bool) -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:185</sub>
- `pub async fn load_checkin_today(force_refresh: bool) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:189</sub>
- `pub struct CheckinLoadProgressDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:193</sub>
    - `phase: String`  <sub>:194</sub>
    - `elapsed_ms: Option<i64>`  <sub>:195</sub>
- `pub struct CheckinLoadProgressResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:198</sub>
    - `data: Option<CheckinLoadProgressDto>`  <sub>:199</sub>
    - `failure: Option<FailureCode>`  <sub>:200</sub>
- `pub async fn checkin_load_progress() -> CheckinLoadProgressResponse {…}` — Observe the current read without issuing any school request.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:204</sub>
- `pub async fn load_checkin_on_date(date: String, force_refresh: bool) -> CheckInResponse {…}` — Historical day in Asia/Shanghai, yyyy-MM-dd; no sign-in submission.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:209</sub>
- `pub struct GradeTermsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:213</sub>
    - `terms: Vec<ScheduleTerm>`  <sub>:214</sub>
    - `failure: Option<FailureCode>`  <sub>:215</sub>
    - `failure_detail: Option<String>`  <sub>:216</sub>
- `pub async fn load_grade_terms() -> GradeTermsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:219</sub>
- `pub async fn load_grades(term_code: Option<String>, force_refresh: bool) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:223</sub>
- `pub fn verify_credential_storage(account: String, secret: String) -> bool {…}` — Device-acceptance diagnostic: write, read and delete one synthetic secret.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:229</sub>
- `pub async fn load_library_venues(force_refresh: bool) -> LibraryVenuesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:233</sub>
- `pub async fn load_library_areas(library_id: String) -> LibraryAreasResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:237</sub>
- `pub async fn load_library_slots(area_id: String) -> LibrarySlotsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:241</sub>
- `pub async fn load_library_seats( area_id: String, slot_id: String, day: String, start: String, end: String, ) -> LibrarySeatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:245</sub>
- `pub async fn load_library_bookings(force_refresh: bool) -> LibraryBookingsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:255</sub>
- `pub struct LibraryHistoryResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:259</sub>
    - `bookings: Vec<super::mirror::LibraryBooking>`  <sub>:260</sub>
    - `page: i32`  <sub>:261</sub>
    - `page_size: i32`  <sub>:262</sub>
    - `total: Option<i32>`  <sub>:263</sub>
    - `has_next: bool`  <sub>:264</sub>
    - `fetched_at: Option<String>`  <sub>:265</sub>
    - `from_cache: bool`  <sub>:266</sub>
    - `stale: bool`  <sub>:267</sub>
    - `failure: Option<FailureCode>`  <sub>:268</sub>
    - `failure_detail: Option<String>`  <sub>:269</sub>
- `pub async fn load_library_history(page: i32, force_refresh: bool) -> LibraryHistoryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:272</sub>
- `pub fn load_demo_library_history(page: i32) -> LibraryHistoryResponse {…}` — Synthetic page runs the same domain parser as live history.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:277</sub>
- `pub enum LibraryQrKind`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:282</sub>
- `pub struct LibraryQrResolutionResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:288</sub>
    - `kind: LibraryQrKind`  <sub>:289</sub>
    - `isbn: Option<String>`  <sub>:290</sub>
    - `area_id: Option<String>`  <sub>:291</sub>
    - `area_name: Option<String>`  <sub>:292</sub>
    - `seat_id: Option<String>`  <sub>:293</sub>
    - `seat: Option<super::mirror::LibrarySeat>`  <sub>:294</sub>
    - `slots: Vec<super::mirror::LibrarySlot>`  <sub>:295</sub>
    - `default_slot_id: Option<String>`  <sub>:296</sub>
    - `matched_booking: Option<super::mirror::LibraryBooking>`  <sub>:297</sub>
    - `active_bookings: Vec<super::mirror::LibraryBooking>`  <sub>:298</sub>
    - `message: String`  <sub>:299</sub>
    - `failure: Option<FailureCode>`  <sub>:300</sub>
    - `failure_detail: Option<String>`  <sub>:301</sub>
- `pub async fn resolve_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:304</sub>
- `pub fn resolve_demo_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:308</sub>
- `pub async fn load_homework(force_refresh: bool) -> super::mirror::HomeworkResponse {…}` — Real SPOC list, API.md §7.1. Demo remains an explicit separate command.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:313</sub>
- `pub struct HomeworkDetailResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:317</sub>
    - `source_url: Option<String>`  <sub>:318</sub>
    - `content: Option<String>`  <sub>:319</sub>
    - `published_at: Option<String>`  <sub>:320</sub>
    - `due_at: Option<String>`  <sub>:321</sub>
    - `score: Option<String>`  <sub>:322</sub>
    - `status: String`  <sub>:323</sub>
    - `submitted_at: Option<String>`  <sub>:324</sub>
    - `stale: bool`  <sub>:325</sub>
    - `failure: Option<FailureCode>`  <sub>:326</sub>
- `pub async fn load_homework_detail( assignment_id: String, force_refresh: bool, ) -> HomeworkDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:329</sub>
- `pub struct BykcSemesterDto` — Sanitized domain JSON, never raw upstream data, credentials or tokens.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:337</sub>
    - `id: String`  <sub>:338</sub>
    - `name: String`  <sub>:339</sub>
    - `start: Option<String>`  <sub>:340</sub>
    - `end: Option<String>`  <sub>:341</sub>
- `pub struct BykcCourseDetailsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:344</sub>
    - `start: Option<String>`  <sub>:345</sub>
    - `end: Option<String>`  <sub>:346</sub>
    - `select_start: Option<String>`  <sub>:347</sub>
    - `select_end: Option<String>`  <sub>:348</sub>
    - `cancel_end: Option<String>`  <sub>:349</sub>
    - `capacity: Option<i64>`  <sub>:350</sub>
    - `enrolled: Option<i64>`  <sub>:351</sub>
    - `campuses: Vec<String>`  <sub>:352</sub>
    - `summary: Option<String>`  <sub>:353</sub>
    - `summary_images: Vec<String>`  <sub>:354</sub>
    - `selected: Option<bool>`  <sub>:355</sub>
    - `has_sign_config: Option<bool>`  <sub>:356</sub>
- `pub struct BykcCourseDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:359</sub>
    - `id: i64`  <sub>:360</sub>
    - `name: String`  <sub>:361</sub>
    - `teacher: Option<String>`  <sub>:362</sub>
    - `position: Option<String>`  <sub>:363</sub>
    - `category: Option<String>`  <sub>:364</sub>
    - `subcategory: Option<String>`  <sub>:365</sub>
    - `details: Option<BykcCourseDetailsDto>`  <sub>:366</sub>
- `pub struct BykcCatalogDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:369</sub>
    - `terms: Vec<BykcSemesterDto>`  <sub>:370</sub>
    - `courses: Vec<BykcCourseDto>`  <sub>:371</sub>
    - `current_term: Option<BykcSemesterDto>` — Chosen by the shared Beijing semester policy, not by the device clock.  <sub>:373</sub>
- `pub struct BykcChosenRecordDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:376</sub>
    - `id: i64`  <sub>:377</sub>
    - `course: BykcCourseDto`  <sub>:378</sub>
    - `selected_at: Option<String>`  <sub>:379</sub>
    - `checkin: Option<i64>`  <sub>:380</sub>
    - `passed: Option<i64>`  <sub>:381</sub>
    - `score: Option<i64>`  <sub>:382</sub>
- `pub struct BykcChosenCoursesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:385</sub>
    - `term: Option<BykcSemesterDto>`  <sub>:386</sub>
    - `courses: Option<Vec<BykcChosenRecordDto>>` — `None` means no valid semester range was available, not zero selections.  <sub>:388</sub>
- `pub struct BykcStatisticsEntryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:391</sub>
    - `category: String`  <sub>:392</sub>
    - `subcategory: String`  <sub>:393</sub>
    - `required: i64`  <sub>:394</sub>
    - `completed: i64`  <sub>:395</sub>
- `pub struct BykcStatisticsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:398</sub>
    - `valid_course_count: Option<i64>`  <sub>:399</sub>
    - `entries: Vec<BykcStatisticsEntryDto>`  <sub>:400</sub>
- `pub struct BykcCatalogResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:403</sub>
    - `data: Option<BykcCatalogDto>`  <sub>:404</sub>
    - `failure: Option<FailureCode>`  <sub>:405</sub>
- `pub struct BykcChosenResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:408</sub>
    - `data: Option<BykcChosenCoursesDto>`  <sub>:409</sub>
    - `failure: Option<FailureCode>`  <sub>:410</sub>
- `pub struct BykcStatisticsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:413</sub>
    - `data: Option<BykcStatisticsDto>`  <sub>:414</sub>
    - `failure: Option<FailureCode>`  <sub>:415</sub>
- `pub async fn load_bykc(force_refresh: bool) -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:418</sub>
- `pub fn load_demo_bykc() -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:422</sub>
- `pub async fn load_bykc_chosen(force_refresh: bool) -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:426</sub>
- `pub async fn load_bykc_statistics(force_refresh: bool) -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:430</sub>
- `pub fn load_demo_bykc_chosen() -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:434</sub>
- `pub fn load_demo_bykc_statistics() -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:438</sub>
- `pub struct GraduateRowDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:442</sub>
    - `title: String`  <sub>:443</sub>
    - `detail: String`  <sub>:444</sub>
    - `is_course: bool` — Explicitly distinguishes a course with an unknown result from metadata.  <sub>:446</sub>
    - `completed: Option<bool>`  <sub>:447</sub>
    - `credit: Option<f64>`  <sub>:448</sub>
    - `semester: Option<String>`  <sub>:449</sub>
- `pub struct GraduateProgressDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:452</sub>
    - `required: Option<f64>`  <sub>:453</sub>
    - `earned: Option<f64>`  <sub>:454</sub>
    - `pending: Option<f64>`  <sub>:455</sub>
- `pub struct GraduateSectionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:458</sub>
    - `title: String`  <sub>:459</sub>
    - `rows: Vec<GraduateRowDto>`  <sub>:460</sub>
    - `progress: Option<GraduateProgressDto>`  <sub>:461</sub>
- `pub struct AcademicDataDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:464</sub>
    - `sections: Vec<GraduateSectionDto>`  <sub>:465</sub>
    - `notice: Option<String>`  <sub>:466</sub>
- `pub struct GraduateResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:469</sub>
    - `data: Option<AcademicDataDto>`  <sub>:470</sub>
    - `failure: Option<FailureCode>`  <sub>:471</sub>
- `pub async fn load_graduate_part(report: bool, force_refresh: bool) -> GraduateResponse {…}` — Independently cached sections, allowing Flutter to render the first response
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:476</sub>
- `pub fn load_demo_graduate_status() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:480</sub>
- `pub fn load_demo_graduate() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:484</sub>
- `pub struct LocalTaskDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:488</sub>
    - `id: String`  <sub>:489</sub>
    - `title: String`  <sub>:490</sub>
    - `due: String` — Empty means no deadline; a calendar date stays a date.  <sub>:492</sub>
    - `completed: bool`  <sub>:493</sub>
    - `source_assignment_id: Option<String>` — Set only for a historical record linked to a school assignment.  <sub>:495</sub>
- `pub struct LocalTasksResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:498</sub>
    - `data: Option<Vec<LocalTaskDto>>`  <sub>:499</sub>
    - `failure: Option<FailureCode>`  <sub>:500</sub>
- `pub async fn edit_tasks( root: String, demo: bool, action: String, id: Option<String>, title: Option<String>, due: Option<String>, completed: Option<bool>, ) -> LocalTasksResponse {…}` — Local CRUD only. Account identity comes from Rust, never a Dart-supplied identifier.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:504</sub>
- `pub struct NoticeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:516</sub>
    - `title: String`  <sub>:517</sub>
    - `summary: String`  <sub>:518</sub>
    - `published_at: String`  <sub>:519</sub>
    - `url: String`  <sub>:520</sub>
- `pub struct NoticesResponse` — A failure may accompany data only when it is a previous successful snapshot.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:524</sub>
    - `data: Option<Vec<NoticeDto>>`  <sub>:525</sub>
    - `failure: Option<FailureCode>`  <sub>:526</sub>
- `pub async fn load_notices(force_refresh: bool) -> NoticesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:529</sub>
- `pub struct CampusCardBalanceResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:533</sub>
    - `balance_minor: Option<i64>`  <sub>:534</sub>
    - `fetched_at: Option<String>`  <sub>:535</sub>
    - `failure: Option<FailureCode>`  <sub>:536</sub>
    - `failure_detail: Option<String>`  <sub>:537</sub>
- `pub async fn load_campus_card_balance() -> CampusCardBalanceResponse {…}` — Explicit, user-triggered campus-card balance read. No disk cache or bank data.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:541</sub>
- `pub fn load_demo_campus_card_balance() -> CampusCardBalanceResponse {…}` — Synthetic balance for the isolated demo workspace.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:546</sub>
- `pub fn load_demo_notices() -> NoticesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:550</sub>
- `pub async fn load_career_events(month: String, force_refresh: bool) -> CareerEventsResponse {…}` — Public career-calendar events for a school month (YYYY-MM). Read-only.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:555</sub>
- `pub struct CareerEventDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:559</sub>
    - `id: String`  <sub>:560</sub>
    - `title: String`  <sub>:561</sub>
    - `campus: String`  <sub>:562</sub>
    - `place: String`  <sub>:563</sub>
    - `begins_at: String`  <sub>:564</sub>
    - `ends_at: String`  <sub>:565</sub>
    - `fair_type: String`  <sub>:566</sub>
    - `status: String`  <sub>:567</sub>
    - `url: String`  <sub>:568</sub>
- `pub struct CareerEventsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:571</sub>
    - `month: String`  <sub>:572</sub>
    - `events: Vec<CareerEventDto>`  <sub>:573</sub>
    - `fetched_at: String`  <sub>:574</sub>
- `pub struct CareerEventsResponse` — A failure may accompany data only when it is a previous successful snapshot.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:578</sub>
    - `data: Option<CareerEventsDto>`  <sub>:579</sub>
    - `failure: Option<FailureCode>`  <sub>:580</sub>
- `pub struct CampusActivityDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:583</sub>
    - `id: String`  <sub>:584</sub>
    - `title: String`  <sub>:585</sub>
    - `category: String`  <sub>:586</sub>
    - `published_at: String`  <sub>:587</sub>
    - `activity_time: String`  <sub>:588</sub>
    - `place: String`  <sub>:589</sub>
    - `url: String`  <sub>:590</sub>
- `pub struct CampusActivitiesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:593</sub>
    - `page: i32`  <sub>:594</sub>
    - `activities: Vec<CampusActivityDto>`  <sub>:595</sub>
    - `fetched_at: String`  <sub>:596</sub>
- `pub struct CampusActivitiesResponse` — Published and displayed dates stay separate fields; neither is a deadline.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:600</sub>
    - `data: Option<CampusActivitiesDto>`  <sub>:601</sub>
    - `failure: Option<FailureCode>`  <sub>:602</sub>
- `pub async fn load_campus_activities(page: i32, force_refresh: bool) -> CampusActivitiesResponse {…}` — Public campus cultural activities (page 1-based). Read-only.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:606</sub>
- `pub struct CgyySiteDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:610</sub>
    - `id: i64`  <sub>:611</sub>
    - `name: String`  <sub>:612</sub>
    - `venue: String`  <sub>:613</sub>
    - `campus: String`  <sub>:614</sub>
    - `seats: Option<i64>`  <sub>:615</sub>
    - `open_start: String`  <sub>:616</sub>
    - `open_end: String`  <sub>:617</sub>
- `pub struct CgyySlotDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:620</sub>
    - `time: String`  <sub>:621</sub>
    - `status: String`  <sub>:622</sub>
- `pub struct CgyySpaceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:625</sub>
    - `name: String`  <sub>:626</sub>
    - `slots: Vec<CgyySlotDto>`  <sub>:627</sub>
- `pub struct CgyyDayDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:630</sub>
    - `site_id: i64`  <sub>:631</sub>
    - `date: String`  <sub>:632</sub>
    - `dates: Vec<String>`  <sub>:633</sub>
    - `spaces: Vec<CgyySpaceDto>`  <sub>:634</sub>
- `pub struct CgyyOrderDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:637</sub>
    - `order_status: Option<i64>`  <sub>:638</sub>
    - `check_status: Option<i64>`  <sub>:639</sub>
    - `can_cancel: bool`  <sub>:640</sub>
    - `id: i64`  <sub>:641</sub>
    - `place: String`  <sub>:642</sub>
    - `date: String`  <sub>:643</sub>
    - `time: String`  <sub>:644</sub>
    - `status: String`  <sub>:645</sub>
- `pub struct CgyyLockCodeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:648</sub>
    - `qr_code: Option<String>`  <sub>:649</sub>
    - `due_date: Option<String>`  <sub>:650</sub>
    - `trade_no: Option<String>`  <sub>:651</sub>
    - `venue_name: Option<String>`  <sub>:652</sub>
    - `site_name: Option<String>`  <sub>:653</sub>
    - `space_name: Option<String>`  <sub>:654</sub>
    - `order_name: Option<String>`  <sub>:655</sub>
    - `reservation_date: Option<String>`  <sub>:656</sub>
    - `reservation_date_detail: Option<String>`  <sub>:657</sub>
    - `reservation_start_date: Option<String>`  <sub>:658</sub>
    - `reservation_end_date: Option<String>`  <sub>:659</sub>
- `pub struct CgyyLoadResponse` — Exactly one shape field is `Some`; the rest stay `None` so Dart can switch
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:664</sub>
    - `venues: Option<Vec<CgyySiteDto>>`  <sub>:665</sub>
    - `day: Option<CgyyDayDto>`  <sub>:666</sub>
    - `orders: Option<Vec<CgyyOrderDto>>`  <sub>:667</sub>
    - `order: Option<CgyyOrderDto>`  <sub>:668</sub>
    - `lock_code: Option<CgyyLockCodeDto>`  <sub>:669</sub>
    - `failure: Option<FailureCode>`  <sub>:670</sub>
- `pub struct CgyyBookingChoiceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:673</sub>
    - `space_id: i64`  <sub>:674</sub>
    - `space_name: String`  <sub>:675</sub>
    - `time_id: i64`  <sub>:676</sub>
    - `time: String`  <sub>:677</sub>
- `pub struct CgyyPurposeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:680</sub>
    - `id: i64`  <sub>:681</sub>
    - `name: String`  <sub>:682</sub>
- `pub struct CgyyBookingOptionsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:685</sub>
    - `choices: Vec<CgyyBookingChoiceDto>`  <sub>:686</sub>
    - `purposes: Vec<CgyyPurposeDto>`  <sub>:687</sub>
    - `uses_fallback_purposes: bool`  <sub>:688</sub>
- `pub struct CgyyChallengeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:691</sub>
    - `id: String`  <sub>:692</sub>
    - `background: String`  <sub>:693</sub>
    - `jigsaw: String`  <sub>:694</sub>
- `pub struct CgyyReviewDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:697</sub>
    - `id: String`  <sub>:698</sub>
    - `orders: Vec<CgyyOrderDto>`  <sub>:699</sub>
- `pub struct CgyyActionResultDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:702</sub>
    - `state: String`  <sub>:703</sub>
    - `message: String`  <sub>:704</sub>
    - `options: Option<CgyyBookingOptionsDto>`  <sub>:705</sub>
    - `challenge: Option<CgyyChallengeDto>`  <sub>:706</sub>
    - `review: Option<CgyyReviewDto>`  <sub>:707</sub>
- `pub struct CgyyActionResultResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:710</sub>
    - `data: Option<CgyyActionResultDto>`  <sub>:711</sub>
    - `failure: Option<FailureCode>`  <sub>:712</sub>
- `pub async fn load_cgyy( kind: String, site_id: i64, date: String, force_refresh: bool, ) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:715</sub>
- `pub async fn execute_cgyy(command: String) -> CgyyActionResultResponse {…}` — User-confirmed CGYY commands; payload contains no upstream credentials.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:725</sub>
- `pub fn load_demo_cgyy(kind: String) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:729</sub>
- `pub struct BookHitDto` — Public OPAC search (read-only, anonymous). Payload is the projected page.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:734</sub>
    - `bib_id: String`  <sub>:735</sub>
    - `title: String`  <sub>:736</sub>
    - `author: String`  <sub>:737</sub>
    - `publisher: String`  <sub>:738</sub>
    - `year: String`  <sub>:739</sub>
    - `callno: String`  <sub>:740</sub>
    - `isbn: String`  <sub>:741</sub>
    - `items_available: Option<i64>` — Reported copy availability, or `None` when the source stays silent.  <sub>:743</sub>
    - `item_count: Option<i64>`  <sub>:744</sub>
- `pub struct BookPageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:747</sub>
    - `page: i64`  <sub>:748</sub>
    - `page_size: i64`  <sub>:749</sub>
    - `total: i64`  <sub>:750</sub>
    - `actual_total: i64`  <sub>:751</sub>
    - `items: Vec<BookHitDto>`  <sub>:752</sub>
    - `has_more: bool` — True when the school reported more matches than this page returned.  <sub>:754</sub>
- `pub struct BookPageResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:757</sub>
    - `data: Option<BookPageDto>`  <sub>:758</sub>
    - `failure: Option<FailureCode>`  <sub>:759</sub>
- `pub async fn load_library_books( query: String, page: i64, sort: String, descending: bool, ) -> BookPageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:762</sub>
- `pub struct ShuttleRunDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:771</sub>
    - `index: String`  <sub>:772</sub>
    - `time: String`  <sub>:773</sub>
    - `capacity: String`  <sub>:774</sub>
- `pub struct ShuttleSectionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:777</sub>
    - `label: String`  <sub>:778</sub>
    - `left: Vec<ShuttleRunDto>`  <sub>:779</sub>
    - `right: Vec<ShuttleRunDto>`  <sub>:780</sub>
- `pub struct ShuttleTableDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:783</sub>
    - `left: String`  <sub>:784</sub>
    - `right: String`  <sub>:785</sub>
    - `sections: Vec<ShuttleSectionDto>`  <sub>:786</sub>
- `pub struct ShuttleTimetableDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:789</sub>
    - `tables: Vec<ShuttleTableDto>`  <sub>:790</sub>
    - `source: String`  <sub>:791</sub>
    - `live_source: String`  <sub>:792</sub>
- `pub struct ShuttleTimetableResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:795</sub>
    - `data: Option<ShuttleTimetableDto>`  <sub>:796</sub>
    - `failure: Option<FailureCode>`  <sub>:797</sub>
- `pub async fn load_shuttle_timetable() -> ShuttleTimetableResponse {…}` — Published shuttle timetable (official page). Read-only, no ticketing.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:801</sub>
- `pub struct BookHoldingDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:805</sub>
    - `call_no: String`  <sub>:806</sub>
    - `bar_code: String`  <sub>:807</sub>
    - `library: String`  <sub>:808</sub>
    - `location: String`  <sub>:809</sub>
    - `status: String` — The school's own status text; never a local available/unavailable flag.  <sub>:811</sub>
- `pub struct BookHoldingsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:814</sub>
    - `data: Option<Vec<BookHoldingDto>>`  <sub>:815</sub>
    - `failure: Option<FailureCode>`  <sub>:816</sub>
- `pub async fn load_library_holdings(bib_id: String) -> BookHoldingsResponse {…}` — Public holdings for one bib id; the nested JSON string never crosses the bridge.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:820</sub>
- `pub struct LearningSnapshotResponse` — Transient archive bytes. Hosts must use explicitly opted-in encrypted storage.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:825</sub>
    - `bytes: Option<Vec<u8>>`  <sub>:826</sub>
    - `failure: Option<FailureCode>`  <sub>:827</sub>
- `pub async fn export_learning_snapshots(expected_account: String) -> LearningSnapshotResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:829</sub>
- `pub async fn import_learning_snapshots( expected_account: String, bytes: Vec<u8>, ) -> SnapshotImportResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:832</sub>
- `pub fn library_loans_portal_url() -> String {…}` — Public website metadata only. Does not initialize an authenticated session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:841</sub>
- `pub fn student_service_url(id: String) -> Option<String> {…}` — Public destination metadata; does not initialize an authenticated session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:847</sub>
- `pub struct LibraryLoanDto` — Explicit private read, scoped to the caller's account. No disk cache or writes.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:852</sub>
    - `id: String`  <sub>:853</sub>
    - `title: Option<String>`  <sub>:854</sub>
    - `author: Option<String>`  <sub>:855</sub>
    - `call_number: Option<String>`  <sub>:856</sub>
    - `borrowed_at: Option<String>`  <sub>:857</sub>
    - `due_at: Option<String>`  <sub>:858</sub>
- `pub struct LibraryLoanPageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:861</sub>
    - `items: Vec<LibraryLoanDto>`  <sub>:862</sub>
    - `page: u32`  <sub>:863</sub>
    - `total: u32`  <sub>:864</sub>
    - `has_more: bool`  <sub>:865</sub>
- `pub struct LibraryLoansResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:868</sub>
    - `data: Option<LibraryLoanPageDto>`  <sub>:869</sub>
    - `failure: Option<FailureCode>`  <sub>:870</sub>
- `pub async fn load_library_loans(expected_account: String, page: u32) -> LibraryLoansResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:873</sub>
- `pub struct CountPairDto` — Public counts only. No school identity or library token is serialized.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:878</sub>
    - `available: i32`  <sub>:879</sub>
    - `total: i32`  <sub>:880</sub>
- `pub struct ReadingRoomDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:883</sub>
    - `name: String`  <sub>:884</sub>
    - `people: i32`  <sub>:885</sub>
- `pub struct LibraryCampusStatsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:888</sub>
    - `id: String`  <sub>:889</sub>
    - `name: String`  <sub>:890</sub>
    - `people: i32`  <sub>:891</sub>
    - `reading_rooms: Vec<ReadingRoomDto>`  <sub>:892</sub>
    - `seats: Option<CountPairDto>` — Absent means the school did not publish that resource, not zero.  <sub>:894</sub>
    - `study_rooms: Option<CountPairDto>`  <sub>:895</sub>
    - `lockers: Option<CountPairDto>`  <sub>:896</sub>
- `pub struct LibraryStatsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:899</sub>
    - `campuses: Vec<LibraryCampusStatsDto>`  <sub>:900</sub>
    - `fetched_at: Option<String>`  <sub>:901</sub>
    - `from_cache: bool`  <sub>:902</sub>
- `pub struct LibraryStatsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:905</sub>
    - `data: Option<LibraryStatsDto>`  <sub>:906</sub>
    - `failure: Option<FailureCode>`  <sub>:907</sub>
- `pub async fn load_library_stats(force_refresh: bool) -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:910</sub>
- `pub fn load_demo_library_stats() -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:913</sub>
- `pub struct AndroidDownloadDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:917</sub>
    - `version: String`  <sub>:918</sub>
    - `name: String`  <sub>:919</sub>
    - `url: String`  <sub>:920</sub>
    - `api_url: String`  <sub>:921</sub>
    - `size: i64` — Upstream only ever publishes a verified asset inside  <sub>:924</sub>
    - `sha256: String`  <sub>:925</sub>
- `pub struct UpdateSummaryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:928</sub>
    - `current: String`  <sub>:929</sub>
    - `latest: Option<String>`  <sub>:930</sub>
    - `available: bool`  <sub>:931</sub>
    - `page_url: Option<String>`  <sub>:932</sub>
    - `notes: Option<String>`  <sub>:933</sub>
    - `apk_available: bool`  <sub>:934</sub>
    - `download: Option<AndroidDownloadDto>`  <sub>:935</sub>
- `pub struct UpdateResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:938</sub>
    - `data: Option<UpdateSummaryDto>`  <sub>:939</sub>
    - `failure: Option<FailureCode>`  <sub>:940</sub>
- `pub async fn check_android_update(current: String) -> UpdateResponse {…}` — Deliberately independent from login, school routes and account caches.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:944</sub>
- `pub struct MutationResponse` — User-confirmed write. Never retries the mutation and never exposes raw upstream text.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:949</sub>
    - `state: String`  <sub>:950</sub>
    - `message: String`  <sub>:951</sub>
- `pub async fn prepare_checkin_qr( course_id: String, revalidate_course: bool, offset_ms: u32, ) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:954</sub>
- `pub async fn reserve_library_seat( area_id: String, seat_id: String, slot: crate::api::mirror::LibrarySlot, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:962</sub>
- `pub async fn perform_library_action(booking_id: String, action: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:969</sub>
- `pub struct HomeworkAttachmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:998</sub>
    - `id: String`  <sub>:999</sub>
    - `name: String`  <sub>:1000</sub>
    - `kind: String`  <sub>:1001</sub>
- `pub struct HomeworkWorkspaceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1004</sub>
    - `assignment_id: String`  <sub>:1005</sub>
    - `allowed_methods: Vec<String>`  <sub>:1006</sub>
    - `allowed_extensions: Vec<String>`  <sub>:1007</sub>
    - `submission_limit: Option<u32>`  <sub>:1008</sub>
    - `submitted_count: Option<u32>`  <sub>:1009</sub>
    - `returned: bool`  <sub>:1010</sub>
    - `submitted_text: Option<String>`  <sub>:1011</sub>
    - `feedback: Option<String>`  <sub>:1012</sub>
    - `attachments: Vec<HomeworkAttachmentDto>`  <sub>:1013</sub>
    - `can_submit_file: bool`  <sub>:1014</sub>
    - `blocked_reason: Option<String>`  <sub>:1015</sub>
    - `file_limit_bytes: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:1017</sub>
- `pub struct HomeworkFileWorkspaceResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1020</sub>
    - `data: Option<HomeworkWorkspaceDto>`  <sub>:1021</sub>
    - `failure: Option<FailureCode>`  <sub>:1022</sub>
- `pub struct HomeworkUploadReceiptDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1025</sub>
    - `handle: String`  <sub>:1026</sub>
    - `file_name: String`  <sub>:1027</sub>
    - `size: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:1029</sub>
- `pub struct HomeworkUploadResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1032</sub>
    - `data: Option<HomeworkUploadReceiptDto>`  <sub>:1033</sub>
    - `failure: Option<FailureCode>`  <sub>:1034</sub>
- `pub async fn homework_file_workspace( expected_account: String, assignment_id: String, ) -> HomeworkFileWorkspaceResponse {…}` — Homework business JSON only; raw SPOC payloads never leave upstream.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1038</sub>
- `pub async fn upload_homework_file( expected_account: String, assignment_id: String, name: String, bytes: Vec<u8>, ) -> HomeworkUploadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1044</sub>
- `pub async fn submit_homework_file( expected_account: String, handle: String, confirmed: bool, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1052</sub>
- `pub async fn reconcile_homework_file(expected_account: String, handle: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1059</sub>
- `pub struct HomeworkFileDownloadResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1062</sub>
    - `name: Option<String>`  <sub>:1063</sub>
    - `bytes: Option<Vec<u8>>`  <sub>:1064</sub>
    - `failure: Option<FailureCode>`  <sub>:1065</sub>
- `pub async fn download_homework_file( expected_account: String, assignment_id: String, attachment_id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1067</sub>
- `pub struct LearningCourseDto` — Learning queries return business DTO JSON, never school response envelopes.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1076</sub>
    - `id: String`  <sub>:1077</sub>
    - `name: String`  <sub>:1078</sub>
    - `teacher: Option<String>`  <sub>:1079</sub>
    - `term: Option<String>`  <sub>:1080</sub>
    - `source_url: String`  <sub>:1081</sub>
- `pub struct LearningCoursesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1084</sub>
    - `data: Option<Vec<LearningCourseDto>>`  <sub>:1085</sub>
    - `failure: Option<FailureCode>`  <sub>:1086</sub>
- `pub struct CourseAnnouncementDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1089</sub>
    - `id: String`  <sub>:1090</sub>
    - `title: String`  <sub>:1091</sub>
    - `published_at: Option<String>`  <sub>:1092</sub>
- `pub struct CourseAnnouncementsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1095</sub>
    - `data: Option<Vec<CourseAnnouncementDto>>`  <sub>:1096</sub>
    - `failure: Option<FailureCode>`  <sub>:1097</sub>
- `pub struct LearningAttachmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1100</sub>
    - `id: String`  <sub>:1101</sub>
    - `name: String`  <sub>:1102</sub>
- `pub struct CourseAnnouncementDetailDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1105</sub>
    - `id: String`  <sub>:1106</sub>
    - `title: String`  <sub>:1107</sub>
    - `content: Option<String>`  <sub>:1108</sub>
    - `attachments: Vec<LearningAttachmentDto>`  <sub>:1109</sub>
- `pub struct CourseAnnouncementDetailResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1112</sub>
    - `data: Option<CourseAnnouncementDetailDto>`  <sub>:1113</sub>
    - `failure: Option<FailureCode>`  <sub>:1114</sub>
- `pub struct CourseResourceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1117</sub>
    - `id: String`  <sub>:1118</sub>
    - `name: String`  <sub>:1119</sub>
    - `folder: bool`  <sub>:1120</sub>
    - `downloadable: bool`  <sub>:1121</sub>
    - `updated_at: Option<String>`  <sub>:1122</sub>
    - `extension: Option<String>`  <sub>:1123</sub>
- `pub struct CourseResourcePageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1126</sub>
    - `items: Vec<CourseResourceDto>`  <sub>:1127</sub>
    - `page: u32`  <sub>:1128</sub>
    - `has_next: bool`  <sub>:1129</sub>
- `pub struct CourseResourcePageResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1132</sub>
    - `data: Option<CourseResourcePageDto>`  <sub>:1133</sub>
    - `failure: Option<FailureCode>`  <sub>:1134</sub>
- `pub struct CourseAssessmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1137</sub>
    - `id: String`  <sub>:1138</sub>
    - `title: String`  <sub>:1139</sub>
    - `starts_at: Option<String>`  <sub>:1140</sub>
    - `due_at: Option<String>`  <sub>:1141</sub>
    - `score: Option<String>`  <sub>:1142</sub>
    - `source_url: String`  <sub>:1143</sub>
- `pub struct CourseAssessmentsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1146</sub>
    - `data: Option<Vec<CourseAssessmentDto>>`  <sub>:1147</sub>
    - `failure: Option<FailureCode>`  <sub>:1148</sub>
- `pub enum LearningColumnKindDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1151</sub>
- `pub struct LearningColumnDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1156</sub>
    - `id: String`  <sub>:1157</sub>
    - `name: String`  <sub>:1158</sub>
    - `kind: LearningColumnKindDto`  <sub>:1159</sub>
- `pub struct LearningColumnsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1162</sub>
    - `data: Option<Vec<LearningColumnDto>>`  <sub>:1163</sub>
    - `failure: Option<FailureCode>`  <sub>:1164</sub>
- `pub enum LearningCapabilityStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1167</sub>
- `pub struct LearningCapabilitiesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1176</sub>
    - `columns: LearningCapabilityStateDto`  <sub>:1177</sub>
    - `announcements: LearningCapabilityStateDto`  <sub>:1178</sub>
    - `resources: LearningCapabilityStateDto`  <sub>:1179</sub>
    - `assessments: LearningCapabilityStateDto`  <sub>:1180</sub>
    - `resource_download: LearningCapabilityStateDto`  <sub>:1181</sub>
    - `announcement_download: LearningCapabilityStateDto`  <sub>:1182</sub>
- `pub struct LearningCapabilitiesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1185</sub>
    - `data: Option<LearningCapabilitiesDto>`  <sub>:1186</sub>
    - `failure: Option<FailureCode>`  <sub>:1187</sub>
- `pub struct SnapshotImportResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1190</sub>
    - `imported: Option<u32>` — Count of snapshots actually merged, not the number offered.  <sub>:1192</sub>
    - `failure: Option<FailureCode>`  <sub>:1193</sub>
- `pub async fn learning_courses(expected_account: String, force: bool) -> LearningCoursesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1196</sub>
- `pub async fn course_announcements( expected_account: String, course: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1199</sub>
- `pub async fn course_announcement_detail( expected_account: String, course: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1206</sub>
- `pub async fn course_resources( expected_account: String, course: String, folder: Option<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1213</sub>
- `pub async fn course_assessments( expected_account: String, course: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1222</sub>
- `pub async fn course_resource_download( expected_account: String, course: String, folder: Option<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1229</sub>
- `pub async fn course_announcement_attachment( expected_account: String, course: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1238</sub>
- `pub async fn course_learning_columns( expected_account: String, course: String, force: bool, ) -> LearningColumnsResponse {…}` — Explicit module context; all identifiers are revalidated by the source.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1251</sub>
- `pub async fn course_learning_capabilities( expected_account: String, course: String, ) -> LearningCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1258</sub>
- `pub async fn course_announcements_in( expected_account: String, course: String, column: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1264</sub>
- `pub async fn course_assessments_in( expected_account: String, course: String, column: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1272</sub>
- `pub async fn course_announcement_detail_in( expected_account: String, course: String, column: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1280</sub>
- `pub async fn course_announcement_attachment_in( expected_account: String, course: String, column: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1288</sub>
- `pub async fn course_resources_at( expected_account: String, course: String, path: Vec<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1297</sub>
- `pub async fn course_resource_download_at( expected_account: String, course: String, path: Vec<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1306</sub>
- `pub enum GraduateCreditStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1315</sub>
- `pub struct GraduateCreditMetricsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1322</sub>
    - `state: GraduateCreditStateDto`  <sub>:1323</sub>
    - `required: Option<f64>`  <sub>:1324</sub>
    - `earned: Option<f64>`  <sub>:1325</sub>
    - `pending: Option<f64>`  <sub>:1326</sub>
    - `remaining: Option<f64>` — Derived only from this node's official requirement and earned credits.  <sub>:1328</sub>
    - `ratio: Option<f64>`  <sub>:1329</sub>
- `pub struct GraduateCreditRowDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1332</sub>
    - `title: String`  <sub>:1333</sub>
    - `detail: String`  <sub>:1334</sub>
    - `is_course: bool`  <sub>:1335</sub>
    - `completed: Option<bool>`  <sub>:1336</sub>
    - `credit: Option<f64>`  <sub>:1337</sub>
    - `semester: Option<String>`  <sub>:1338</sub>
- `pub struct GraduateCreditNodeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1341</sub>
    - `source_index: u32` — Source ordinal, not an inferred category/group relationship.  <sub>:1343</sub>
    - `title: String`  <sub>:1344</sub>
    - `progress: Option<GraduateCreditMetricsDto>`  <sub>:1345</sub>
    - `rows: Vec<GraduateCreditRowDto>`  <sub>:1346</sub>
- `pub struct GraduateCreditMapDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1349</sub>
    - `summary: Option<GraduateCreditNodeDto>`  <sub>:1350</sub>
    - `nodes: Vec<GraduateCreditNodeDto>`  <sub>:1351</sub>
    - `notice: Option<String>`  <sub>:1352</sub>
- `pub struct GraduateCreditMapResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1355</sub>
    - `data: Option<GraduateCreditMapDto>`  <sub>:1356</sub>
    - `failure: Option<FailureCode>`  <sub>:1357</sub>
- `pub async fn load_graduate_credit_map( expected_account: String, force_refresh: bool, ) -> GraduateCreditMapResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1360</sub>
- `pub struct HomeworkPendingSubmissionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1366</sub>
    - `handle: String`  <sub>:1367</sub>
    - `assignment_id: String`  <sub>:1368</sub>
    - `file_name: String`  <sub>:1369</sub>
    - `size: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:1371</sub>
- `pub struct HomeworkPendingResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1374</sub>
    - `data: Option<Vec<HomeworkPendingSubmissionDto>>`  <sub>:1375</sub>
    - `failure: Option<FailureCode>`  <sub>:1376</sub>
- `pub enum HomeworkCapabilityStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1379</sub>
- `pub struct HomeworkCapabilityEvidenceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1388</sub>
    - `capability: String`  <sub>:1389</sub>
    - `state: HomeworkCapabilityStateDto`  <sub>:1390</sub>
    - `reason: String`  <sub>:1391</sub>
    - `evidence: String`  <sub>:1392</sub>
- `pub struct HomeworkCapabilitiesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1395</sub>
    - `data: Option<Vec<HomeworkCapabilityEvidenceDto>>`  <sub>:1396</sub>
    - `failure: Option<FailureCode>`  <sub>:1397</sub>
- `pub struct HomeworkRecoveryResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1400</sub>
    - `configured: Option<bool>` — `Some(true)` only after the store accepted the private directory.  <sub>:1402</sub>
    - `failure: Option<FailureCode>`  <sub>:1403</sub>
- `pub async fn configure_homework_recovery( expected_account: String, storage_root: String, ) -> HomeworkRecoveryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1406</sub>
- `pub async fn pending_homework_submissions( expected_account: String, assignment_id: Option<String>, ) -> HomeworkPendingResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1412</sub>
- `pub async fn homework_capabilities( expected_account: String, assignment_id: String, ) -> HomeworkCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1418</sub>
- `pub struct FinanceIncomeEntryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1425</sub>
    - `id: String`  <sub>:1426</sub>
    - `project: Option<String>`  <sub>:1427</sub>
    - `description: Option<String>`  <sub>:1428</sub>
    - `gross_minor: Option<i64>`  <sub>:1429</sub>
    - `tax_minor: Option<i64>`  <sub>:1430</sub>
    - `net_minor: Option<i64>`  <sub>:1431</sub>
    - `tax_rate: Option<String>`  <sub>:1432</sub>
    - `recorded_date: Option<String>`  <sub>:1433</sub>
    - `year: Option<String>`  <sub>:1434</sub>
    - `month: Option<String>`  <sub>:1435</sub>
- `pub struct FinanceIncomeReportDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1438</sub>
    - `entries: Vec<FinanceIncomeEntryDto>`  <sub>:1439</sub>
    - `total: u32`  <sub>:1440</sub>
    - `fetched_at: String`  <sub>:1441</sub>
- `pub struct FinanceIncomeResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1444</sub>
    - `data: Option<FinanceIncomeReportDto>`  <sub>:1445</sub>
    - `failure: Option<FailureCode>`  <sub>:1446</sub>
- `pub async fn load_finance_incomes(expected_account: String) -> FinanceIncomeResponse {…}` — Explicit on-demand student finance income read. No disk cache or bank numbers.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1450</sub>
- `pub struct PortalMetricDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1454</sub>
    - `value: String`  <sub>:1455</sub>
    - `unit: Option<String>`  <sub>:1456</sub>
- `pub struct NetworkTrafficProductDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1459</sub>
    - `product_name: Option<String>`  <sub>:1460</sub>
    - `used_text: String`  <sub>:1461</sub>
    - `free_remaining_text: String`  <sub>:1462</sub>
    - `paid_remaining_text: String`  <sub>:1463</sub>
    - `package_count: u32`  <sub>:1464</sub>
- `pub struct NetworkAccountDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1467</sub>
    - `net_fee_minor: Option<i64>`  <sub>:1468</sub>
    - `net_fee_failure: Option<FailureCode>`  <sub>:1469</sub>
    - `unreturned_books: Option<PortalMetricDto>`  <sub>:1470</sub>
    - `unread_mail: Option<PortalMetricDto>`  <sub>:1471</sub>
    - `cloud_drive_free: Option<PortalMetricDto>`  <sub>:1472</sub>
    - `portal_failure: Option<FailureCode>`  <sub>:1473</sub>
    - `traffic_products: Vec<NetworkTrafficProductDto>`  <sub>:1474</sub>
    - `traffic_failure: Option<FailureCode>`  <sub>:1475</sub>
    - `fetched_at: String`  <sub>:1476</sub>
- `pub struct NetworkAccountResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1479</sub>
    - `data: Option<NetworkAccountDto>`  <sub>:1480</sub>
    - `failure: Option<FailureCode>`  <sub>:1481</sub>
- `pub async fn load_network_account(expected_account: String) -> NetworkAccountResponse {…}` — Explicit on-demand portal metrics & campus network traffic read. No recharge writes.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1485</sub>
- `pub enum EvaluationCourseStatusDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1489</sub>
- `pub struct EvaluationCourseDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1495</sub>
    - `id: String`  <sub>:1496</sub>
    - `course_name: String`  <sub>:1497</sub>
    - `teacher_name: Option<String>`  <sub>:1498</sub>
    - `questionnaire_name: Option<String>`  <sub>:1499</sub>
    - `category: Option<String>`  <sub>:1500</sub>
    - `status: EvaluationCourseStatusDto`  <sub>:1501</sub>
- `pub struct TeachingEvaluationDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1504</sub>
    - `task_id: Option<String>`  <sub>:1505</sub>
    - `task_name: Option<String>`  <sub>:1506</sub>
    - `term: Option<String>`  <sub>:1507</sub>
    - `courses: Vec<EvaluationCourseDto>`  <sub>:1508</sub>
    - `fetched_at: String`  <sub>:1509</sub>
    - `from_cache: bool`  <sub>:1510</sub>
    - `stale: bool`  <sub>:1511</sub>
- `pub struct TeachingEvaluationResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1514</sub>
    - `data: Option<TeachingEvaluationDto>`  <sub>:1515</sub>
    - `failure: Option<FailureCode>`  <sub>:1516</sub>
- `pub async fn load_teaching_evaluation( expected_account: String, force_refresh: bool, ) -> TeachingEvaluationResponse {…}` — Read-only teaching evaluation status check. Never submits evaluations.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:1520</sub>

## academic

- `pub(super) fn load_rule_examples() -> RuleExamples {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:5</sub>
- `pub(super) fn load_demo_schedule() -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:38</sub>
- `pub(super) fn load_demo_grades() -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:77</sub>
- `pub(super) fn load_demo_today() -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:95</sub>
- `pub(super) fn load_demo_homework() -> HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:112</sub>
- `pub(super) fn load_demo_checkin() -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:132</sub>
- `pub(super) fn load_demo_checkin_qr(course_id: &str) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/academic.rs:151</sub>

## classroom

- `pub(super) fn load_demo_classrooms(query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/classroom.rs:5</sub>
- `pub(super) fn load_query_dates(instant: String) -> QueryDates {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/classroom.rs:20</sub>
- `pub(super) fn query_demo_classrooms(scope: DemoScope, query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/classroom.rs:35</sub>

## library

- `pub(super) fn load_demo_library() -> LibraryDemoResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror/library.rs:5</sub>

## mirror

- `pub fn init_app() {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:6</sub>
- `pub enum ClassroomSort`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:11</sub>
- `pub struct ClassroomQuery`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:17</sub>
    - `search: String`  <sub>:18</sub>
    - `section: i32`  <sub>:19</sub>
    - `minimum_free_sections: i32`  <sub>:20</sub>
    - `minimum_consecutive_sections: i32`  <sub>:21</sub>
    - `building: Option<String>`  <sub>:22</sub>
    - `sort: ClassroomSort`  <sub>:23</sub>
- `pub struct SectionState`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:26</sub>
    - `number: i32`  <sub>:27</sub>
    - `available: bool`  <sub>:28</sub>
- `pub struct ClassroomRow`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:31</sub>
    - `id: String`  <sub>:32</sub>
    - `name: String`  <sub>:33</sub>
    - `floor: String`  <sub>:34</sub>
    - `sections: Vec<i32>`  <sub>:35</sub>
    - `longest_run: i32`  <sub>:36</sub>
    - `section_states: Vec<SectionState>`  <sub>:37</sub>
- `pub struct ClassroomBuilding`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:40</sub>
    - `name: String`  <sub>:41</sub>
    - `rooms: Vec<ClassroomRow>`  <sub>:42</sub>
- `pub enum FailureCode`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:44</sub>
- `pub struct ClassroomResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:84</sub>
    - `buildings: Vec<ClassroomBuilding>`  <sub>:85</sub>
    - `room_count: i32`  <sub>:86</sub>
    - `building_count: i32`  <sub>:87</sub>
    - `free_slot_count: i32`  <sub>:88</sub>
    - `fetched_at: Option<String>`  <sub>:89</sub>
    - `from_cache: bool`  <sub>:90</sub>
    - `failure: Option<FailureCode>`  <sub>:91</sub>
    - `failure_detail: Option<String>`  <sub>:92</sub>
- `pub fn load_demo_classrooms(query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:95</sub>
- `pub struct RuleExamples`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:99</sub>
    - `local_date: String`  <sub>:100</sub>
    - `minutes_since_midnight: i32`  <sub>:101</sub>
    - `time_zone: String`  <sub>:102</sub>
    - `cached_weeks: Vec<i32>`  <sub>:103</sub>
    - `selected_week: i32`  <sub>:104</sub>
    - `course_names: Vec<String>`  <sub>:105</sub>
    - `failure: Option<FailureCode>`  <sub>:106</sub>
- `pub fn load_rule_examples() -> RuleExamples {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:109</sub>
- `pub struct ScheduleTerm`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:113</sub>
    - `id: String`  <sub>:114</sub>
    - `name: String`  <sub>:115</sub>
    - `selected: bool`  <sub>:116</sub>
- `pub struct ScheduleWeek`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:119</sub>
    - `number: i32`  <sub>:120</sub>
    - `start_date: String`  <sub>:121</sub>
    - `end_date: String`  <sub>:122</sub>
    - `current: bool`  <sub>:123</sub>
- `pub struct ScheduleCourse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:126</sub>
    - `id: String`  <sub>:127</sub>
    - `name: String`  <sub>:128</sub>
    - `day: i32`  <sub>:129</sub>
    - `start_section: i32`  <sub>:130</sub>
    - `end_section: i32`  <sub>:131</sub>
    - `start_time: Option<String>`  <sub>:132</sub>
    - `end_time: Option<String>`  <sub>:133</sub>
    - `place: Option<String>`  <sub>:134</sub>
    - `teacher: Option<String>`  <sub>:135</sub>
    - `color: Option<String>`  <sub>:136</sub>
- `pub struct ScheduleExam`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:139</sub>
    - `id: String`  <sub>:140</sub>
    - `course_name: String`  <sub>:141</sub>
    - `course_no: Option<String>`  <sub>:142</sub>
    - `exam_time_description: Option<String>`  <sub>:143</sub>
    - `exam_date: Option<String>`  <sub>:144</sub>
    - `start_time: Option<String>`  <sub>:145</sub>
    - `end_time: Option<String>`  <sub>:146</sub>
    - `exam_place: Option<String>`  <sub>:147</sub>
    - `exam_seat_no: Option<String>`  <sub>:148</sub>
    - `week: Option<i32>`  <sub>:149</sub>
    - `exam_status: Option<String>`  <sub>:150</sub>
    - `exam_type: Option<String>`  <sub>:151</sub>
- `pub struct ScheduleResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:154</sub>
    - `terms: Vec<ScheduleTerm>`  <sub>:155</sub>
    - `weeks: Vec<ScheduleWeek>`  <sub>:156</sub>
    - `term_id: String`  <sub>:157</sub>
    - `week_number: i32`  <sub>:158</sub>
    - `courses: Vec<ScheduleCourse>`  <sub>:159</sub>
    - `exams: Vec<ScheduleExam>`  <sub>:160</sub>
    - `fetched_at: Option<String>`  <sub>:161</sub>
    - `failure: Option<FailureCode>`  <sub>:162</sub>
    - `failure_detail: Option<String>`  <sub>:163</sub>
- `pub fn load_demo_schedule() -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:166</sub>
- `pub struct GradeCourse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:170</sub>
    - `id: String`  <sub>:171</sub>
    - `name: String`  <sub>:172</sub>
    - `code: Option<String>`  <sub>:173</sub>
    - `credit: Option<f64>`  <sub>:174</sub>
    - `score: String`  <sub>:175</sub>
    - `score_value: Option<f64>`  <sub>:176</sub>
    - `score_type: Option<String>`  <sub>:177</sub>
    - `course_type: Option<String>`  <sub>:178</sub>
- `pub struct GradeSummary`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:181</sub>
    - `course_count: i32`  <sub>:182</sub>
    - `credit_total: f64`  <sub>:183</sub>
    - `weighted_average: Option<f64>`  <sub>:184</sub>
    - `grade_point_average: Option<f64>`  <sub>:185</sub>
- `pub struct GradeResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:188</sub>
    - `term_id: String`  <sub>:189</sub>
    - `courses: Vec<GradeCourse>`  <sub>:190</sub>
    - `summary: GradeSummary`  <sub>:191</sub>
    - `fetched_at: Option<String>`  <sub>:192</sub>
    - `failure: Option<FailureCode>`  <sub>:193</sub>
    - `failure_detail: Option<String>`  <sub>:194</sub>
- `pub fn load_demo_grades() -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:197</sub>
- `pub struct TodayCourse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:201</sub>
    - `name: String`  <sub>:202</sub>
    - `place: Option<String>`  <sub>:203</sub>
    - `time: Option<String>`  <sub>:204</sub>
    - `short_name: Option<String>`  <sub>:205</sub>
- `pub struct TodayResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:208</sub>
    - `date: String`  <sub>:209</sub>
    - `courses: Vec<TodayCourse>`  <sub>:210</sub>
    - `fetched_at: Option<String>`  <sub>:211</sub>
    - `failure: Option<FailureCode>`  <sub>:212</sub>
    - `failure_detail: Option<String>`  <sub>:213</sub>
- `pub fn load_demo_today() -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:216</sub>
- `pub enum HomeworkStatus`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:220</sub>
- `pub struct HomeworkItem`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:226</sub>
    - `course_role: Option<String>`  <sub>:227</sub>
    - `teacher_name: Option<String>`  <sub>:228</sub>
    - `id: String`  <sub>:229</sub>
    - `course_id: Option<String>`  <sub>:230</sub>
    - `course_name: String`  <sub>:231</sub>
    - `title: String`  <sub>:232</sub>
    - `published_at: Option<String>`  <sub>:233</sub>
    - `due_at: Option<String>`  <sub>:234</sub>
    - `status: HomeworkStatus`  <sub>:235</sub>
    - `status_detail: Option<String>`  <sub>:236</sub>
    - `score: Option<String>`  <sub>:237</sub>
- `pub struct HomeworkResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:240</sub>
    - `term_name: String`  <sub>:241</sub>
    - `term_code: String`  <sub>:242</sub>
    - `items: Vec<HomeworkItem>`  <sub>:243</sub>
    - `fetched_at: Option<String>`  <sub>:244</sub>
    - `roles_complete: Option<bool>`  <sub>:245</sub>
    - `failure: Option<FailureCode>`  <sub>:246</sub>
    - `failure_detail: Option<String>`  <sub>:247</sub>
- `pub fn load_demo_homework() -> HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:250</sub>
- `pub struct QueryDates`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:254</sub>
    - `today: String`  <sub>:255</sub>
    - `tomorrow: String`  <sub>:256</sub>
    - `failure: Option<FailureCode>`  <sub>:257</sub>
- `pub fn load_query_dates(instant: String) -> QueryDates {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:259</sub>
- `pub struct DemoScope`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:263</sub>
    - `campus: i32`  <sub>:264</sub>
    - `date: String`  <sub>:265</sub>
    - `force_refresh: bool`  <sub>:266</sub>
- `pub fn query_demo_classrooms(scope: DemoScope, query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:269</sub>
- `pub enum CheckInStatus`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:273</sub>
- `pub struct CheckInCourse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:279</sub>
    - `id: String`  <sub>:280</sub>
    - `course_id: Option<String>`  <sub>:281</sub>
    - `course_num: Option<String>`  <sub>:282</sub>
    - `course_name: String`  <sub>:283</sub>
    - `begins_at: String`  <sub>:284</sub>
    - `ends_at: String`  <sub>:285</sub>
    - `status: CheckInStatus`  <sub>:286</sub>
    - `teacher_name: Option<String>`  <sub>:287</sub>
    - `classroom_name: Option<String>`  <sub>:288</sub>
    - `merged_record_count: i32`  <sub>:289</sub>
    - `conflicting: bool`  <sub>:290</sub>
    - `sign_in_allowed: Option<bool>` — Explicit false covers merged sessions with conflicting records.  <sub>:292</sub>
- `pub struct CheckInResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:295</sub>
    - `date: String` — School-local date, yyyy-MM-dd.  <sub>:297</sub>
    - `courses: Vec<CheckInCourse>`  <sub>:298</sub>
    - `fetched_at: Option<String>`  <sub>:299</sub>
    - `from_cache: bool`  <sub>:300</sub>
    - `stale: bool`  <sub>:301</sub>
    - `failure: Option<FailureCode>`  <sub>:302</sub>
    - `failure_detail: Option<String>`  <sub>:303</sub>
- `pub struct CheckInQrResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:306</sub>
    - `course_id: String`  <sub>:307</sub>
    - `fetched_at: Option<String>`  <sub>:308</sub>
    - `refresh_seconds: i32`  <sub>:309</sub>
    - `matrix_size: i32`  <sub>:310</sub>
    - `modules: Vec<bool>`  <sub>:311</sub>
    - `demo: bool`  <sub>:312</sub>
    - `failure: Option<FailureCode>`  <sub>:313</sub>
    - `failure_detail: Option<String>`  <sub>:314</sub>
- `pub fn load_demo_checkin() -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:317</sub>
- `pub fn load_demo_checkin_qr(course_id: String) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:321</sub>
- `pub struct LibraryVenue`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:325</sub>
    - `id: String`  <sub>:326</sub>
    - `name: String`  <sub>:327</sub>
    - `free: i32`  <sub>:328</sub>
    - `total: i32`  <sub>:329</sub>
- `pub struct LibraryArea`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:332</sub>
    - `id: String`  <sub>:333</sub>
    - `name: String`  <sub>:334</sub>
    - `free: i32`  <sub>:335</sub>
    - `total: i32`  <sub>:336</sub>
- `pub struct LibrarySlot`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:339</sub>
    - `id: String`  <sub>:340</sub>
    - `day: String`  <sub>:341</sub>
    - `start: String`  <sub>:342</sub>
    - `end: String`  <sub>:343</sub>
- `pub struct LibrarySeat`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:346</sub>
    - `id: String`  <sub>:347</sub>
    - `name: String`  <sub>:348</sub>
    - `status_name: String`  <sub>:349</sub>
    - `available: bool`  <sub>:350</sub>
- `pub struct LibraryBooking`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:353</sub>
    - `id: String`  <sub>:354</sub>
    - `title: String`  <sub>:355</sub>
    - `area_name: String`  <sub>:356</sub>
    - `seat_number: String`  <sub>:357</sub>
    - `seat_id: Option<String>`  <sub>:358</sub>
    - `area_id: Option<String>`  <sub>:359</sub>
    - `day: String`  <sub>:360</sub>
    - `start_time: String`  <sub>:361</sub>
    - `end_time: String`  <sub>:362</sub>
    - `status_name: String`  <sub>:363</sub>
    - `actions: Option<Vec<String>>`  <sub>:364</sub>
- `pub struct LibraryVenuesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:367</sub>
    - `venues: Vec<LibraryVenue>`  <sub>:368</sub>
    - `fetched_at: Option<String>`  <sub>:369</sub>
    - `from_cache: bool`  <sub>:370</sub>
    - `stale: bool`  <sub>:371</sub>
    - `failure: Option<FailureCode>`  <sub>:372</sub>
    - `failure_detail: Option<String>`  <sub>:373</sub>
- `pub struct LibraryAreasResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:376</sub>
    - `areas: Vec<LibraryArea>`  <sub>:377</sub>
    - `failure: Option<FailureCode>`  <sub>:378</sub>
    - `failure_detail: Option<String>`  <sub>:379</sub>
- `pub struct LibrarySlotsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:382</sub>
    - `slots: Vec<LibrarySlot>`  <sub>:383</sub>
    - `failure: Option<FailureCode>`  <sub>:384</sub>
    - `failure_detail: Option<String>`  <sub>:385</sub>
- `pub struct LibrarySeatsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:388</sub>
    - `seats: Vec<LibrarySeat>`  <sub>:389</sub>
    - `failure: Option<FailureCode>`  <sub>:390</sub>
    - `failure_detail: Option<String>`  <sub>:391</sub>
- `pub struct LibraryBookingsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:394</sub>
    - `bookings: Vec<LibraryBooking>`  <sub>:395</sub>
    - `fetched_at: Option<String>`  <sub>:396</sub>
    - `from_cache: bool`  <sub>:397</sub>
    - `stale: bool`  <sub>:398</sub>
    - `failure: Option<FailureCode>`  <sub>:399</sub>
    - `failure_detail: Option<String>`  <sub>:400</sub>
- `pub struct LibraryDemoResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:403</sub>
    - `venues: Vec<LibraryVenue>`  <sub>:404</sub>
    - `areas: Vec<LibraryArea>`  <sub>:405</sub>
    - `slots: Vec<LibrarySlot>`  <sub>:406</sub>
    - `seats: Vec<LibrarySeat>`  <sub>:407</sub>
    - `bookings: Vec<LibraryBooking>`  <sub>:408</sub>
- `pub fn load_demo_library() -> LibraryDemoResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/mirror.rs:411</sub>

## reminder_planning

- `pub struct CourseReminderSeed`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:6</sub>
    - `id: String`  <sub>:7</sub>
    - `week_start: String`  <sub>:8</sub>
    - `day: i32`  <sub>:9</sub>
    - `starts_at: String`  <sub>:10</sub>
    - `ends_at: String`  <sub>:11</sub>
- `pub struct TaskReminderSeed`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:14</sub>
    - `id: String`  <sub>:15</sub>
    - `due: String`  <sub>:16</sub>
    - `completed: bool`  <sub>:17</sub>
- `pub struct PlannedReminder`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:20</sub>
    - `key: String`  <sub>:21</sub>
    - `group: String`  <sub>:22</sub>
    - `at_millis: i64`  <sub>:23</sub>
    - `expires_millis: i64`  <sub>:24</sub>
- `pub struct ReminderPlanResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:27</sub>
    - `plans: Vec<PlannedReminder>`  <sub>:28</sub>
    - `skipped: u32`  <sub>:29</sub>
    - `unsupported: bool`  <sub>:30</sub>
- `pub fn plan_course_task_reminders( courses: Vec<CourseReminderSeed>, tasks: Vec<TaskReminderSeed>, now_millis: i64, ) -> ReminderPlanResponse {…}` — Data-only plans. Calling this never requests notification permissions or sends notifications.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:35</sub>
- `pub struct CheckInReminderSeed`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:83</sub>
    - `id: String`  <sub>:84</sub>
    - `date: String`  <sub>:85</sub>
    - `begins_at: String`  <sub>:86</sub>
    - `ends_at: String`  <sub>:87</sub>
    - `not_signed: bool`  <sub>:88</sub>
    - `conflicting: bool`  <sub>:89</sub>
    - `sign_in_allowed: Option<bool>`  <sub>:90</sub>
    - `merged_record_count: u32`  <sub>:91</sub>
- `pub struct HomeworkReminderSeed`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:94</sub>
    - `id: String`  <sub>:95</sub>
    - `due_at: String`  <sub>:96</sub>
    - `pending: bool`  <sub>:97</sub>
- `pub fn plan_checkin_homework_reminders( checkin: Vec<CheckInReminderSeed>, homework: Vec<HomeworkReminderSeed>, now_millis: i64, ) -> ReminderPlanResponse {…}` — Data-only plans for check-in and assignment deadlines. The rule lives in the
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/reminder_planning.rs:103</sub>

## rules

- `pub enum HomeworkDeadlineStatus`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/rules.rs:6</sub>
- `pub fn classify_homework_deadline( due_at: Option<String>, now_millis: i64, ) -> HomeworkDeadlineStatus {…}` — Classify a school deadline against the Beijing wall clock.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/rules.rs:29</sub>
- `pub fn checkin_sign_in_window( date: String, begins_at: String, ends_at: String, now_millis: i64, ) -> bool {…}` — Whether a check-in session accepts a sign-in at `now_millis`.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/rules.rs:48</sub>
