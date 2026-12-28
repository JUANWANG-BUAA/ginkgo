# 上游服务（ginkgo_upstream::services）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
业务会话、token、查询缓存与协议时序。

## 目录

- [background_session](#backgroundsession) (2)
- [cache](#cache) (16)
- [campus_activities_service](#campusactivitiesservice) (1)
- [career_service](#careerservice) (1)
- [booking_flow](#bookingflow) (4)
- [mod](#mod) (1)
- [protocol](#protocol) (12)
- [safety](#safety) (9)
- [cgyy_service](#cgyyservice) (1)
- [checkin_service](#checkinservice) (3)
- [demo_campus](#democampus) (10)
- [demo_checkin](#democheckin) (3)
- [demo_grades](#demogrades) (2)
- [demo_homework](#demohomework) (2)
- [demo_library](#demolibrary) (3)
- [demo_repository](#demorepository) (4)
- [demo_schedule](#demoschedule) (2)
- [demo_today](#demotoday) (2)
- [homework_service](#homeworkservice) (2)
- [capabilities](#capabilities) (1)
- [journal](#journal) (13)
- [homework_submission_service](#homeworksubmissionservice) (1)
- [learning_service](#learningservice) (7)
- [library_service](#libraryservice) (2)
- [library_stats_service](#librarystatsservice) (1)
- [mod](#mod) (2)
- [module_state](#modulestate) (15)
- [public_client](#publicclient) (13)
- [recovery](#recovery) (16)
- [mod](#mod) (4)
- [schedule](#schedule) (4)
- [gateway](#gateway) (3)
- [session_service](#sessionservice) (37)
- [snapshots](#snapshots) (10)
- [updates_service](#updatesservice) (2)

## background_session

- `pub fn owner_key(account: &str) -> String {…}` — Opaque local ownership key, not encryption or an authentication proof.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/background_session.rs:11</sub>
- `pub fn from_snapshot<T: HttpTransport + Send + Sync>( transport: T, snapshot: PersistedSession, expected_owner: &str, ) -> Result<SchoolClient<T, MemoryVault>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/background_session.rs:15</sub>

## cache

- `pub(crate) const CACHE_TTL: Duration = Duration::from_secs(300);`
  <sub>const · rust/crates/ginkgo_upstream/src/services/cache.rs:11</sub>
- `pub(crate) struct Timed<T>`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/cache.rs:14</sub>
    - `fetched_at: Instant`  <sub>:15</sub>
    - `timestamp: String`  <sub>:16</sub>
    - `value: T`  <sub>:17</sub>
    - `restored: bool` — Restored disk values never count as a fresh network/cache success.  <sub>:19</sub>
- `pub(crate) fn age(&self) -> Duration {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:31</sub>
- `pub(crate) struct SnapshotCache<K, V>`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/cache.rs:36</sub>
- `pub fn fresh(&self, key: &K) -> Option<&Timed<V>> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:59</sub>
- `pub fn any(&self, key: &K) -> Option<&Timed<V>> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:65</sub>
- `pub fn begin(&mut self, key: &K) -> u64 {…}` — Issue the writer ticket for a new request on this key. Call it before
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:71</sub>
- `pub(crate) fn release_ticket(&mut self, key: &K, ticket: u64) {…}` — Explicitly release a writer ticket when a caller abandons or migrates
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:89</sub>
- `pub fn insert_if_current(&mut self, key: K, ticket: u64, value: V) -> String {…}` — Insert only when no newer request for the same key has started. The
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:101</sub>
- `pub(super) fn entries(&self) -> impl Iterator<Item = (&K, &Timed<V>)> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:142</sub>
- `pub(super) fn restore(&mut self, key: K, value: V, timestamp: String, age: Duration) {…}` — Rebind only after archive validation and current authenticated-owner checks.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:148</sub>
- `pub fn clear(&mut self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:159</sub>
- `pub fn resolve_current( &mut self, key: K, ticket: u64, result: Result<V, crate::AppError>, ) -> Result<super::DataOutcome<V>, crate::AppError> {…}` — Replace on success, including an empty value, unless a newer request
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:169</sub>
- `pub(crate) async fn read_with_snapshot<K, V, F>( cache: &crate::foundation::mutex::Mutex<SnapshotCache<K, V>>, key: K, force: bool, read: F, ) -> Result<ginkgo_domain::ports::ReadSnapshot<V>, crate::AppError>`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:203</sub>
- `pub(crate) async fn read_with_snapshot_checked<K, V, F, G>( cache: &crate::foundation::mutex::Mutex<SnapshotCache<K, V>>, key: K, force: bool, read: F, check: G, ) -> Result<ginkgo_domain::ports::ReadSnapshot<V>, crate::AppError>`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:217</sub>
- `pub(crate) fn now_shanghai() -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cache.rs:276</sub>

## campus_activities_service

- `pub(crate) type CampusActivitiesCache = SnapshotCache<String, CampusActivities>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/campus_activities_service.rs:9</sub>

## career_service

- `pub(crate) type CareerEventsCache = SnapshotCache<String, CareerEvents>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/career_service.rs:9</sub>

## booking_flow

- `pub(super) async fn booking_options( &self, owner: &AccountOwner, site_id: i64, date: &str, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/booking_flow.rs:23</sub>
- `pub(super) async fn prepare_booking( &self, owner: &AccountOwner, booking: BookingRequest, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/booking_flow.rs:68</sub>
- `pub(super) async fn submit_booking( &self, owner: &AccountOwner, id: &str, x: f64, width: Option<f64>, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/booking_flow.rs:166</sub>
- `pub(super) async fn cancel_booking( &self, owner: &AccountOwner, order_id: i64, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/booking_flow.rs:322</sub>

## mod

- `pub(crate) struct BookingContext`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/mod.rs:14</sub>
    - `id: String`  <sub>:15</sub>
    - `owner: AccountOwner`  <sub>:16</sub>
    - `booking: BookingRequest`  <sub>:17</sub>
    - `selections: String` — Signed `reservationOrderJson` produced from the prepare-day response.  <sub>:19</sub>
    - `reservation_token: String` — Day `token` (order token) that the draft and captcha were built with.  <sub>:21</sub>
    - `week_start: String` — Draft `weekStartDate` taken from the day response; empty means omit.  <sub>:23</sub>
    - `trade_no: String` — Draft trade number, kept only to compare the submit response.  <sub>:25</sub>
    - `captcha_token: String`  <sub>:26</sub>
    - `secret: String`  <sub>:27</sub>
    - `created: Instant`  <sub>:28</sub>

## protocol

- `pub(super) fn number(v: &Value) -> Option<i64> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:11</sub>
- `pub(super) fn text(v: &Value) -> Option<&str> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:15</sub>
- `pub(super) fn data(value: &Value) -> Result<&Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:19</sub>
- `pub(super) fn validate(booking: &BookingRequest) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:23</sub>
- `pub(super) fn choices(value: &Value, date: &str) -> Result<Vec<BookingChoice>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:54</sub>
- `pub(super) fn selections(value: &Value, booking: &BookingRequest) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:84</sub>
- `pub(super) fn purposes(value: &Value) -> Vec<Purpose> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:109</sub>
- `pub(super) fn fallback_purposes() -> Vec<Purpose> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:140</sub>
- `pub(super) fn base_form(context: &BookingContext) -> BTreeMap<String, String> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:162</sub>
- `pub(super) fn encrypt(text: &str, secret: &str) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:177</sub>
- `pub(super) fn protocol_point(offset: f64, width: Option<f64>) -> Result<String, AppError> {…}` — Upstream captcha coordinate: `310 * offset / width` (§6B.1). Raw device or
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:205</sub>
- `pub(super) fn trade_matches(draft: &str, response: &str, row: &Value) -> bool {…}` — A trade number only narrows the match when both sides report one; an absent
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/protocol.rs:225</sub>

## safety

- `pub(crate) struct BookingSafety`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:14</sub>
    - `pending: bool`  <sub>:15</sub>
    - `review: Option<ReviewCredential>`  <sub>:16</sub>
- `pub(crate) struct ReviewCredential`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:19</sub>
    - `id: String`  <sub>:20</sub>
    - `created: Instant`  <sub>:21</sub>
- `pub(super) fn booking_pending(&self, owner: &AccountOwner) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:26</sub>
- `pub(super) fn clear_cgyy_snapshots_for_owner( &self, owner: &AccountOwner, ) -> Result<(), AppError> {…}` — Atomically verify `owner` under Level 2 (`identity`) before clearing
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:36</sub>
- `pub(super) fn set_booking_pending( &self, owner: &AccountOwner, pending: bool, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:53</sub>
- `pub(super) fn booking_failure( &self, owner: &AccountOwner, error: AppError, ) -> CgyyActionResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:78</sub>
- `pub(crate) async fn load_booking_read( &self, owner: &AccountOwner, kind: &str, site: i64, date: &str, ) -> Result<(Value, String), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:99</sub>
- `pub(super) async fn review_booking( &self, owner: &AccountOwner, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:137</sub>
- `pub(super) fn acknowledge_booking( &self, owner: &AccountOwner, id: &str, ) -> Result<CgyyActionResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/safety.rs:179</sub>

## cgyy_service

- `pub(super) async fn cgyy_token(&self, renew: bool) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/cgyy_service.rs:10</sub>

## checkin_service

- `pub(crate) struct CheckInProgress` — Local timing only: no account, URLs, cookies, course names or session IDs.
  <sub>struct · rust/crates/ginkgo_upstream/src/services/checkin_service.rs:25</sub>
- `pub(crate) fn checkin_day_gate(&self, date: &str) -> std::sync::Arc<tokio::sync::Mutex<()>> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/checkin_service.rs:33</sub>
- `pub async fn fetch_checkin_timestamp(&self) -> Result<String, AppError> {…}` — Read-only upstream server timestamp for building QR check-in payloads.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/checkin_service.rs:146</sub>

## demo_campus

- `pub fn load_demo_bykc() -> Result<crate::codecs::bykc::Catalog, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:4</sub>
- `pub fn load_demo_bykc_chosen() -> Result<crate::codecs::bykc::ChosenCourses, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:17</sub>
- `pub fn load_demo_bykc_statistics() -> Result<crate::codecs::bykc::LearningStatistics, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:34</sub>
- `pub fn load_demo_graduate() -> Result<crate::codecs::graduate::AcademicData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:42</sub>
- `pub fn load_demo_notices() -> Result<Vec<crate::codecs::notices::Notice>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:53</sub>
- `pub fn load_demo_cgyy(kind: String) -> Result<CgyyData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:67</sub>
- `pub fn graduate_status() -> Result<crate::codecs::graduate::AcademicData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:94</sub>
- `pub fn library_history(page: i32) -> Result<crate::codecs::library::LibraryHistoryPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:103</sub>
- `pub fn library_stats() -> Result<Vec<crate::codecs::library_stats::CampusStats>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:118</sub>
- `pub fn campus_card_balance() -> ginkgo_domain::features::campus_card::CampusCardBalance {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_campus.rs:130</sub>

## demo_checkin

- `pub struct DemoCheckIn`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_checkin.rs:8</sub>
    - `date: String`  <sub>:9</sub>
    - `courses: Vec<CheckInCourse>`  <sub>:10</sub>
- `pub fn load() -> Result<DemoCheckIn, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_checkin.rs:13</sub>
- `pub fn prepare_qr( course_id: &str, ) -> Result<ginkgo_domain::features::checkin::CheckInQrTicket, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_checkin.rs:29</sub>

## demo_grades

- `pub struct DemoGrades`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_grades.rs:8</sub>
    - `term_id: String`  <sub>:9</sub>
    - `courses: Vec<GradeCourse>`  <sub>:10</sub>
    - `summary: GradeSummary`  <sub>:11</sub>
- `pub fn load() -> Result<DemoGrades, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_grades.rs:14</sub>

## demo_homework

- `pub struct DemoHomework`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_homework.rs:8</sub>
    - `term_name: String`  <sub>:9</sub>
    - `term_code: String`  <sub>:10</sub>
    - `page: HomeworkPage`  <sub>:11</sub>
- `pub fn load() -> Result<DemoHomework, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_homework.rs:14</sub>

## demo_library

- `pub struct DemoLibrary`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_library.rs:12</sub>
    - `venues: Vec<LibraryVenue>`  <sub>:13</sub>
    - `areas: Vec<LibraryArea>`  <sub>:14</sub>
    - `slots: Vec<LibrarySlot>`  <sub>:15</sub>
    - `seats: Vec<LibrarySeat>`  <sub>:16</sub>
    - `bookings: Vec<LibraryBooking>`  <sub>:17</sub>
- `pub fn load() -> Result<DemoLibrary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_library.rs:46</sub>
- `pub fn resolve_qr(raw: &str) -> Result<LibraryQrResolution, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_library.rs:56</sub>

## demo_repository

- `pub struct DemoRepository`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_repository.rs:15</sub>
- `pub struct DemoQueryResult`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_repository.rs:19</sub>
    - `result: FilterResult`  <sub>:20</sub>
    - `fetched_at: String`  <sub>:21</sub>
    - `from_cache: bool`  <sub>:22</sub>
- `pub fn query( &mut self, campus: i32, date: &str, force: bool, mut filter: FilterRequest, ) -> Result<DemoQueryResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_repository.rs:26</sub>
- `pub fn query_dates(instant: &str) -> Result<(String, String), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_repository.rs:92</sub>

## demo_schedule

- `pub struct DemoSchedule`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_schedule.rs:8</sub>
    - `terms: Vec<Term>`  <sub>:9</sub>
    - `weeks: Vec<Week>`  <sub>:10</sub>
    - `week_number: i32`  <sub>:11</sub>
    - `courses: Vec<CourseMeeting>`  <sub>:12</sub>
    - `exams: Vec<Exam>`  <sub>:13</sub>
- `pub fn load() -> Result<DemoSchedule, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_schedule.rs:16</sub>

## demo_today

- `pub struct DemoToday`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/demo_today.rs:8</sub>
    - `date: String`  <sub>:9</sub>
    - `courses: Vec<TodayCourse>`  <sub>:10</sub>
- `pub fn load() -> Result<DemoToday, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/demo_today.rs:13</sub>

## homework_service

- `pub(crate) type HomeworkCache = SnapshotCache<String, HomeworkData>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/homework_service.rs:16</sub>
- `pub(crate) type HomeworkDetailCache = SnapshotCache<String, HomeworkDetail>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/homework_service.rs:17</sub>

## capabilities

- `pub(super) async fn diagnose_homework(&self, id: &str) -> Vec<HomeworkCapabilityEvidence> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/capabilities.rs:28</sub>

## journal

- `pub(super) struct Record`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:16</sub>
- `pub(super) struct Recovered` — One validated journal row, safe to move across threads.
  <sub>struct · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:28</sub>
    - `handle: String`  <sub>:29</sub>
    - `assignment: String`  <sub>:30</sub>
    - `course: String`  <sub>:31</sub>
    - `file: String`  <sub>:32</sub>
    - `name: String`  <sub>:33</sub>
    - `size: u64`  <sub>:34</sub>
    - `baseline: u32`  <sub>:35</sub>
- `pub(super) fn prepare_root(root: &str) -> Result<PathBuf, AppError> {…}` — Disk phase of [`configure`]: validate the directory without holding a lock.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:81</sub>
- `pub(super) fn adopt_root(files: &mut HomeworkFiles, path: &Path) -> Result<(), AppError> {…}` — Memory phase of [`configure`]: adopt an already-validated root.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:91</sub>
- `pub(super) fn root_of(files: &HomeworkFiles) -> Result<PathBuf, AppError> {…}` — The configured journal root, copied so callers can do disk work unlocked.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:101</sub>
- `pub(super) fn record_path( root: &Path, account: &str, assignment: &str, ) -> Result<PathBuf, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:112</sub>
- `pub(super) fn read_records(root: &Path, owner: &(String, u64)) -> Result<Vec<Recovered>, AppError> {…}` — Rehydrate only Sent records. Ready receipts deliberately expire with process/identity.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:130</sub>
- `pub(super) fn apply_restore( files: &mut HomeworkFiles, owner: &(String, u64), recovered: Vec<Recovered>, ) -> Result<(), AppError> {…}` — Merge journal records into memory. **Memory only**: callers hold the lock
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:179</sub>
- `pub(super) fn record( files: &HomeworkFiles, handle: &str, baseline: u32, ) -> Result<Record, AppError> {…}` — Snapshot one upload into a durable record. **Memory only**, cheap.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:214</sub>
- `pub(super) fn write_record(root: &Path, account: &str, record: &Record) -> Result<(), AppError> {…}` — Persist before sending. A partial write remains as a fail-closed guard.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:235</sub>
- `pub(super) struct ClearTarget` — The facts `clear` needs, snapshotted under the lock with zero filesystem I/O
  <sub>struct · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:253</sub>
    - `root: PathBuf`  <sub>:254</sub>
    - `account: String`  <sub>:255</sub>
    - `assignment: String`  <sub>:256</sub>
    - `file: String`  <sub>:257</sub>
- `pub(super) fn clear_target(files: &HomeworkFiles, handle: &str) -> Result<ClearTarget, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:260</sub>
- `pub(super) fn clear_record( path: &Path, handle: &str, file: &str, assignment: &str, ) -> Result<(), AppError> {…}` — Delete only the exact positive-verified record, never acknowledge a negative/unknown read.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/homework_submission_service/journal.rs:272</sub>

## homework_submission_service

- `pub(crate) struct HomeworkFiles`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/homework_submission_service.rs:37</sub>

## learning_service

- `pub(super) struct ScopedKey<Q>`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/learning_service.rs:21</sub>
    - `account: String`  <sub>:22</sub>
    - `generation: u64`  <sub>:23</sub>
    - `query: Q`  <sub>:24</sub>
- `pub(super) type CourseKey = String;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/learning_service.rs:35</sub>
- `pub(super) type ColumnScopedKey = (String, Option<String>);`
  <sub>type · rust/crates/ginkgo_upstream/src/services/learning_service.rs:36</sub>
- `pub(super) type ResourceQueryKey = (String, Vec<String>, u32);`
  <sub>type · rust/crates/ginkgo_upstream/src/services/learning_service.rs:37</sub>
- `pub(crate) struct LearningSnapshots`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/learning_service.rs:40</sub>
- `pub fn clear(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/learning_service.rs:51</sub>
- `pub fn poison_events(&self) -> u64 {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/learning_service.rs:61</sub>

## library_service

- `pub(crate) fn is_library_login_error(error: &AppError) -> bool {…}` — booking.lib answers 200 with its own login-expired message; that only means
  <sub>fn · rust/crates/ginkgo_upstream/src/services/library_service.rs:35</sub>
- `pub(crate) async fn library_token(&self) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/library_service.rs:40</sub>

## library_stats_service

- `pub(crate) type LibraryStatsCache = SnapshotCache<String, Vec<CampusStats>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/library_stats_service.rs:7</sub>

## mod

- `pub fn demo_classrooms( search: String, section: i32, minimum_free_sections: i32, minimum_consecutive_sections: i32, building: Option<String>, sort: classroom::Sort, ) -> Result<classroom::FilterResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/mod.rs:44</sub>
- `pub fn demo_rules() -> Result<(school_time::SchoolDay, schedule::Snapshot), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/mod.rs:65</sub>

## module_state

- `pub(crate) struct SilentLoginLedger`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:32</sub>
- `pub(crate) struct InFlightSilentLoginGuard<'a>` — Clears `in_flight` on drop if an in-flight `silent_login()` fails or is
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:79</sub>
- `pub(crate) fn commit(mut self, account: &str, from_gen: u64, to_gen: u64) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:85</sub>
- `pub(crate) struct BhpanShareAuth` — Ephemeral per-module tokens bound to a single authenticated `(generation, route)`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:105</sub>
    - `share_id: String`  <sub>:106</sub>
    - `root_id: String`  <sub>:107</sub>
    - `token: String`  <sub>:108</sub>
- `pub(crate) struct ModuleTokens`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:122</sub>
    - `iclass: Option<IClassSession>`  <sub>:123</sub>
    - `library_token: Option<String>`  <sub>:124</sub>
    - `cgyy_token: Option<String>`  <sub>:125</sub>
    - `cgyy_booking: Option<BookingContext>`  <sub>:126</sub>
    - `graduate_schedule: bool` — UBAA remembers a successful GSMIS source for this authenticated lifetime.  <sub>:128</sub>
    - `cloud_print_cookies: Option<SessionCookies>` — Isolated in-memory print-station cookies scoped to `(generation, route)`.  <sub>:130</sub>
    - `bhpan_token: Option<String>` — Isolated in-memory AnyShare OAuth2 Bearer token scoped to `(generation, route)`.  <sub>:132</sub>
    - `bhpan_share_auth: Option<BhpanShareAuth>` — Isolated in-memory received-share link token scoped to `(generation, route)`.  <sub>:134</sub>
- `pub(crate) struct GenerationScoped<T: Default>`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:138</sub>
- `pub(crate) fn for_scope(&mut self, generation: u64, route: Option<RouteMode>) -> &mut T {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:145</sub>
- `pub(crate) struct ModuleRuntimeState`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/module_state.rs:156</sub>
    - `snapshots: ReadSnapshots`  <sub>:157</sub>
    - `tokens: Mutex<GenerationScoped<ModuleTokens>>`  <sub>:158</sub>
    - `learning_gate: tokio::sync::Mutex<()>`  <sub>:159</sub>
    - `homework_files: Mutex<HomeworkFiles>`  <sub>:160</sub>
    - `homework_file_gate: tokio::sync::Mutex<()>`  <sub>:161</sub>
    - `bykc_access: tokio::sync::Mutex<()>`  <sub>:162</sub>
    - `checkin_request_gates: Mutex<BTreeMap<String, Arc<tokio::sync::Mutex<()>>>>`  <sub>:163</sub>
    - `checkin_progress: Mutex<CheckInProgress>`  <sub>:164</sub>
    - `graduate_request_gate: tokio::sync::Mutex<()>`  <sub>:165</sub>
    - `library_login_gate: tokio::sync::Mutex<()>`  <sub>:166</sub>
    - `cgyy_token_gate: tokio::sync::Mutex<()>` — Serializes CGYY token acquisition across concurrent module reads/actions.  <sub>:168</sub>
    - `cgyy_safety: Mutex<BTreeMap<String, BookingSafety>>`  <sub>:170</sub>
    - `cgyy_mutation_gate: tokio::sync::Mutex<()>`  <sub>:171</sub>
    - `cloud_print_auth_gate: tokio::sync::Mutex<()>` — Serializes isolated cloud-print session establishment.  <sub>:173</sub>
    - `cloud_print_write_gate: tokio::sync::Mutex<()>` — Serializes non-idempotent cloud-print uploads and deletions.  <sub>:175</sub>
    - `bhpan_auth_gate: tokio::sync::Mutex<()>` — Serializes isolated Bhpan Direct OAuth2 token acquisition.  <sub>:177</sub>
    - `bhpan_write_gate: tokio::sync::Mutex<()>` — Serializes non-idempotent Bhpan mutations and uploads.  <sub>:179</sub>
    - `silent_login_links: Mutex<SilentLoginLedger>` — Bounded ledger of authorized same-account `silent_login()` generation  <sub>:183</sub>
    - `silent_login_gate: tokio::sync::Mutex<()>` — Serializes non-frozen `silent_login()` callers so sibling reads observe  <sub>:186</sub>
- `pub(crate) fn clear_caches(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:190</sub>
- `pub(crate) fn clear_checkin_progress(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:203</sub>
- `pub(crate) fn record_silent_login_transition(&self, account: &str, from_gen: u64, to_gen: u64) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:208</sub>
- `pub(crate) fn is_silent_login_chain(&self, account: &str, from_gen: u64, to_gen: u64) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:215</sub>
- `pub(crate) fn begin_in_flight_silent_login( &self, account: &str, from_gen: u64, active_route: Option<RouteMode>, started_at_ms: i64, ) -> InFlightSilentLoginGuard<'_> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:221</sub>
- `pub(crate) fn is_silent_login_chain_with_identity( &self, account: &str, from_gen: u64, to_gen: u64, active_route: Option<RouteMode>, started_at_ms: i64, ) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:240</sub>
- `pub(crate) fn poison_events(&self) -> u64 {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/module_state.rs:264</sub>

## public_client

- `pub struct PublicClient<T: HttpTransport>` — Anonymous public campus client with zero credential vault or account state.
  <sub>struct · rust/crates/ginkgo_upstream/src/services/public_client.rs:66</sub>
- `pub fn new(transport: T) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:79</sub>
- `pub fn preference(&self) -> RoutePreference {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:89</sub>
- `pub fn set_route(&self, preference: RoutePreference) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:93</sub>
- `pub fn clear_caches(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:99</sub>
- `pub fn lock_poison_events(&self) -> u64 {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:103</sub>
- `pub(super) async fn load_notices_on<T: HttpTransport + Send + Sync>( session: &Session<T>, cache: &Mutex<SnapshotCache<String, Vec<Notice>>>, force: bool, ) -> Result<NoticesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:110</sub>
- `pub(super) async fn load_career_events_on<T: HttpTransport + Send + Sync>( session: &Session<T>, cache: &Mutex<CareerEventsCache>, month: &str, force: bool, ) -> Result<CareerEventsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:124</sub>
- `pub(super) async fn load_campus_activities_on<T: HttpTransport + Send + Sync>( session: &Session<T>, cache: &Mutex<CampusActivitiesCache>, page: i32, force: bool, ) -> Result<CampusActivitiesOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:141</sub>
- `pub(super) async fn load_library_stats_on<T: HttpTransport + Send + Sync>( session: &Session<T>, cache: &Mutex<LibraryStatsCache>, route: RouteMode, force: bool, ) -> Result<LibraryStatsOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:158</sub>
- `pub(super) async fn search_books_on<T: HttpTransport + Send + Sync>( session: &Session<T>, route: RouteMode, query: String, page: i64, sort: String, descending: bool, ) -> Result<BookPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:173</sub>
- `pub(super) async fn book_holdings_on<T: HttpTransport + Send + Sync>( session: &Session<T>, route: RouteMode, bib_id: String, ) -> Result<Vec<BookHolding>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:201</sub>
- `pub(super) async fn load_shuttle_timetable_on<T: HttpTransport + Send + Sync>( session: &Session<T>, route: RouteMode, ) -> Result<ShuttleTimetable, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/public_client.rs:214</sub>

## recovery

- `pub(crate) struct TrackedOwner` — Generation-aware account ownership guard that tolerates authorized
  <sub>struct · rust/crates/ginkgo_upstream/src/services/recovery.rs:22</sub>
- `pub(crate) fn capture<T: HttpTransport + Send + Sync, V: CredentialVault>( client: &SchoolClient<T, V>, ) -> Result<Self, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:28</sub>
- `pub(crate) fn account(&self) -> &str {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:38</sub>
- `pub(crate) fn generation(&self) -> u64 {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:42</sub>
- `pub(crate) fn reconcile_locked( &self, identity: &Identity, modules: &ModuleRuntimeState, ) -> Result<bool, AppError> {…}` — Reconcile against an already-locked `Identity` (strict Level 2 -> Level 3 order).
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:50</sub>
- `pub(crate) fn reconcile<T: HttpTransport + Send + Sync, V: CredentialVault>( &self, client: &SchoolClient<T, V>, ) -> Result<bool, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:80</sub>
- `pub(crate) fn check<T: HttpTransport + Send + Sync, V: CredentialVault>( &self, client: &SchoolClient<T, V>, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:88</sub>
- `pub(crate) fn with_module_tokens<T: HttpTransport + Send + Sync, V: CredentialVault, R>( &self, client: &SchoolClient<T, V>, f: impl FnOnce(&mut ModuleTokens) -> R, ) -> Result<R, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:95</sub>
- `pub(crate) struct RecoveryPolicy` — Controls which authentication errors trigger automatic recovery.
  <sub>struct · rust/crates/ginkgo_upstream/src/services/recovery.rs:111</sub>
    - `webvpn: bool` — Retry after `ensure_webvpn_session()` on `detail == "webvpn_login_required"`.  <sub>:113</sub>
    - `session_expired: bool` — Retry after `silent_login()` on `ErrorCode::SessionExpired`.  <sub>:115</sub>
    - `require_bare_session_expired: bool` — When true, only `detail.is_none()` `SessionExpired` triggers `silent_login()`.  <sub>:117</sub>
- `pub(crate) const WEBVPN_AND_BARE_SESSION: Self = Self { webvpn: true, session_expired: true, require_bare_session_expired: true, };` — Recover on `webvpn_login_required` or bare `SessionExpired` (no detail tag).
  <sub>const · rust/crates/ginkgo_upstream/src/services/recovery.rs:122</sub>
- `pub(crate) const WEBVPN_AND_ANY_SESSION: Self = Self { webvpn: true, session_expired: true, require_bare_session_expired: false, };` — Recover on `webvpn_login_required` or any `SessionExpired`.
  <sub>const · rust/crates/ginkgo_upstream/src/services/recovery.rs:129</sub>
- `pub(crate) const SESSION_ONLY: Self = Self { webvpn: false, session_expired: true, require_bare_session_expired: false, };` — Recover on any `SessionExpired` via `silent_login()`.
  <sub>const · rust/crates/ginkgo_upstream/src/services/recovery.rs:136</sub>
- `pub(crate) const WEBVPN_ONLY: Self = Self { webvpn: true, session_expired: false, require_bare_session_expired: true, };` — Recover on `webvpn_login_required` only (explicit private reads).
  <sub>const · rust/crates/ginkgo_upstream/src/services/recovery.rs:143</sub>
- `pub(crate) async fn recover_silent_login( &self, owner: &TrackedOwner, attempt_gen: u64, ) -> Result<(), AppError> {…}` — Recover an expired CAS session for `owner`, serializing concurrent
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:161</sub>
- `pub(crate) async fn run_with_recovery<R, F, Fut>( &self, owner: &TrackedOwner, policy: RecoveryPolicy, mut op: F, ) -> Result<R, AppError>` — Run `op` with owner checks and at most one authentication recovery retry
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:217</sub>
- `pub(crate) async fn read_snapshot_with_recovery<K, R, F, Fut>( &self, cache: &Mutex<SnapshotCache<K, R>>, key: K, force: bool, owner: &TrackedOwner, policy: RecoveryPolicy, op: F, ) -> Result<ReadSnapshot<R>, AppError>` — Cached snapshot read with owner generation guard and auth recovery.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/recovery.rs:248</sub>

## mod

- `pub(super) fn beijing_today() -> Option<NaiveDate> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/mod.rs:19</sub>
- `pub(crate) fn preferred_academic_term(today: NaiveDate) -> (i32, u8) {…}` — Active BUAA academic `(start_year, semester_index)` inferred from a Beijing
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/mod.rs:27</sub>
- `pub(super) fn preferred_graduate_term_id(today: NaiveDate) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/mod.rs:37</sub>
- `pub(super) fn preferred_undergraduate_term_id(today: NaiveDate) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/mod.rs:42</sub>

## schedule

- `pub(super) async fn fetch_schedule( &self, owner: &TrackedOwner, term_id: Option<&str>, week: Option<i32>, ) -> Result<ScheduleData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/schedule.rs:22</sub>
- `pub(super) fn remember_graduate_source(&self, owner: &TrackedOwner) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/schedule.rs:46</sub>
- `pub(super) async fn fetch_graduate_schedule( &self, term_id: Option<&str>, week: Option<i32>, ) -> Result<ScheduleData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/schedule.rs:127</sub>
- `pub(super) async fn load_schedule_owned( &self, owner: &TrackedOwner, input: &ScheduleQueryInput, ) -> Result<ScheduleOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/schedule_service/schedule.rs:226</sub>

## gateway

- `pub(super) fn finish_gateway_login( &self, outcome: Result<LoginResult, AppError>, owner: &AccountOwner, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs:6</sub>
- `pub(super) async fn read_gateway_challenge( &self, expected_id: Option<&str>, refresh: bool, ) -> Result<Option<LoginChallengeData>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs:57</sub>
- `pub(super) async fn answer_gateway_challenge( &self, expected_id: &str, answer: &str, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs:124</sub>

## session_service

- `pub(crate) struct AuthenticatedIdentity` — Published together so readers never observe an account without its profile.
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:57</sub>
    - `account: String`  <sub>:58</sub>
    - `profile: UserProfile`  <sub>:59</sub>
- `pub(crate) struct AccountOwner`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:63</sub>
    - `account: String`  <sub>:64</sub>
    - `generation: u64`  <sub>:65</sub>
- `pub(crate) struct PendingLogin`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:68</sub>
- `pub(crate) fn new(page: LoginPage, route: RouteMode, account: String, generation: u64) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:79</sub>
- `pub(crate) fn challenge(&self) -> Option<&auth::cas::CaptchaChallenge> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:91</sub>
- `pub(crate) fn belongs_to(&self, account: &str, generation: u64) -> bool {…}` — Same sign-in attempt, regardless of age. A challenge that belongs to
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:103</sub>
- `pub(crate) fn valid(&self, account: &str, generation: u64) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:107</sub>
- `pub(crate) fn same_slot( &self, account: &str, generation: u64, created: Instant, refresh_nonce: u64, ) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:114</sub>
- `pub(crate) fn begin_refresh(&mut self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:126</sub>
- `pub(crate) fn validate_request( &self, account: &str, generation: u64, expected_id: Option<&str>, refresh: bool, missing_challenge_error: AppError, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:131</sub>
- `pub(crate) fn refreshed( page: LoginPage, route: RouteMode, account: String, generation: u64, previous_created: Instant, refresh: bool, ) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:149</sub>
- `pub(crate) struct PendingPurge`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:174</sub>
    - `generation: u64`  <sub>:175</sub>
    - `account: Option<String>`  <sub>:176</sub>
- `pub(crate) struct Identity` — Core account-scoped authentication state. Business module tokens live in
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:188</sub>
    - `authenticated: Option<AuthenticatedIdentity>`  <sub>:189</sub>
    - `active_route: Option<RouteMode>` — Route of the verified identity; temporary gateway transactions cannot  <sub>:192</sub>
    - `pending_login: Option<PendingLogin>`  <sub>:193</sub>
    - `gateway_pending: Option<PendingLogin>`  <sub>:194</sub>
    - `session_credentials: Option<crate::auth::Credentials>` — The credential this session was opened with, kept in memory only so a  <sub>:198</sub>
    - `generation: u64`  <sub>:199</sub>
    - `persisted_started_at_ms: i64` — Fixed start of this authenticated lifetime; cookie rotation cannot extend it.  <sub>:201</sub>
- `pub struct SchoolClient<T: HttpTransport, V: CredentialVault>`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/session_service.rs:204</sub>
    - `session: Session<T>`  <sub>:205</sub>
    - `vault: Arc<V>`  <sub>:206</sub>
    - `identity: Arc<Mutex<Identity>>`  <sub>:207</sub>
    - `route: Arc<StdMutex<RoutePreference>>`  <sub>:208</sub>
    - `school_recovery_gate: tokio::sync::Mutex<()>`  <sub>:210</sub>
    - `automatic_login_failure: Mutex<Option<(Instant, AppError)>>`  <sub>:212</sub>
    - `pending_purge: Mutex<Option<PendingPurge>>` — Generation and account revoked by the last sign-out, handed from the  <sub>:218</sub>
    - `credential_vault_gate: tokio::sync::Mutex<()>`  <sub>:219</sub>
    - `modules: ModuleRuntimeState` — Non-frozen business module caches, gates, and generation-scoped tokens.  <sub>:221</sub>
- `pub(super) async fn load_challenge_data<T: HttpTransport>( session: &Session<T>, page: &LoginPage, ) -> Result<LoginChallengeData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:249</sub>
- `pub fn new(session: Session<T>, vault: V) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:275</sub>
- `pub(crate) fn with_module_tokens<R>(&self, f: impl FnOnce(&mut ModuleTokens) -> R) -> R {…}` — Access generation/route-scoped business module tokens atomically under
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:335</sub>
- `pub(crate) fn with_owner_module_tokens<R>( &self, owner: &AccountOwner, f: impl FnOnce(&mut ModuleTokens) -> R, ) -> Result<R, AppError> {…}` — Owner-checked access to generation/route-scoped business module tokens.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:342</sub>
- `pub(crate) fn set_authenticated(&self, account: String, profile: UserProfile) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:362</sub>
- `pub fn verify_vault_round_trip(&self, account: &str, secret: &str) -> bool {…}` — Diagnostic used by device acceptance: write, read back and remove one
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:412</sub>
- `pub fn lock_poison_events(&self) -> u64 {…}` — How often one of this client's in-memory locks was recovered from a
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:423</sub>
- `pub(crate) fn preference(&self) -> RoutePreference {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:431</sub>
- `pub(crate) fn remember_session_credentials(&self, credentials: &crate::auth::Credentials) {…}` — Keep the credential this sign-in used so a gateway that needs its own
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:437</sub>
- `pub(crate) fn session_credentials(&self) -> Option<crate::auth::Credentials> {…}` — The credential used to open this session, in memory only.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:444</sub>
- `pub(crate) async fn persist_active_session(&self) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:448</sub>
- `pub(crate) async fn is_account_remembered(&self, account: &str) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:462</sub>
- `pub(crate) async fn load_persisted_session( &self, ) -> Result<Option<PersistedSession>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:471</sub>
- `pub(crate) async fn delete_persisted_session(&self) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:483</sub>
- `pub(crate) fn current_account(&self) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:493</sub>
- `pub(crate) fn account_owner(&self) -> Result<AccountOwner, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:502</sub>
- `pub(crate) fn check_account_owner(&self, owner: &AccountOwner) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:515</sub>
- `pub(crate) async fn silent_login(&self) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:528</sub>
- `pub(crate) async fn ensure_webvpn_session(&self) -> Result<(), AppError> {…}` — Establish a gateway session on an isolated, fixed-route transaction.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:650</sub>
- `pub(crate) async fn load_recovery_credentials( &self, account: &str, ) -> Result<crate::auth::Credentials, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:718</sub>
- `pub(crate) fn check_automatic_login_failure(&self) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:737</sub>
- `pub(super) fn clear_captcha_cooldown(slot: &Mutex<Option<(Instant, AppError)>>) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:756</sub>
- `pub(crate) fn clear_caches(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/session_service.rs:771</sub>

## snapshots

- `pub(crate) type ClassroomCache = SnapshotCache<(i32, String), BTreeMap<String, Vec<Room>>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:17</sub>
- `pub(crate) type ScheduleCache = SnapshotCache<(Option<String>, Option<i32>), ScheduleData>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:18</sub>
- `pub(crate) type TodayCache = SnapshotCache<String, Vec<TodayCourse>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:19</sub>
- `pub(crate) type GradeCache = SnapshotCache<String, GradeData>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:20</sub>
- `pub(crate) type CheckInCache = SnapshotCache<String, Vec<CheckInCourse>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:21</sub>
- `pub(crate) type LibraryVenueCache = SnapshotCache<String, Vec<LibraryVenue>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:22</sub>
- `pub(crate) type LibraryBookingCache = SnapshotCache<String, Vec<LibraryBooking>>;`
  <sub>type · rust/crates/ginkgo_upstream/src/services/snapshots.rs:23</sub>
- `pub(crate) struct ReadSnapshots`
  <sub>struct · rust/crates/ginkgo_upstream/src/services/snapshots.rs:26</sub>
    - `learning: super::learning_service::LearningSnapshots`  <sub>:27</sub>
    - `classrooms: Mutex<ClassroomCache>`  <sub>:28</sub>
    - `schedules: Mutex<ScheduleCache>`  <sub>:29</sub>
    - `cgyy: Mutex<SnapshotCache<String, ginkgo_domain::ports::CgyyData>>`  <sub>:30</sub>
    - `notices: Mutex<SnapshotCache<String, Vec<crate::codecs::notices::Notice>>>`  <sub>:31</sub>
    - `career: Mutex<super::career_service::CareerEventsCache>`  <sub>:32</sub>
    - `activities: Mutex<super::campus_activities_service::CampusActivitiesCache>`  <sub>:33</sub>
    - `graduate: Mutex<SnapshotCache<String, crate::codecs::graduate::AcademicData>>`  <sub>:34</sub>
    - `bykc: Mutex<SnapshotCache<String, crate::codecs::bykc::Catalog>>`  <sub>:35</sub>
    - `bykc_chosen: Mutex<SnapshotCache<String, crate::codecs::bykc::ChosenCourses>>`  <sub>:36</sub>
    - `homework: Mutex<super::homework_service::HomeworkCache>`  <sub>:39</sub>
    - `homework_details: Mutex<super::homework_service::HomeworkDetailCache>`  <sub>:40</sub>
    - `today: Mutex<TodayCache>`  <sub>:41</sub>
    - `grades: Mutex<GradeCache>`  <sub>:42</sub>
    - `checkin: Mutex<CheckInCache>`  <sub>:43</sub>
    - `library_stats: Mutex<super::library_stats_service::LibraryStatsCache>`  <sub>:44</sub>
    - `library_venues: Mutex<LibraryVenueCache>`  <sub>:45</sub>
    - `library_bookings: Mutex<LibraryBookingCache>`  <sub>:46</sub>
    - `library_history: Mutex<SnapshotCache<i32, LibraryHistoryPage>>`  <sub>:47</sub>
- `pub fn clear(&self) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/snapshots.rs:53</sub>
- `pub fn poison_events(&self) -> u64 {…}` — How often one of the snapshot locks was recovered from a poisoned state.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/snapshots.rs:81</sub>

## updates_service

- `pub async fn check<T: HttpTransport + Sync>( transport: T, current: &str, ) -> Result<UpdateSummary, AppError> {…}` — Caller provides a dedicated transport, never the account session.
  <sub>fn · rust/crates/ginkgo_upstream/src/services/updates_service.rs:9</sub>
- `pub async fn check_for<T: HttpTransport + Sync>( transport: T, current: &str, target: updates::UpdateTarget, ) -> Result<UpdateSummary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/services/updates_service.rs:16</sub>
