# 应用编排（ginkgo_core）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
命令编排、账号隔离与本机持久化。

## 目录

- [academic](#academic) (15)
- [bhpan](#bhpan) (14)
- [bykc_projection](#bykcprojection) (2)
- [campus](#campus) (9)
- [cgyy](#cgyy) (4)
- [cloud_print](#cloudprint) (5)
- [graduate_credit_map](#graduatecreditmap) (7)
- [homework](#homework) (10)
- [learning](#learning) (17)
- [library](#library) (13)
- [mod](#mod) (2)
- [session](#session) (14)
- [tasks_service](#tasksservice) (4)
- [cgyy_pending_store](#cgyypendingstore) (8)
- [tasks_store](#tasksstore) (3)

## academic

- `pub async fn load_schedule( &self, input: &ScheduleQueryInput, ) -> Result<ScheduleOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:6</sub>
- `pub async fn load_today(&self, force_refresh: bool) -> Result<TodayOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:15</sub>
- `pub async fn load_grades( &self, term_code: Option<&str>, force_refresh: bool, ) -> Result<GradeOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:21</sub>
- `pub async fn load_grade_terms(&self) -> Result<Vec<Term>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:28</sub>
- `pub async fn load_graduate(&self, force: bool) -> Result<GraduateOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:34</sub>
- `pub async fn load_graduate_part( &self, part: GraduatePart, force: bool, ) -> Result<GraduateOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:37</sub>
- `pub async fn load_bykc(&self, force: bool) -> Result<BykcOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:47</sub>
- `pub async fn load_bykc_chosen(&self, force: bool) -> Result<BykcChosenOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:50</sub>
- `pub async fn load_bykc_statistics( &self, force: bool, ) -> Result<BykcStatisticsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:53</sub>
- `pub fn checkin_load_progress(&self) -> CheckInLoadProgress {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:62</sub>
- `pub async fn load_checkin(&self, force_refresh: bool) -> Result<CheckInOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:65</sub>
- `pub async fn load_checkin_on_date( &self, date: Option<String>, force_refresh: bool, ) -> Result<CheckInOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:68</sub>
- `pub async fn prepare_checkin_qr( &self, course_id: &str, revalidate_course: bool, offset_ms: u32, ) -> Result<crate::features::checkin::CheckInQrTicket, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:80</sub>
- `pub async fn load_classrooms( &self, input: &ClassroomQueryInput, ) -> Result<ClassroomOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:93</sub>
- `pub async fn load_teaching_evaluation( &self, force_refresh: bool, ) -> Result<TeachingEvaluationOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/academic.rs:104</sub>

## bhpan

- `pub async fn load_bhpan_quota(&self) -> Result<BhpanQuota, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:11</sub>
- `pub async fn load_bhpan_roots(&self, kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:15</sub>
- `pub async fn list_bhpan_dir( &self, folder_id: &str, scope: BhpanScope, ) -> Result<BhpanDirListing, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:19</sub>
- `pub async fn stat_bhpan_dir( &self, folder_id: &str, scope: BhpanScope, ) -> Result<BhpanDirSize, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:28</sub>
- `pub async fn search_bhpan_files( &self, query: &str, scope_folder_id: Option<&str>, ) -> Result<BhpanSearchResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:37</sub>
- `pub async fn suggest_bhpan_name( &self, parent_id: &str, name: &str, ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:51</sub>
- `pub async fn open_bhpan_share( &self, share_id: &str, password: Option<&str>, ) -> Result<BhpanReceivedShare, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:61</sub>
- `pub async fn download_bhpan_file( &self, item_id: &str, scope: BhpanScope, ) -> Result<BhpanDownloadBytes, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:71</sub>
- `pub async fn create_bhpan_dir(&self, parent_id: &str, name: &str) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:85</sub>
- `pub async fn rename_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, new_name: &str, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:92</sub>
- `pub async fn move_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:106</sub>
- `pub async fn copy_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, from_share: bool, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:124</sub>
- `pub async fn delete_bhpan_item(&self, item_id: &str, kind: BhpanItemKind) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:143</sub>
- `pub async fn upload_bhpan_file( &self, parent_id: &str, scope: BhpanScope, name: &str, bytes: Vec<u8>, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bhpan.rs:150</sub>

## bykc_projection

- `pub struct BykcCatalogView` — Page projection adds the selected term without exposing upstream fields or
  <sub>struct · rust/crates/ginkgo_core/src/application/bykc_projection.rs:7</sub>
    - `catalog: Catalog`  <sub>:9</sub>
    - `current_term: Option<crate::features::bykc::Semester>`  <sub>:10</sub>
- `pub fn project_catalog(catalog: Catalog) -> Result<BykcCatalogView, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/bykc_projection.rs:13</sub>

## campus

- `pub async fn load_career_events( &self, month: &str, force: bool, ) -> Result<CareerEventsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:11</sub>
- `pub async fn load_campus_activities( &self, page: i32, force: bool, ) -> Result<CampusActivitiesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:21</sub>
- `pub async fn load_notices(&self, force: bool) -> Result<NoticesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:31</sub>
- `pub async fn load_shuttle_timetable(&self) -> Result<ShuttleTimetable, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:37</sub>
- `pub async fn campus_card_balance(&self) -> Result<CampusCardBalance, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:43</sub>
- `pub async fn load_finance_incomes(&self) -> Result<FinanceIncomeReport, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:49</sub>
- `pub async fn load_network_account(&self) -> Result<NetworkAccountReport, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:55</sub>
- `pub async fn department_notices( &self, department: Department, force: bool, ) -> Result<NoticesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:61</sub>
- `pub async fn exercise_counts( &self, ) -> Result<ginkgo_domain::features::exercise::ExerciseCounts, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/campus.rs:71</sub>

## cgyy

- `pub async fn execute_cgyy_json(&self, envelope: &str) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cgyy.rs:34</sub>
- `pub async fn execute_cgyy_json_with_store<S: CgyyPendingStore>( &self, envelope: &str, store: &S, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cgyy.rs:39</sub>
- `pub async fn execute_cgyy(&self, command: CgyyCommand) -> Result<CgyyActionResult, AppError> {…}` — Legacy typed entry: only reads are allowed without an application-support root.
  <sub>fn · rust/crates/ginkgo_core/src/application/cgyy.rs:58</sub>
- `pub async fn load_cgyy(&self, query: CgyyQuery, force: bool) -> Result<CgyyOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cgyy.rs:173</sub>

## cloud_print

- `pub async fn load_cloud_print_jobs(&self) -> Result<Vec<CloudPrintJob>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cloud_print.rs:9</sub>
- `pub async fn load_cloud_print_preview( &self, job_id: &str, raw_create_time: &str, page: u32, ) -> Result<CloudPrintPreview, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cloud_print.rs:13</sub>
- `pub async fn load_cloud_print_stations(&self) -> Result<Vec<CloudPrintStation>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cloud_print.rs:28</sub>
- `pub async fn upload_cloud_print_file( &self, name: &str, bytes: Vec<u8>, options: CloudPrintOptions, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cloud_print.rs:34</sub>
- `pub async fn delete_cloud_print_job(&self, job_id: &str) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/cloud_print.rs:51</sub>

## graduate_credit_map

- `pub struct GraduateCreditMap`
  <sub>struct · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:12</sub>
    - `summary: Option<GraduateCreditNode>`  <sub>:13</sub>
    - `nodes: Vec<GraduateCreditNode>`  <sub>:14</sub>
    - `notice: Option<String>`  <sub>:15</sub>
- `pub struct GraduateCreditNode`
  <sub>struct · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:19</sub>
    - `source_index: u32` — Source ordinal, not an inferred category/group relationship.  <sub>:21</sub>
    - `title: String`  <sub>:22</sub>
    - `progress: Option<GraduateCreditMetrics>`  <sub>:23</sub>
    - `rows: Vec<ReadRow>`  <sub>:24</sub>
- `pub struct GraduateCreditMetrics`
  <sub>struct · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:28</sub>
    - `state: GraduateCreditState`  <sub>:29</sub>
    - `required: Option<f64>`  <sub>:30</sub>
    - `earned: Option<f64>`  <sub>:31</sub>
    - `pending: Option<f64>`  <sub>:32</sub>
    - `remaining: Option<f64>` — Derived only from this node's official requirement and recognized credits.  <sub>:34</sub>
    - `ratio: Option<f64>`  <sub>:35</sub>
- `pub enum GraduateCreditState`
  <sub>enum · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:39</sub>
- `pub fn project_graduate_credit_map(data: &AcademicData) -> GraduateCreditMap {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:76</sub>
- `pub type GraduateCreditMapOutcome = DataOutcome<GraduateCreditMap>;`
  <sub>type · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:95</sub>
- `pub async fn load_graduate_credit_map( &self, force: bool, ) -> Result<DataOutcome<GraduateCreditMap>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/graduate_credit_map.rs:98</sub>

## homework

- `pub async fn load_homework(&self, force: bool) -> Result<HomeworkOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:5</sub>
- `pub async fn load_homework_detail( &self, id: &str, force: bool, ) -> Result<HomeworkDetailOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:8</sub>
- `pub fn configure_homework_recovery(&self, root: &str) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:18</sub>
- `pub async fn pending_homework_submissions( &self, ) -> Result<Vec<HomeworkPendingSubmission>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:21</sub>
- `pub async fn homework_capabilities(&self, id: &str) -> Vec<HomeworkCapabilityEvidence> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:26</sub>
- `pub async fn homework_workspace(&self, id: &str) -> Result<HomeworkWorkspace, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:29</sub>
- `pub async fn upload_homework_file( &self, id: &str, name: &str, bytes: Vec<u8>, ) -> Result<HomeworkUploadReceipt, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:32</sub>
- `pub async fn submit_homework_file(&self, handle: &str, confirmed: bool) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:41</sub>
- `pub async fn download_homework_file( &self, id: &str, attachment_id: &str, ) -> Result<HomeworkDownload, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:47</sub>
- `pub async fn reconcile_homework_file(&self, handle: &str) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/homework.rs:56</sub>

## learning

- `pub async fn learning_courses( &self, force: bool, ) -> Result<DataOutcome<Vec<LearningCourse>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:4</sub>
- `pub async fn course_announcements( &self, course: &str, force: bool, ) -> Result<DataOutcome<Vec<CourseAnnouncement>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:12</sub>
- `pub async fn course_announcement_detail( &self, course: &str, id: &str, ) -> Result<CourseAnnouncementDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:19</sub>
- `pub async fn course_announcement_attachment( &self, course: &str, id: &str, file: &str, ) -> Result<LearningDownload, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:26</sub>
- `pub async fn course_resources( &self, course: &str, folder: Option<&str>, page: u32, force: bool, ) -> Result<DataOutcome<CourseResourcePage>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:38</sub>
- `pub async fn course_resource_download( &self, course: &str, folder: Option<&str>, page: u32, id: &str, ) -> Result<LearningDownload, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:49</sub>
- `pub async fn course_assessments( &self, course: &str, force: bool, ) -> Result<DataOutcome<Vec<CourseAssessment>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:62</sub>
- `pub async fn course_learning_columns( &self, course: &str, force: bool, ) -> Result<DataOutcome<Vec<LearningColumn>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:72</sub>
- `pub async fn course_announcements_in( &self, course: &str, column: &str, force: bool, ) -> Result<DataOutcome<Vec<CourseAnnouncement>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:79</sub>
- `pub async fn course_announcement_detail_in( &self, course: &str, column: &str, id: &str, ) -> Result<CourseAnnouncementDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:89</sub>
- `pub async fn course_announcement_attachment_in( &self, course: &str, column: &str, id: &str, file: &str, ) -> Result<LearningDownload, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:99</sub>
- `pub async fn course_assessments_in( &self, course: &str, column: &str, force: bool, ) -> Result<DataOutcome<Vec<CourseAssessment>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:110</sub>
- `pub async fn course_resources_at( &self, course: &str, path: &[String], page: u32, force: bool, ) -> Result<DataOutcome<CourseResourcePage>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:120</sub>
- `pub async fn course_resource_download_at( &self, course: &str, path: &[String], page: u32, id: &str, ) -> Result<LearningDownload, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:131</sub>
- `pub async fn course_learning_capabilities( &self, course: &str, ) -> Result<LearningCapabilities, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:142</sub>
- `pub fn export_learning_snapshots(&self) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:151</sub>
- `pub fn import_learning_snapshots(&self, bytes: &[u8]) -> Result<u32, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/learning.rs:154</sub>

## library

- `pub async fn load_library_history( &self, page: i32, force_refresh: bool, ) -> Result<LibraryHistoryOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:8</sub>
- `pub async fn load_library_venues( &self, force_refresh: bool, ) -> Result<LibraryVenuesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:17</sub>
- `pub async fn load_library_areas(&self, library_id: &str) -> Result<Vec<LibraryArea>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:23</sub>
- `pub async fn load_library_slots(&self, area_id: &str) -> Result<Vec<LibrarySlot>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:26</sub>
- `pub async fn load_library_seats( &self, area_id: &str, slot_id: &str, day: &str, start: &str, end: &str, ) -> Result<Vec<LibrarySeat>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:29</sub>
- `pub async fn load_library_bookings( &self, force_refresh: bool, ) -> Result<LibraryBookingsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:41</sub>
- `pub async fn resolve_library_qr( &self, raw: &str, ) -> Result<crate::features::library::LibraryQrResolution, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:47</sub>
- `pub async fn reserve_library_seat( &self, area_id: &str, seat_id: &str, slot: LibrarySlot, ) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:56</sub>
- `pub async fn perform_library_action(&self, booking_id: &str, action: &str) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:66</sub>
- `pub async fn search_library_books( &self, query: String, page: i64, sort: String, descending: bool, ) -> Result<BookPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:74</sub>
- `pub async fn load_book_holdings(&self, bib_id: String) -> Result<Vec<BookHolding>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:86</sub>
- `pub async fn load_library_loans(&self, page: u32) -> Result<LibraryLoanPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:92</sub>
- `pub async fn load_library_stats(&self, force: bool) -> Result<LibraryStatsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/library.rs:101</sub>

## mod

- `pub struct Workspace<U>`
  <sub>struct · rust/crates/ginkgo_core/src/application/mod.rs:18</sub>
- `pub fn new(upstream: U) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/mod.rs:22</sub>

## session

- `pub async fn login_challenge( &self, expected_id: Option<&str>, refresh: bool, ) -> Result<ginkgo_domain::ports::LoginChallengeData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:5</sub>
- `pub async fn gateway_challenge( &self, expected_id: Option<&str>, refresh: bool, ) -> Result<Option<ginkgo_domain::ports::LoginChallengeData>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:13</sub>
- `pub async fn resume_gateway_login( &self, expected_id: &str, answer: &str, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:20</sub>
- `pub fn status(&self) -> SessionStatus {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:30</sub>
- `pub fn verified_route(&self) -> Option<RoutePreference> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:33</sub>
- `pub async fn switch_verified_route(&self, preference: RoutePreference) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:36</sub>
- `pub fn set_route(&self, preference: RoutePreference) {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:39</sub>
- `pub async fn apply_route_change(&self, preference: RoutePreference) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:42</sub>
- `pub async fn sign_in( &self, account: &str, password: &str, captcha: Option<&str>, remember: bool, ) -> Result<SessionOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:45</sub>
- `pub async fn restore(&self) -> Result<SessionOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:56</sub>
- `pub async fn sign_out(&self) {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:59</sub>
- `pub async fn purge_credentials(&self) {…}` — Second sign-out step: delete saved passwords. Deliberately separate so
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:64</sub>
- `pub async fn saved_credential(&self) -> Result<Option<(String, String)>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:67</sub>
- `pub fn clear_snapshots(&self) {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/session.rs:70</sub>

## tasks_service

- `pub enum TaskCommand<'a>` — Typed local task CRUD command.
  <sub>enum · rust/crates/ginkgo_core/src/application/tasks_service.rs:12</sub>
- `pub fn parse( action: &str, id: Option<&'a str>, title: Option<&'a str>, due: Option<&'a str>, completed: Option<bool>, ) -> Result<Self, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/tasks_service.rs:38</sub>
- `pub fn execute( root: &Path, account: &str, command: TaskCommand<'_>, ) -> Result<Vec<Task>, AppError> {…}` — Account is derived by the bridge from the authenticated Rust session.
  <sub>fn · rust/crates/ginkgo_core/src/application/tasks_service.rs:75</sub>
- `pub fn edit_tasks(&self, root: &Path, command: TaskCommand<'_>) -> Result<Vec<Task>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/application/tasks_service.rs:152</sub>

## cgyy_pending_store

- `pub enum Pending`
  <sub>enum · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:20</sub>
- `pub trait CgyyPendingStore: Send + Sync` — Async port for persisting the CGYY restart guard off async executor worker threads.
  <sub>trait · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:28</sub>
    - `fn inspect( &self, root: &Path, account: &str, ) -> Future<Result<Pending, AppError>>;`  <sub>:29</sub>
    - `fn create( &self, root: &Path, account: &str, ) -> Future<Result<bool, AppError>>;`  <sub>:35</sub>
    - `fn clear( &self, root: &Path, account: &str, ) -> Future<Result<(), AppError>>;`  <sub>:41</sub>
- `pub struct SyncFileCgyyPendingStore;` — Synchronous filesystem implementation for direct callers and core unit tests.
  <sub>struct · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:52</sub>
- `pub struct PendingStore`
  <sub>struct · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:75</sub>
- `pub fn new(root: &Path, account: &str) -> Result<Self, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:80</sub>
- `pub fn inspect(&self) -> Result<Pending, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:92</sub>
- `pub fn create(&self) -> Result<bool, AppError> {…}` — Returns true only for the caller that created AND flushed the initial marker.
  <sub>fn · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:118</sub>
- `pub fn clear(&self) -> Result<(), AppError> {…}` — Only after a proven terminal mutation or upstream-validated acknowledgment.
  <sub>fn · rust/crates/ginkgo_core/src/cgyy_pending_store.rs:152</sub>

## tasks_store

- `pub(crate) const MAX_TASKS_FILE_BYTES: u64 = 2 * 1024 * 1024;` — Upper bound on a single account's local task document (2 MiB).
  <sub>const · rust/crates/ginkgo_core/src/tasks_store.rs:14</sub>
- `pub(super) fn load(root: &Path, account: &str) -> Result<Vec<Task>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_core/src/tasks_store.rs:111</sub>
- `pub fn transact( root: &Path, account: &str, change: impl FnOnce(&mut Vec<Task>) -> Result<bool, AppError>, ) -> Result<Vec<Task>, AppError> {…}` — Keep the entire read-modify-replace sequence exclusive, including validation.
  <sub>fn · rust/crates/ginkgo_core/src/tasks_store.rs:125</sub>
