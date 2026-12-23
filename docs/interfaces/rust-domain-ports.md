# 领域业务端口（ginkgo_domain::ports）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
稳定能力边界；core 只依赖这些 trait，不依赖学校实现。

## 目录

- [academic](#academic) (10)
- [bhpan](#bhpan) (2)
- [bykc](#bykc) (4)
- [campus_activities](#campusactivities) (2)
- [campus_card](#campuscard) (1)
- [career](#career) (2)
- [cgyy](#cgyy) (5)
- [checkin](#checkin) (6)
- [classroom](#classroom) (3)
- [cloud_print](#cloudprint) (2)
- [evaluation](#evaluation) (2)
- [exercise](#exercise) (1)
- [finance](#finance) (1)
- [graduate](#graduate) (3)
- [homework](#homework) (3)
- [homework_submission](#homeworksubmission) (1)
- [learning](#learning) (5)
- [library](#library) (5)
- [library_books](#librarybooks) (7)
- [library_loans](#libraryloans) (1)
- [library_stats](#librarystats) (2)
- [network_account](#networkaccount) (1)
- [notices](#notices) (4)
- [outcome](#outcome) (2)
- [query_snapshots](#querysnapshots) (1)
- [session](#session) (6)
- [shuttle](#shuttle) (1)

## academic

- `pub struct ScheduleData`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/academic.rs:11</sub>
    - `terms: Vec<Term>`  <sub>:12</sub>
    - `weeks: Vec<Week>`  <sub>:13</sub>
    - `term_id: String`  <sub>:14</sub>
    - `week_number: i32`  <sub>:15</sub>
    - `courses: Vec<CourseMeeting>`  <sub>:16</sub>
    - `exams: Vec<Exam>`  <sub>:17</sub>
- `pub struct ScheduleQueryInput`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/academic.rs:20</sub>
    - `term_id: Option<String>`  <sub>:21</sub>
    - `week: Option<i32>`  <sub>:22</sub>
    - `force_refresh: bool`  <sub>:23</sub>
- `pub type ScheduleOutcome = super::ReadSnapshot<ScheduleData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/academic.rs:26</sub>
- `pub struct TodayData`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/academic.rs:29</sub>
    - `date: String`  <sub>:30</sub>
    - `courses: Vec<TodayCourse>`  <sub>:31</sub>
- `pub type TodayOutcome = super::ReadSnapshot<TodayData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/academic.rs:34</sub>
- `pub struct GradeData`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/academic.rs:37</sub>
    - `term_id: String`  <sub>:38</sub>
    - `courses: Vec<GradeCourse>`  <sub>:39</sub>
    - `summary: GradeSummary`  <sub>:40</sub>
- `pub type GradeOutcome = super::ReadSnapshot<GradeData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/academic.rs:43</sub>
- `pub trait ScheduleSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/academic.rs:45</sub>
    - `fn load_schedule( &self, input: &ScheduleQueryInput, ) -> Future<Result<ScheduleOutcome, AppError>>;`  <sub>:46</sub>
- `pub trait TodaySource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/academic.rs:52</sub>
    - `fn load_today( &self, force_refresh: bool, ) -> Future<Result<TodayOutcome, AppError>>;`  <sub>:53</sub>
- `pub trait GradeSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/academic.rs:59</sub>
    - `fn load_grades( &self, term_code: Option<&str>, force_refresh: bool, ) -> Future<Result<GradeOutcome, AppError>>;`  <sub>:60</sub>
    - `fn load_grade_terms( &self, ) -> Future<Result<Vec<Term>, AppError>>;`  <sub>:65</sub>

## bhpan

- `pub trait BhpanSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/bhpan.rs:12</sub>
    - `fn load_bhpan_quota( &self, ) -> Future<Result<BhpanQuota, AppError>>;`  <sub>:13</sub>
    - `fn load_bhpan_roots( &self, kind: BhpanRootKind, ) -> Future<Result<Vec<BhpanItem>, AppError>>;`  <sub>:17</sub>
    - `fn list_bhpan_dir( &self, folder_id: &str, scope: BhpanScope, ) -> Future<Result<BhpanDirListing, AppError>>;`  <sub>:22</sub>
    - `fn stat_bhpan_dir( &self, folder_id: &str, scope: BhpanScope, ) -> Future<Result<BhpanDirSize, AppError>>;`  <sub>:28</sub>
    - `fn search_bhpan_files( &self, query: &str, scope_folder_id: Option<&str>, ) -> Future<Result<BhpanSearchResult, AppError>>;`  <sub>:34</sub>
    - `fn suggest_bhpan_name( &self, parent_id: &str, name: &str, ) -> Future<Result<String, AppError>>;`  <sub>:40</sub>
    - `fn open_bhpan_share( &self, share_id: &str, password: Option<&str>, ) -> Future<Result<BhpanReceivedShare, AppError>>;`  <sub>:46</sub>
    - `fn download_bhpan_file( &self, item_id: &str, scope: BhpanScope, ) -> Future<Result<BhpanDownloadBytes, AppError>>;`  <sub>:52</sub>
- `pub trait BhpanMutationSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/bhpan.rs:59</sub>
    - `fn create_bhpan_dir( &self, parent_id: &str, name: &str, ) -> Future<MutationOutcome>;`  <sub>:60</sub>
    - `fn rename_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, new_name: &str, ) -> Future<MutationOutcome>;`  <sub>:66</sub>
    - `fn move_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, ) -> Future<MutationOutcome>;`  <sub>:73</sub>
    - `fn copy_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, from_share: bool, ) -> Future<MutationOutcome>;`  <sub>:80</sub>
    - `fn delete_bhpan_item( &self, item_id: &str, kind: BhpanItemKind, ) -> Future<MutationOutcome>;`  <sub>:88</sub>
    - `fn upload_bhpan_file( &self, parent_id: &str, scope: BhpanScope, name: &str, bytes: Vec<u8>, ) -> Future<MutationOutcome>;`  <sub>:94</sub>

## bykc

- `pub trait BykcSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/bykc.rs:4</sub>
    - `fn load_bykc( &self, force: bool, ) -> Future<Result<BykcOutcome, AppError>>;`  <sub>:5</sub>
    - `fn load_bykc_chosen( &self, force: bool, ) -> Future<Result<BykcChosenOutcome, AppError>>;`  <sub>:9</sub>
    - `fn load_bykc_statistics( &self, force: bool, ) -> Future<Result<BykcStatisticsOutcome, AppError>>;`  <sub>:13</sub>
- `pub type BykcOutcome = DataOutcome<crate::features::bykc::Catalog>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/bykc.rs:19</sub>
- `pub type BykcChosenOutcome = DataOutcome<crate::features::bykc::ChosenCourses>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/bykc.rs:21</sub>
- `pub type BykcStatisticsOutcome = DataOutcome<crate::features::bykc::LearningStatistics>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/bykc.rs:23</sub>

## campus_activities

- `pub type CampusActivitiesOutcome = super::ReadSnapshot<CampusActivities>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/campus_activities.rs:4</sub>
- `pub trait CampusActivitiesSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/campus_activities.rs:6</sub>
    - `fn load_campus_activities( &self, page: i32, force: bool, ) -> Future<Result<CampusActivitiesOutcome, AppError>>;`  <sub>:7</sub>

## campus_card

- `pub trait CampusCardBalanceSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/campus_card.rs:3</sub>
    - `fn campus_card_balance( &self, ) -> Future<Result<CampusCardBalance, AppError>>;`  <sub>:4</sub>

## career

- `pub type CareerEventsOutcome = super::ReadSnapshot<CareerEvents>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/career.rs:4</sub>
- `pub trait CareerEventsSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/career.rs:6</sub>
    - `fn load_career_events( &self, month: &str, force: bool, ) -> Future<Result<CareerEventsOutcome, AppError>>;`  <sub>:7</sub>

## cgyy

- `pub enum CgyyQuery`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/cgyy.rs:5</sub>
- `pub enum CgyyData`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/cgyy.rs:15</sub>
- `pub trait CgyySource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/cgyy.rs:23</sub>
    - `fn load_cgyy( &self, query: CgyyQuery, force: bool, ) -> Future<Result<CgyyOutcome, AppError>>;`  <sub>:24</sub>
- `pub type CgyyOutcome = DataOutcome<CgyyData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/cgyy.rs:31</sub>
- `pub trait CgyyMutationSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/cgyy.rs:33</sub>
    - `fn execute_cgyy( &self, command: crate::features::cgyy_booking::CgyyCommand, ) -> impl std::future::Future<`  <sub>:34</sub>

## checkin

- `pub struct CheckInData`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/checkin.rs:7</sub>
    - `date: String` — School-local date, yyyy-MM-dd.  <sub>:9</sub>
    - `courses: Vec<CheckInCourse>`  <sub>:10</sub>
- `pub type CheckInOutcome = super::ReadSnapshot<CheckInData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/checkin.rs:13</sub>
- `pub struct CheckInLoadProgress`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/checkin.rs:17</sub>
    - `phase: String`  <sub>:18</sub>
    - `elapsed_ms: Option<u128>`  <sub>:19</sub>
    - `stages: Vec<CheckInLoadStage>`  <sub>:20</sub>
- `pub struct CheckInLoadStage`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/checkin.rs:24</sub>
    - `phase: String`  <sub>:25</sub>
    - `milliseconds: u128`  <sub>:26</sub>
- `pub trait CheckInSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/checkin.rs:29</sub>
    - `fn checkin_load_progress(&self) -> CheckInLoadProgress;`  <sub>:30</sub>
    - `fn load_checkin( &self, force_refresh: bool, ) -> Future<Result<CheckInOutcome, AppError>>;`  <sub>:31</sub>
    - `fn load_checkin_on_date( &self, date: Option<String>, force_refresh: bool, ) -> Future<Result<CheckInOutcome, AppError>>;`  <sub>:35</sub>
- `pub trait CheckInQrSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/checkin.rs:42</sub>
    - `fn prepare_checkin_qr( &self, course_id: &str, revalidate_course: bool, offset_ms: u32, ) -> Future<Result<CheckInQrTicket, AppError>>;`  <sub>:43</sub>

## classroom

- `pub struct ClassroomQueryInput`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/classroom.rs:7</sub>
    - `campus: i32`  <sub>:8</sub>
    - `date: String`  <sub>:9</sub>
    - `force_refresh: bool`  <sub>:10</sub>
    - `search: String`  <sub>:11</sub>
    - `section: i32`  <sub>:12</sub>
    - `minimum_free_sections: i32`  <sub>:13</sub>
    - `minimum_consecutive_sections: i32`  <sub>:14</sub>
    - `building: Option<String>`  <sub>:15</sub>
    - `sort: Sort`  <sub>:16</sub>
- `pub type ClassroomOutcome = super::ReadSnapshot<FilterResult>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/classroom.rs:19</sub>
- `pub trait ClassroomSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/classroom.rs:21</sub>
    - `fn load_classrooms( &self, input: &ClassroomQueryInput, ) -> Future<Result<ClassroomOutcome, AppError>>;`  <sub>:22</sub>

## cloud_print

- `pub trait CloudPrintSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/cloud_print.rs:9</sub>
    - `fn load_cloud_print_jobs( &self, ) -> Future<Result<Vec<CloudPrintJob>, AppError>>;`  <sub>:10</sub>
    - `fn load_cloud_print_preview( &self, job_id: &str, raw_create_time: &str, page: u32, ) -> Future<Result<CloudPrintPreview, AppError>>;`  <sub>:14</sub>
    - `fn load_cloud_print_stations( &self, ) -> Future<Result<Vec<CloudPrintStation>, AppError>>;`  <sub>:21</sub>
- `pub trait CloudPrintMutationSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/cloud_print.rs:26</sub>
    - `fn upload_cloud_print_file( &self, name: &str, bytes: Vec<u8>, options: CloudPrintOptions, ) -> Future<MutationOutcome>;`  <sub>:27</sub>
    - `fn delete_cloud_print_job( &self, job_id: &str, ) -> Future<MutationOutcome>;`  <sub>:34</sub>

## evaluation

- `pub type TeachingEvaluationOutcome = ReadSnapshot<TeachingEvaluationReport>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/evaluation.rs:3</sub>
- `pub trait TeachingEvaluationSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/evaluation.rs:5</sub>
    - `fn load_teaching_evaluation( &self, force_refresh: bool, ) -> Future<Result<TeachingEvaluationOutcome, AppError>>;`  <sub>:6</sub>

## exercise

- `pub trait ExerciseSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/exercise.rs:2</sub>
    - `fn exercise_counts( &self, ) -> Future<Result<ExerciseCounts, AppError>>;`  <sub>:3</sub>

## finance

- `pub trait FinanceIncomeSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/finance.rs:3</sub>
    - `fn finance_incomes( &self, ) -> Future<Result<FinanceIncomeReport, AppError>>;`  <sub>:4</sub>

## graduate

- `pub enum GraduatePart`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/graduate.rs:5</sub>
- `pub trait GraduateSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/graduate.rs:10</sub>
    - `fn load_graduate( &self, force: bool, ) -> Future<Result<GraduateOutcome, AppError>>;`  <sub>:11</sub>
    - `fn load_graduate_execution( &self, force: bool, ) -> Future<Result<GraduateOutcome, AppError>> {…}` — Execution-report-only read. Existing fakes may delegate to Report; real  <sub>:17</sub>
    - `fn load_graduate_part( &self, part: GraduatePart, force: bool, ) -> Future<Result<GraduateOutcome, AppError>>;`  <sub>:23</sub>
- `pub type GraduateOutcome = DataOutcome<crate::features::graduate::AcademicData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/graduate.rs:30</sub>

## homework

- `pub type HomeworkOutcome = ReadSnapshot<HomeworkData>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/homework.rs:4</sub>
- `pub trait HomeworkSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/homework.rs:6</sub>
    - `fn load_homework( &self, force: bool, ) -> Future<Result<HomeworkOutcome, AppError>>;`  <sub>:7</sub>
    - `fn load_homework_detail( &self, id: &str, force: bool, ) -> Future<Result<HomeworkDetailOutcome, AppError>>;`  <sub>:11</sub>
- `pub type HomeworkDetailOutcome = ReadSnapshot<crate::features::homework::HomeworkDetail>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/homework.rs:18</sub>

## homework_submission

- `pub trait HomeworkSubmissionSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/homework_submission.rs:9</sub>
    - `fn configure_homework_recovery(&self, _root: &str) -> Result<(), AppError> {…}` — Trusted application-private directory only; never a caller-selected document path.  <sub>:11</sub>
    - `fn pending_homework_submissions( &self, ) -> Future<Result<Vec<HomeworkPendingSubmission>, AppError>>`  <sub>:14</sub>
    - `fn homework_capabilities( &self, _id: &str, ) -> Future<Vec<HomeworkCapabilityEvidence>> {…}`  <sub>:20</sub>
    - `fn homework_workspace( &self, id: &str, ) -> Future<Result<HomeworkWorkspace, AppError>>;`  <sub>:33</sub>
    - `fn upload_homework_file( &self, id: &str, name: &str, bytes: Vec<u8>, ) -> Future<Result<HomeworkUploadReceipt, AppError>>;`  <sub>:37</sub>
    - `fn submit_homework_file( &self, handle: &str, confirmed: bool, ) -> Future<MutationOutcome>;`  <sub>:43</sub>
    - `fn download_homework_file( &self, id: &str, attachment_id: &str, ) -> Future<Result<HomeworkDownload, AppError>>;`  <sub>:48</sub>
    - `fn reconcile_homework_file( &self, handle: &str, ) -> Future<MutationOutcome>;`  <sub>:53</sub>

## learning

- `pub trait LearningCourseSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/learning.rs:6</sub>
    - `fn learning_courses( &self, force: bool, ) -> Future<Result<DataOutcome<Vec<LearningCourse>>, AppError>>;`  <sub>:7</sub>
- `pub trait CourseAnnouncementSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/learning.rs:13</sub>
    - `fn course_announcements( &self, course: &str, force: bool, ) -> Future<Result<DataOutcome<Vec<CourseAnnouncement>>, AppError>>;`  <sub>:14</sub>
    - `fn course_announcement_detail( &self, course: &str, id: &str, ) -> Future<Result<CourseAnnouncementDetail, AppError>>;`  <sub>:19</sub>
    - `fn course_announcement_attachment( &self, course: &str, id: &str, file: &str, ) -> Future<Result<LearningDownload, AppError>>;`  <sub>:24</sub>
- `pub trait CourseResourceSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/learning.rs:32</sub>
    - `fn course_resources( &self, course: &str, folder: Option<&str>, page: u32, force: bool, ) -> Future<Result<DataOutcome<CourseResourcePage>, AppError>>;`  <sub>:33</sub>
    - `fn course_resource_download( &self, course: &str, folder: Option<&str>, page: u32, id: &str, ) -> Future<Result<LearningDownload, AppError>>;`  <sub>:40</sub>
- `pub trait CourseAssessmentSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/learning.rs:49</sub>
    - `fn course_assessments( &self, course: &str, force: bool, ) -> Future<Result<DataOutcome<Vec<CourseAssessment>>, AppError>>;`  <sub>:50</sub>
- `pub trait CourseLearningContextSource: Send + Sync` — Additional contextual queries; original independent source traits remain compatible.
  <sub>trait · rust/crates/ginkgo_domain/src/ports/learning.rs:58</sub>
    - `fn course_learning_columns( &self, course: &str, force: bool, ) -> Future<Result<DataOutcome<Vec<LearningColumn>>, AppError>>;`  <sub>:59</sub>
    - `fn course_announcements_in( &self, course: &str, column: &str, force: bool, ) -> Future<Result<DataOutcome<Vec<CourseAnnouncement>>, AppError>>;`  <sub>:64</sub>
    - `fn course_announcement_detail_in( &self, course: &str, column: &str, id: &str, ) -> Future<Result<CourseAnnouncementDetail, AppError>>;`  <sub>:70</sub>
    - `fn course_announcement_attachment_in( &self, course: &str, column: &str, id: &str, file: &str, ) -> Future<Result<LearningDownload, AppError>>;`  <sub>:76</sub>
    - `fn course_assessments_in( &self, course: &str, column: &str, force: bool, ) -> Future<Result<DataOutcome<Vec<CourseAssessment>>, AppError>>;`  <sub>:83</sub>
    - `fn course_resources_at( &self, course: &str, path: &[String], page: u32, force: bool, ) -> Future<Result<DataOutcome<CourseResourcePage>, AppError>>;`  <sub>:89</sub>
    - `fn course_resource_download_at( &self, course: &str, path: &[String], page: u32, id: &str, ) -> Future<Result<LearningDownload, AppError>>;`  <sub>:96</sub>
    - `fn course_learning_capabilities( &self, course: &str, ) -> Future<Result<LearningCapabilities, AppError>>;`  <sub>:103</sub>

## library

- `pub type LibraryVenuesOutcome = super::ReadSnapshot<Vec<LibraryVenue>>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/library.rs:12</sub>
- `pub type LibraryBookingsOutcome = super::ReadSnapshot<Vec<LibraryBooking>>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/library.rs:14</sub>
- `pub type LibraryHistoryOutcome = super::ReadSnapshot<crate::features::library::LibraryHistoryPage>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/library.rs:16</sub>
- `pub trait LibrarySource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/library.rs:18</sub>
    - `fn load_library_history( &self, page: i32, force_refresh: bool, ) -> Future<Result<LibraryHistoryOutcome, AppError>>;`  <sub>:19</sub>
    - `fn load_library_venues( &self, force_refresh: bool, ) -> Future<Result<LibraryVenuesOutcome, AppError>>;`  <sub>:24</sub>
    - `fn load_library_areas( &self, library_id: &str, ) -> Future<Result<Vec<LibraryArea>, AppError>>;`  <sub>:28</sub>
    - `fn load_library_slots( &self, area_id: &str, ) -> Future<Result<Vec<LibrarySlot>, AppError>>;`  <sub>:32</sub>
    - `fn load_library_seats( &self, area_id: &str, slot_id: &str, day: &str, start: &str, end: &str, ) -> Future<Result<Vec<LibrarySeat>, AppError>>;`  <sub>:36</sub>
    - `fn load_library_bookings( &self, force_refresh: bool, ) -> Future<Result<LibraryBookingsOutcome, AppError>>;`  <sub>:44</sub>
    - `fn resolve_library_qr( &self, raw: &str, ) -> Future<Result<LibraryQrResolution, AppError>>;`  <sub>:48</sub>
- `pub trait LibraryMutationSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/library.rs:54</sub>
    - `fn reserve_library_seat( &self, area_id: &str, seat_id: &str, slot: LibrarySlot, ) -> Future<MutationOutcome>;`  <sub>:55</sub>
    - `fn perform_library_action( &self, booking_id: &str, action: &str, ) -> Future<MutationOutcome>;`  <sub>:61</sub>

## library_books

- `pub trait LibraryCatalogSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/library_books.rs:8</sub>
    - `fn search_books( &self, query: String, page: i64, sort: String, descending: bool, ) -> Future<Result<BookPage, AppError>>;` — `sort` is one of [`SORT_FIELDS`]; `descending` maps to `sortType`.  <sub>:10</sub>
    - `fn book_holdings( &self, bib_id: String, ) -> Future<Result<Vec<BookHolding>, AppError>>;`  <sub>:18</sub>
- `pub const QUERY_MAX_CHARS: usize = 80;` — Caller-supplied search bounds. The service clamps instead of trusting the
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:26</sub>
- `pub const PAGE_MIN: i64 = 1;`
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:27</sub>
- `pub const PAGE_MAX: i64 = 100;`
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:28</sub>
- `pub const PAGE_SIZE: i64 = 20;`
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:29</sub>
- `pub const SORT_FIELDS: [&str; 3] = ["relevance", "pub_year", "title"];` — Sort fields confirmed against the live endpoint (2026-10-23): each one
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:33</sub>
- `pub const DEFAULT_SORT: &str = "relevance";`
  <sub>const · rust/crates/ginkgo_domain/src/ports/library_books.rs:34</sub>

## library_loans

- `pub trait LibraryLoansSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/library_loans.rs:3</sub>
    - `fn library_loans( &self, page: u32, ) -> Future<Result<LibraryLoanPage, AppError>>;`  <sub>:4</sub>

## library_stats

- `pub type LibraryStatsOutcome = super::ReadSnapshot<Vec<CampusStats>>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/library_stats.rs:3</sub>
- `pub trait LibraryStatsSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/library_stats.rs:5</sub>
    - `fn load_library_stats( &self, force: bool, ) -> Future<Result<LibraryStatsOutcome, AppError>>;`  <sub>:6</sub>

## network_account

- `pub trait NetworkAccountSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/network_account.rs:3</sub>
    - `fn network_account( &self, ) -> Future<Result<NetworkAccountReport, AppError>>;`  <sub>:4</sub>

## notices

- `pub trait NoticeSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/notices.rs:4</sub>
    - `fn load_notices( &self, force: bool, ) -> Future<Result<NoticesOutcome, AppError>>;`  <sub>:5</sub>
- `pub type NoticesOutcome = ReadSnapshot<Vec<crate::features::notices::Notice>>;`
  <sub>type · rust/crates/ginkgo_domain/src/ports/notices.rs:11</sub>
- `pub enum Department`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/notices.rs:14</sub>
- `pub trait DepartmentNoticeSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/notices.rs:21</sub>
    - `fn department_notices( &self, department: Department, force: bool, ) -> Future<Result<NoticesOutcome, AppError>>;`  <sub>:22</sub>

## outcome

- `pub struct DataOutcome<T>`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/outcome.rs:4</sub>
    - `data: T`  <sub>:5</sub>
    - `failure: Option<AppError>`  <sub>:6</sub>
- `pub struct ReadSnapshot<T>`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/outcome.rs:10</sub>
    - `data: T`  <sub>:11</sub>
    - `fetched_at: String`  <sub>:12</sub>
    - `from_cache: bool`  <sub>:13</sub>
    - `stale: bool`  <sub>:14</sub>
    - `failure: Option<AppError>`  <sub>:15</sub>

## query_snapshots

- `pub trait LearningSnapshotSource: Send + Sync` — Optional private learning-query archives, never credentials or downloaded files.
  <sub>trait · rust/crates/ginkgo_domain/src/ports/query_snapshots.rs:3</sub>
    - `fn export_learning_snapshots(&self) -> Result<Vec<u8>, crate::AppError>;`  <sub>:4</sub>
    - `fn import_learning_snapshots(&self, bytes: &[u8]) -> Result<u32, crate::AppError>;` — Caller must already have authenticated the current account. Never logs in.  <sub>:6</sub>

## session

- `pub enum RoutePreference`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/session.rs:9</sub>
- `pub struct SessionStatus`
  <sub>struct · rust/crates/ginkgo_domain/src/ports/session.rs:16</sub>
    - `account: Option<String>`  <sub>:17</sub>
    - `profile: Option<UserProfile>`  <sub>:18</sub>
    - `route: RoutePreference`  <sub>:19</sub>
- `pub enum SessionOutcome`
  <sub>enum · rust/crates/ginkgo_domain/src/ports/session.rs:23</sub>
- `pub fn signed_in(&self) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/ports/session.rs:33</sub>
- `pub struct LoginChallengeData` — Transient image bytes; never persisted or used as an identity proof.
  <sub>struct · rust/crates/ginkgo_domain/src/ports/session.rs:40</sub>
    - `challenge_id: String`  <sub>:41</sub>
    - `challenge_type: String`  <sub>:42</sub>
    - `text_supported: bool`  <sub>:43</sub>
    - `image: Vec<u8>`  <sub>:44</sub>
- `pub trait SessionSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/session.rs:47</sub>
    - `fn login_challenge( &self, _expected_id: Option<&str>, _refresh: bool, ) -> Future<Result<LoginChallengeData, AppError>> {…}`  <sub>:48</sub>
    - `fn gateway_challenge( &self, _expected_id: Option<&str>, _refresh: bool, ) -> Future<Result<Option<LoginChallengeData>, AppError>>`  <sub>:56</sub>
    - `fn resume_gateway_login( &self, _expected_id: &str, _answer: &str, ) -> Future<Result<(), AppError>> {…}`  <sub>:64</sub>
    - `fn status(&self) -> SessionStatus;`  <sub>:72</sub>
    - `fn verified_route(&self) -> Option<RoutePreference> {…}` — Last route on which this identity was confirmed, not a reachability test.  <sub>:74</sub>
    - `fn switch_verified_route( &self, _preference: RoutePreference, ) -> Future<Result<(), AppError>> {…}`  <sub>:77</sub>
    - `fn set_route(&self, preference: RoutePreference);`  <sub>:83</sub>
    - `fn apply_route_change( &self, preference: RoutePreference, ) -> Future<Result<(), AppError>> {…}`  <sub>:84</sub>
    - `fn sign_in( &self, account: &str, password: &str, captcha: Option<&str>, remember: bool, ) -> Future<Result<SessionOutcome, AppError>>;`  <sub>:93</sub>
    - `fn restore(&self) -> Future<Result<SessionOutcome, AppError>>;`  <sub>:100</sub>
    - `fn sign_out(&self) -> Future<()>;` — Revoke the in-memory session: identity, cookies and snapshots.  <sub>:107</sub>
    - `fn purge_credentials(&self) -> Future<()>;` — Remove every saved password. Local platform storage; may block.  <sub>:109</sub>
    - `fn saved_credential( &self, ) -> Future<Result<Option<(String, String)>, AppError>> {…}` — Read the single saved credential serialized with vault purges/writes.  <sub>:111</sub>
    - `fn clear_snapshots(&self);`  <sub>:116</sub>
    - `fn account(&self) -> Result<String, AppError>;`  <sub>:117</sub>

## shuttle

- `pub trait ShuttleSource: Send + Sync`
  <sub>trait · rust/crates/ginkgo_domain/src/ports/shuttle.rs:5</sub>
    - `fn load_shuttle_timetable( &self, ) -> Future<Result<ShuttleTimetable, AppError>>;`  <sub>:6</sub>
