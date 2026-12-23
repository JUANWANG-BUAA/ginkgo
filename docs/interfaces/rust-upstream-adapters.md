# 上游适配器（ginkgo_upstream::adapters）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
请求构造、认证注入与响应分类；学校协议事实见 API.md。

## 目录

- [bhpan_http](#bhpanhttp) (19)
- [bykc_http](#bykchttp) (4)
- [campus_activities_http](#campusactivitieshttp) (2)
- [campus_card_http](#campuscardhttp) (7)
- [career_http](#careerhttp) (2)
- [cgyy_http](#cgyyhttp) (8)
- [checkin_http](#checkinhttp) (14)
- [classroom_http](#classroomhttp) (4)
- [cloud_print_http](#cloudprinthttp) (11)
- [evaluation_http](#evaluationhttp) (8)
- [exercise_http](#exercisehttp) (2)
- [finance_http](#financehttp) (7)
- [gateway](#gateway) (7)
- [grades_http](#gradeshttp) (2)
- [graduate_http](#graduatehttp) (3)
- [graduate_schedule_http](#graduateschedulehttp) (7)
- [headers](#headers) (1)
- [homework_files_http](#homeworkfileshttp) (9)
- [homework_http](#homeworkhttp) (6)
- [announcements](#announcements) (4)
- [assessments](#assessments) (2)
- [mod](#mod) (9)
- [resources](#resources) (3)
- [library_books_http](#librarybookshttp) (4)
- [library_http](#libraryhttp) (15)
- [library_loans_http](#libraryloanshttp) (3)
- [library_stats_http](#librarystatshttp) (3)
- [network_account_http](#networkaccounthttp) (13)
- [notices_http](#noticeshttp) (2)
- [redirect_chain](#redirectchain) (4)
- [reqwest_transport](#reqwesttransport) (2)
- [schedule_http](#schedulehttp) (15)
- [shuttle_http](#shuttlehttp) (2)
- [spoc_auth](#spocauth) (9)
- [student_services](#studentservices) (1)
- [updates_http](#updateshttp) (2)
- [upload_body](#uploadbody) (1)

## bhpan_http

- `pub struct BhpanWriteResult` — Result of a single-attempt Bhpan mutation alongside whether the upstream
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:41</sub>
    - `outcome: MutationOutcome`  <sub>:42</sub>
    - `auth_expired: bool`  <sub>:43</sub>
- `pub const HOST: &str = "bhpan.buaa.edu.cn";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:62</sub>
- `pub const ORIGIN: &str = "https://bhpan.buaa.edu.cn";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:63</sub>
- `pub(crate) fn validate_object_url(raw: &str) -> Result<String, AppError> {…}` — Strict validation for dynamic object-storage signed URLs from AnyShare
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:162</sub>
- `pub async fn establish_token<T: HttpTransport + Sync>( main: &Session<T>, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<String, AppError> {…}` — Establishes a memory-only AnyShare OAuth2 Bearer token by relaying the main
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:322</sub>
- `pub async fn open_share<T: HttpTransport + Sync>( main: &Session<T>, share_id: &str, password: Option<&str>, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<(BhpanReceivedShare, String), AppError> {…}` — Opens a public/anonymous received share link in an isolated session (no personal
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:445</sub>
- `pub async fn load_quota<T: HttpTransport + Sync>( main: &Session<T>, token: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<BhpanQuota, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:614</sub>
- `pub async fn load_roots<T: HttpTransport + Sync>( main: &Session<T>, token: &str, kind: BhpanRootKind, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<Vec<BhpanItem>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:639</sub>
- `pub async fn list_dir<T: HttpTransport + Sync>( main: &Session<T>, token: &str, folder_id: &str, scope: BhpanScope, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<BhpanDirListing, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:663</sub>
- `pub async fn stat_dir<T: HttpTransport + Sync>( main: &Session<T>, token: &str, folder_id: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<BhpanDirSize, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:750</sub>
- `pub async fn search_files<T: HttpTransport + Sync>( main: &Session<T>, token: &str, query: &str, scope_folder_id: Option<&str>, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<BhpanSearchResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:767</sub>
- `pub async fn suggest_name<T: HttpTransport + Sync>( main: &Session<T>, token: &str, parent_id: &str, name: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:800</sub>
- `pub async fn download_file<T: HttpTransport + Sync>( main: &Session<T>, token: &str, item_id: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<BhpanDownloadBytes, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:819</sub>
- `pub async fn create_dir<T: HttpTransport + Sync>( main: &Session<T>, token: &str, parent_id: &str, name: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:865</sub>
- `pub async fn rename_item<T: HttpTransport + Sync>( main: &Session<T>, token: &str, item_id: &str, kind: BhpanItemKind, new_name: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:916</sub>
- `pub async fn move_item<T: HttpTransport + Sync>( main: &Session<T>, token: &str, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:951</sub>
- `pub async fn copy_item<T: HttpTransport + Sync>( main: &Session<T>, personal_token: &str, share_token: Option<&str>, item_id: &str, kind: BhpanItemKind, dest_parent_id: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:986</sub>
- `pub async fn delete_item<T: HttpTransport + Sync>( main: &Session<T>, token: &str, item_id: &str, kind: BhpanItemKind, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:1030</sub>
- `pub async fn upload_file<T: HttpTransport + Sync>( main: &Session<T>, token: &str, parent_id: &str, scope: BhpanScope, name: &str, bytes: Vec<u8>, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> BhpanWriteResult {…}` — Uploads a file ≤ 100 MiB without requiring `PUT` or frozen transport changes:
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bhpan_http.rs:1066</sub>

## bykc_http

- `pub fn decode_envelope(envelope: &Value) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bykc_http.rs:113</sub>
- `pub async fn load<T: HttpTransport>(session: &Session<T>) -> Result<Catalog, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bykc_http.rs:148</sub>
- `pub async fn load_chosen<T: HttpTransport>( session: &Session<T>, ) -> Result<ChosenCourses, AppError> {…}` — Native BykcClient.load, queryChosenCourse; EDUCATION-DATA-MAP §2.3.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bykc_http.rs:175</sub>
- `pub async fn load_statistics<T: HttpTransport>( session: &Session<T>, ) -> Result<LearningStatistics, AppError> {…}` — Native BykcClient.statistics; independent of catalog or chosen-course errors.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/bykc_http.rs:209</sub>

## campus_activities_http

- `pub fn validate_page(page: i32) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/campus_activities_http.rs:40</sub>
- `pub async fn load<T: HttpTransport + Sync>( session: &Session<T>, page: i32, ) -> Result<CampusActivities, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/campus_activities_http.rs:60</sub>

## campus_card_http

- `pub const ENTRY_URL: &str = "https://pass.cc-pay.cn/login?backUrl=https%3A%2F%2Fpass.cc-pay.cn%2Fdashboard%3Flinkfrom%3Dpass&channel=BUAASSO";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:8</sub>
- `pub const USER_URL: &str = "https://pass.cc-pay.cn/api/user";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:9</sub>
- `pub const CARDS_URL: &str = "https://pass.cc-pay.cn/api/campus_cards";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:10</sub>
- `pub const BALANCE_URL: &str = "https://pass.cc-pay.cn/api/campus_card/balance";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:11</sub>
- `pub async fn establish<T: HttpTransport + Sync>(session: &Session<T>) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:57</sub>
- `pub async fn card_number<T: HttpTransport + Sync>( session: &Session<T>, ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:63</sub>
- `pub async fn balance<T: HttpTransport + Sync>( session: &Session<T>, card_number: &str, ) -> Result<i64, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/campus_card_http.rs:70</sub>

## career_http

- `pub fn validate_month(month: &str) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/career_http.rs:23</sub>
- `pub async fn load<T: HttpTransport + Sync>( session: &Session<T>, month: &str, ) -> Result<CareerEvents, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/career_http.rs:46</sub>

## cgyy_http

- `pub fn sign(path: &str, params: &BTreeMap<String, String>, timestamp: i64) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:14</sub>
- `pub async fn login<T: HttpTransport>( session: &Session<T>, credentials: Option<&Credentials>, ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:129</sub>
- `pub const ORDERS_PAGE_SIZE: i64 = 5;` — Official mobile page size for `/api/orders/mine` (§6B.1).
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:185</sub>
- `pub const ORDERS_MAX_PAGES: i64 = 4;` — Hard bound on the pages one read may walk. This is deliberately small: a
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:188</sub>
- `pub async fn load<T: HttpTransport + Sync>( session: &Session<T>, kind: &str, site: i64, date: &str, token: Option<&str>, ) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:190</sub>
- `pub async fn load_orders<T: HttpTransport>( session: &Session<T>, page: i64, size: i64, token: &str, ) -> Result<Value, AppError> {…}` — One explicit `page`/`size` orders read. Callers own the bounded paging loop.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:253</sub>
- `pub async fn read_orders<T: HttpTransport>( session: &Session<T>, token: &str, ) -> Result<Value, AppError> {…}` — Bounded orders read. Starts at the official page 0 / size 5 and merges at
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:282</sub>
- `pub async fn business<T: HttpTransport>( session: &Session<T>, path: &str, params: BTreeMap<String, String>, token: &str, ) -> Result<Value, AppError> {…}` — Signed business request; caller owns mutation confirmation and retry policy.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cgyy_http.rs:326</sub>

## checkin_http

- `pub const ENTRY_URL: &str = "https://iclass.buaa.edu.cn:8346/?type=jumpMyCenter";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:16</sub>
- `pub const APP_LOGIN_URL: &str = "https://iclass.buaa.edu.cn:8347/app/user/login.action";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:17</sub>
- `pub const COURSE_SCHEDULE_URL: &str = "https://iclass.buaa.edu.cn:8347/app/course/get_stu_course_sched.action";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:18</sub>
- `pub async fn resolve_login_name<T: HttpTransport>( session: &Session<T>, ) -> Result<String, AppError> {…}` — Follow the SSO entry manually (at most eight hops) and return only the
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:23</sub>
- `pub async fn app_login<T: HttpTransport>( session: &Session<T>, login_name: &str, ) -> Result<IClassSession, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:77</sub>
- `pub async fn course_schedule<T: HttpTransport>( session: &Session<T>, iclass: &IClassSession, date: &str, ) -> Result<Vec<CheckInCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:89</sub>
- `pub const TIMESTAMP_URL: &str = "https://iclass.buaa.edu.cn:8347/app/common/get_timestamp.action";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:202</sub>
- `pub const SCAN_SIGN_URL: &str = "https://iclass.buaa.edu.cn:8347/app/course/stu_scan_sign.action";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:203</sub>
- `pub const CLASSROOM_QR_BASE_URL: &str = "http://iclass.buaa.edu.cn:8081/app/course/stu_scan_sign.action";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:204</sub>
- `pub async fn fetch_timestamp<T: HttpTransport>(session: &Session<T>) -> Result<String, AppError> {…}` — Fetch the upstream server timestamp used by the iClass QR check-in payload.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:208</sub>
- `pub fn scan_sign_url(course_id: &str, timestamp: &str) -> Result<String, AppError> {…}` — Build the `stu_scan_sign.action` URL used for direct POST submission.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:234</sub>
- `pub const MAX_QR_TIMESTAMP_OFFSET_MS: u32 = 15_000;` — Maximum forward buffer (in milliseconds) allowed when saving a QR code for
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:241</sub>
- `pub fn apply_timestamp_offset(timestamp: &str, offset_ms: u32) -> Result<String, AppError> {…}` — Apply a bounded non-negative millisecond offset to an upstream timestamp.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:244</sub>
- `pub fn classroom_qr_url(course_id: &str, timestamp: &str) -> Result<String, AppError> {…}` — Build the classroom QR payload scanned by WeCom / 智慧北航 `wx.scanQRCode`.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/checkin_http.rs:263</sub>

## classroom_http

- `pub const ACTIVATION_URL: &str = "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fapp.buaa.edu.cn%2Fa_buaa%2Fapi%2Fcas%2Findex%3Fredirect%3Dhttps%253A%252F%252Fapp.buaa.edu.cn%252Fsite%252FclassRoomQuery%252Findex%26from%3Dwap%26login_from%3D&noAutoRedirect=1";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/classroom_http.rs:14</sub>
- `pub(super) async fn activate_campus_app<T: HttpTransport>( session: &Session<T>, ) -> Result<(), AppError> {…}` — Establish the campus app session without requesting any room data (API §6A).
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/classroom_http.rs:20</sub>
- `pub async fn query_classrooms<T: HttpTransport>( session: &Session<T>, campus: i32, date: &str, ) -> Result<BTreeMap<String, Vec<Room>>, AppError> {…}` — Run the two documented classroom requests with the caller-owned session.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/classroom_http.rs:35</sub>
- `pub async fn query_classrooms_with_recovery<T: HttpTransport, C: CredentialSource + 'static>( session: &Session<T>, store: std::sync::Arc<C>, account: &str, campus: i32, date: &str, ) -> Result<BTreeMap<String, Vec<Room>>, AppError> {…}` — Retry a classroom read exactly once after a confirmed expired session.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/classroom_http.rs:66</sub>

## cloud_print_http

- `pub const HOST: &str = "print.lib.buaa.edu.cn";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:29</sub>
- `pub const ORIGIN: &str = "https://print.lib.buaa.edu.cn";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:30</sub>
- `pub const PAGE: &str = "https://print.lib.buaa.edu.cn/client/new/cprintPc/cprint.html";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:31</sub>
- `pub const QUEUE_PAGE: &str = "https://print.lib.buaa.edu.cn/client/new/cprintPc/printDoc.html";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:32</sub>
- `pub async fn ensure_session<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, expected_account: &str, cached_cookies: Option<&SessionCookies>, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<SessionCookies, AppError> {…}` — Establish or verify an isolated print-station cookie session.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:229</sub>
- `pub async fn load_jobs<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, cookies: &SessionCookies, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<Vec<CloudPrintJob>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:370</sub>
- `pub async fn load_preview<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, cookies: &SessionCookies, job_id: &str, raw_create_time: &str, page: u32, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<CloudPrintPreview, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:385</sub>
- `pub async fn load_stations<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, cookies: &SessionCookies, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> Result<Vec<CloudPrintStation>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:418</sub>
- `pub async fn upload_file<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, cookies: &SessionCookies, name: &str, mut bytes: Vec<u8>, options: CloudPrintOptions, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> MutationOutcome {…}` — Single non-idempotent upload to `POST /api/client/CloudPrint/Upload`.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:441</sub>
- `pub fn classify_upload_response(response: &HttpResponse) -> MutationOutcome {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:561</sub>
- `pub async fn delete_job<T: HttpTransport + Sync>( main: &Session<T>, mode: RouteMode, cookies: &SessionCookies, job_id: &str, check_owner: &(impl Fn() -> Result<(), AppError> + Sync), ) -> MutationOutcome {…}` — Single non-idempotent delete of a queued print job (`POST /api/client/PrintJob/Del`).
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/cloud_print_http.rs:617</sub>

## evaluation_http

- `pub const PJXT_ROOT: &str = "https://spoc.buaa.edu.cn/pjxt/";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:19</sub>
- `pub const CAS_START: &str = "https://spoc.buaa.edu.cn/pjxt/cas";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:20</sub>
- `pub const TASKS_URL: &str = "https://spoc.buaa.edu.cn/pjxt/personnelEvaluation/listObtainPersonnelEvaluationTasks";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:21</sub>
- `pub const QUESTIONNAIRES_URL: &str = "https://spoc.buaa.edu.cn/pjxt/evaluationMethodSix/getQuestionnaireListToTask";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:23</sub>
- `pub const REVIEWS_URL: &str = "https://spoc.buaa.edu.cn/pjxt/evaluationMethodSix/getRequiredReviewsData";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:25</sub>
- `pub(crate) enum BootstrapOutcome`
  <sub>enum · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:65</sub>
- `pub(crate) async fn bootstrap<T: HttpTransport>( session: &Session<T>, ) -> Result<BootstrapOutcome, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:70</sub>
- `pub(crate) async fn load<T: HttpTransport>( session: &Session<T>, account: &str, check_owner: impl Fn() -> Result<(), AppError>, ) -> Result<TeachingEvaluationReport, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/evaluation_http.rs:171</sub>

## exercise_http

- `pub(crate) const OAUTH: &str = concat!( "https://app.buaa.edu.cn/uc/api/oauth/index?", "redirect=https%3A%2F%2Fygdk.buaa.edu.cn%2F%23%2Fhome", "&appid=200230221144501510&state=STATE&qrcode=1", );`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/exercise_http.rs:15</sub>
- `pub(crate) async fn load<T: HttpTransport>( session: &Session<T>, check: impl Fn() -> Result<(), AppError>, ) -> Result<ExerciseCounts, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/exercise_http.rs:79</sub>

## finance_http

- `pub const PORTAL_START: &str = "https://sso.buaa.edu.cn/login?service=http%3A%2F%2Ficw.buaa.edu.cn%2Fcheckbuaa.aspx";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:20</sub>
- `pub const JUMP_URL: &str = "https://icw.buaa.edu.cn/jump.aspx?sysid=wscx";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:22</sub>
- `pub const API_LOGIN_URL: &str = "https://chaxun.icw.buaa.edu.cn/api-zhcx/login";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:23</sub>
- `pub const API_SRCX_URL: &str = "https://chaxun.icw.buaa.edu.cn/api-zhcx/getStudentSRCX";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:24</sub>
- `pub(crate) struct FinanceToken`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:30</sub>
    - `user_id: String`  <sub>:31</sub>
    - `token: String`  <sub>:32</sub>
- `pub(crate) async fn authenticate<T: HttpTransport>( session: &Session<T>, expected_account: &str, ) -> Result<FinanceToken, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:120</sub>
- `pub(crate) async fn fetch_all_pages<T: HttpTransport>( session: &Session<T>, credential: &FinanceToken, check_owner: impl Fn() -> Result<(), AppError>, ) -> Result<(Vec<FinanceIncomeEntry>, u32), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/finance_http.rs:189</sub>

## gateway

- `pub(crate) fn webvpn_login_required() -> AppError {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:8</sub>
- `pub(crate) fn is_gateway_login_url(raw: &str) -> bool {…}` — True when `raw` points to the WebVPN gateway login endpoint (case-insensitive host).
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:13</sub>
- `pub(crate) fn is_gateway_login(response: &HttpResponse) -> bool {…}` — True when `response` landed on the WebVPN gateway login page or redirected
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:23</sub>
- `pub(crate) fn check_gateway_response(response: &HttpResponse) -> Result<(), AppError> {…}` — Reject responses that landed on or redirected to the WebVPN gateway login page.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:43</sub>
- `pub(crate) fn has_userinfo(raw: &str, parsed: &url::Url) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:50</sub>
- `pub(crate) fn resolve_gateway_aware_redirect( location: &str, base: &str, resolve_error: impl FnOnce() -> AppError, parse_error: impl FnOnce() -> AppError, userinfo_error: impl FnOnce() -> AppError, ) -> Result<url::Url, AppError> {…}` — Resolve a redirect `Location` against `base` (unwrapping WebVPN proxying),
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:61</sub>
- `pub(crate) fn upgrade_http_to_https(parsed: &mut url::Url) -> Result<(), AppError> {…}` — Upgrade an allowlisted HTTP campus callback URL to HTTPS, dropping explicit port 80.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/gateway.rs:81</sub>

## grades_http

- `pub const GRADE_URL: &str = "https://app.buaa.edu.cn/buaascore/wap/default/index";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/grades_http.rs:9</sub>
- `pub async fn load_grades<T: HttpTransport>( session: &Session<T>, term_code: &str, ) -> Result<Vec<GradeCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/grades_http.rs:11</sub>

## graduate_http

- `pub async fn load_status<T: HttpTransport>( session: &Session<T>, account: &str, ) -> Result<AcademicData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_http.rs:65</sub>
- `pub async fn load_execution_report<T: HttpTransport>( session: &Session<T>, ) -> Result<AcademicData, AppError> {…}` — Strict report path for credit-map health. Never substitutes the plan pool.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_http.rs:103</sub>
- `pub async fn load_report<T: HttpTransport>( session: &Session<T>, account: &str, ) -> Result<AcademicData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_http.rs:119</sub>

## graduate_schedule_http

- `pub const ENTRY_URL: &str = "https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/*default/index.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:11</sub>
- `pub const TERMS_URL: &str = "https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/modules/xskcb/kfdxnxqcx.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:12</sub>
- `pub const SCHEDULE_URL: &str = "https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/bykb/loadXskbData.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:14</sub>
- `pub struct GraduateSchedule`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:17</sub>
    - `weeks: Vec<Week>`  <sub>:18</sub>
    - `courses_by_week: BTreeMap<i32, Vec<CourseMeeting>>`  <sub>:19</sub>
- `pub async fn activate<T: HttpTransport>(session: &Session<T>) -> Result<(), AppError> {…}` — GSMIS activates its own SSO session by visiting the SPA entry. The BYXT
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:24</sub>
- `pub async fn load_terms<T: HttpTransport>(session: &Session<T>) -> Result<Vec<Term>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:37</sub>
- `pub async fn load_schedule<T: HttpTransport>( session: &Session<T>, term_id: &str, ) -> Result<GraduateSchedule, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/graduate_schedule_http.rs:51</sub>

## headers

- `pub(crate) const DESKTOP_UA: &str = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 Edg/130.0.0.0";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/headers.rs:3</sub>

## homework_files_http

- `pub(crate) struct Context`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:65</sub>
    - `auth: SpocAuth`  <sub>:66</sub>
    - `assignment: Value`  <sub>:67</sub>
    - `workspace: HomeworkWorkspace`  <sub>:68</sub>
    - `student_owned: bool`  <sub>:69</sub>
- `pub(crate) async fn load<T: HttpTransport>( session: &Session<T>, id: &str, ) -> Result<Context, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:71</sub>
- `pub(crate) async fn submission<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, id: &str, ) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:192</sub>
- `pub(crate) fn course_id(context: &Context) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:233</sub>
- `pub(crate) fn accepts(workspace: &HomeworkWorkspace, name: &str) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:236</sub>
- `pub(crate) async fn upload_checked<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, name: &str, bytes: &[u8], check_owner: impl Fn() -> Result<(), AppError> + Send, ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:254</sub>
- `pub(crate) async fn submit<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, id: &str, course: &str, file: &str, name: &str, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:334</sub>
- `pub(crate) async fn download<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, file: &str, ) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:361</sub>
- `pub(crate) fn matches_file(submission: &Value, file: &str, baseline: u32) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_files_http.rs:390</sub>

## homework_http

- `pub const ASSIGNMENT_SQL_ID: &str = "1713252980496efac7d5d9985e81693116d3e8a52ebf2b";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:20</sub>
- `pub async fn load_page<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, term_code: &str, page: i32, ) -> Result<HomeworkPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:22</sub>
- `pub fn page_payload(term_code: &str, page: i32) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:54</sub>
- `pub async fn load<T: HttpTransport>( session: &Session<T>, ) -> Result<homework::HomeworkData, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:77</sub>
- `pub(crate) async fn course_ids<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, path: &str, ) -> Result<BTreeSet<String>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:289</sub>
- `pub async fn load_detail<T: HttpTransport>( session: &Session<T>, id: &str, ) -> Result<homework::HomeworkDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/homework_http.rs:328</sub>

## announcements

- `pub async fn list<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, ) -> Result<Vec<CourseAnnouncement>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/announcements.rs:3</sub>
- `pub async fn list_in<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, selected: Option<&str>, ) -> Result<Vec<CourseAnnouncement>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/announcements.rs:10</sub>
- `pub async fn detail<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, id: &str, ) -> Result<CourseAnnouncementDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/announcements.rs:29</sub>
- `pub async fn download<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, file: &str, ) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/announcements.rs:47</sub>

## assessments

- `pub async fn list<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, ) -> Result<Vec<CourseAssessment>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/assessments.rs:3</sub>
- `pub async fn list_in<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, selected: Option<&str>, ) -> Result<Vec<CourseAssessment>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/assessments.rs:10</sub>

## mod

- `pub async fn auth<T: HttpTransport>(s: &Session<T>) -> Result<SpocAuth, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:12</sub>
- `pub fn query(fields: &[(&str, &str)]) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:15</sub>
- `pub async fn request<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, r: HttpRequest, ) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:20</sub>
- `pub async fn courses<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, ) -> Result<Vec<ginkgo_domain::ports::LearningCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:43</sub>
- `pub async fn ensure_course<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, id: &str, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:77</sub>
- `pub async fn columns<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, ) -> Result<Vec<ginkgo_domain::ports::LearningColumn>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:88</sub>
- `pub(super) async fn select_column<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, kind: ginkgo_domain::ports::LearningColumnKind, selected: Option<&str>, ) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:104</sub>
- `pub async fn binary<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, url: String, ) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:128</sub>
- `pub(super) async fn binary_request<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, r: HttpRequest, ) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/mod.rs:135</sub>

## resources

- `pub async fn page<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, folder: Option<&str>, page: u32, ) -> Result<CourseResourcePage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/resources.rs:3</sub>
- `pub async fn page_at<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, course: &str, path: &[String], page: u32, ) -> Result<CourseResourcePage, AppError> {…}` — A caller provides a root-to-leaf chain, not authority. Every edge is freshly
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/resources.rs:15</sub>
- `pub async fn download<T: HttpTransport>( s: &Session<T>, a: &SpocAuth, id: &str, ) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/learning/resources.rs:103</sub>

## library_books_http

- `pub const BASE: &str = "https://space.lib.buaa.edu.cn/meta-local";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/library_books_http.rs:12</sub>
- `pub fn search_body( query: &str, page: i64, page_size: i64, sort: &str, descending: bool, ) -> serde_json::Value {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_books_http.rs:45</sub>
- `pub async fn search<T: HttpTransport + Sync>( shared: &Session<T>, preference: RouteMode, query: &str, page: i64, page_size: i64, sort: &str, descending: bool, ) -> Result<BookPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_books_http.rs:70</sub>
- `pub async fn holdings<T: HttpTransport + Sync>( shared: &Session<T>, preference: RouteMode, bib_id: &str, ) -> Result<Vec<BookHolding>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_books_http.rs:93</sub>

## library_http

- `pub const BASE: &str = "https://booking.lib.buaa.edu.cn";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:14</sub>
- `pub const LOGIN_START: &str = "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fbooking.lib.buaa.edu.cn%2Fv4%2Flogin%2Fcas";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:15</sub>
- `pub const LOGIN_USER: &str = "https://booking.lib.buaa.edu.cn/v4/login/user";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:16</sub>
- `pub async fn login<T: HttpTransport>(session: &Session<T>) -> Result<String, AppError> {…}` — Walk the library CAS chain manually (API.md §5.1: at most eight hops, the
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:27</sub>
- `pub async fn venues<T: HttpTransport>( session: &Session<T>, token: &str, day: &str, ) -> Result<Vec<LibraryVenue>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:91</sub>
- `pub async fn areas<T: HttpTransport>( session: &Session<T>, token: &str, library_id: &str, day: &str, ) -> Result<Vec<LibraryArea>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:103</sub>
- `pub async fn slots<T: HttpTransport>( session: &Session<T>, token: &str, area_id: &str, ) -> Result<Vec<LibrarySlot>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:128</sub>
- `pub async fn area_map<T: HttpTransport>( session: &Session<T>, token: &str, area_id: &str, ) -> Result<(Option<String>, Vec<LibrarySlot>), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:137</sub>
- `pub async fn resolve_short_seat_code<T: HttpTransport>( session: &Session<T>, code: &str, ) -> Result<(String, String), AppError> {…}` — Resolves a `/reserve/s/<code>` short QR link via a single no-redirect GET.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:150</sub>
- `pub async fn seats<T: HttpTransport>( session: &Session<T>, token: &str, area_id: &str, slot: &LibrarySlot, ) -> Result<Vec<LibrarySeat>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:188</sub>
- `pub async fn bookings<T: HttpTransport>( session: &Session<T>, token: &str, ) -> Result<Vec<LibraryBooking>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:215</sub>
- `pub async fn history<T: HttpTransport>( session: &Session<T>, token: &str, page: i32, limit: i32, ) -> Result<library::LibraryHistoryPage, AppError> {…}` — Read-only history, same bearer token and envelope as current bookings.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:224</sub>
- `pub fn parse_envelope(response: &HttpResponse) -> Result<Value, AppError> {…}` — The envelope is shared by every business endpoint: HTTP auth, a login
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:281</sub>
- `pub fn cas_token(raw: &str) -> Option<String> {…}` — API.md §5.1: the cas parameter may follow ?, & or # and must be
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:330</sub>
- `pub async fn mutate<T: HttpTransport>( session: &Session<T>, token: &str, path: &str, body: &Value, ) -> ginkgo_domain::features::mutation::MutationOutcome {…}` — Single attempt: never route-fallback, replay on auth failure, or follow a redirect.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_http.rs:362</sub>

## library_loans_http

- `pub fn portal_url() -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_loans_http.rs:13</sub>
- `pub async fn establish<T: HttpTransport + Sync>(session: &Session<T>) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_loans_http.rs:79</sub>
- `pub async fn load<T: HttpTransport + Sync>( session: &Session<T>, page: u32, ) -> Result<LibraryLoanPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_loans_http.rs:87</sub>

## library_stats_http

- `pub const URL: &str = "https://lib.buaa.edu.cn/engine2/buaa/more/1082575?websiteId=113745&pageId=208561&wfwfid=16662";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/library_stats_http.rs:8</sub>
- `pub fn parse_response(response: &HttpResponse) -> Result<Vec<CampusStats>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_stats_http.rs:10</sub>
- `pub async fn load<T: HttpTransport + Sync>( shared: &Session<T>, preference: RouteMode, ) -> Result<Vec<CampusStats>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/library_stats_http.rs:20</sub>

## network_account_http

- `pub const PORTAL_LOGIN_START: &str = "https://it.buaa.edu.cn/manage/common/login/index?redirect=https%3A%2F%2Fit.buaa.edu.cn%2Fhome%2F";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:17</sub>
- `pub const PORTAL_HOME: &str = "https://it.buaa.edu.cn/home/";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:19</sub>
- `pub const PORTAL_INFO: &str = "https://it.buaa.edu.cn/personal/frontend/data/info";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:20</sub>
- `pub const PORTAL_ITEMS: &str = "https://it.buaa.edu.cn/personal/frontend/data/items?type=personal_data";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:21</sub>
- `pub const PORTAL_DETAIL_BASE: &str = "https://it.buaa.edu.cn/personal/frontend/data/detail";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:23</sub>
- `pub const ZFW_CAS_START: &str = "https://zfw.buaa.edu.cn/sso/cas/index";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:25</sub>
- `pub const ZFW_PAY_CARD: &str = "https://zfw.buaa.edu.cn/pay/card";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:26</sub>
- `pub const ZFW_HOME: &str = "https://zfw.buaa.edu.cn/home";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:27</sub>
- `pub(crate) struct PortalMetricsSnapshot`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:32</sub>
    - `net_fee_minor: Option<i64>`  <sub>:33</sub>
    - `net_fee_failure: Option<ErrorCode>`  <sub>:34</sub>
    - `unreturned_books: Option<PortalMetricValue>`  <sub>:35</sub>
    - `unread_mail: Option<PortalMetricValue>`  <sub>:36</sub>
    - `cloud_drive_free: Option<PortalMetricValue>`  <sub>:37</sub>
- `pub(crate) async fn bootstrap_portal<T: HttpTransport>( session: &Session<T>, ) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:112</sub>
- `pub(crate) async fn fetch_portal_metrics<T: HttpTransport>( session: &Session<T>, check_owner: impl Fn() -> Result<(), AppError>, ) -> Result<PortalMetricsSnapshot, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:171</sub>
- `pub(crate) async fn bootstrap_zfw<T: HttpTransport>(session: &Session<T>) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:252</sub>
- `pub(crate) async fn fetch_traffic<T: HttpTransport>( session: &Session<T>, check_owner: impl Fn() -> Result<(), AppError>, ) -> Result<Vec<NetworkTrafficProduct>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/network_account_http.rs:332</sub>

## notices_http

- `pub async fn load<T: HttpTransport + Sync>(session: &Session<T>) -> Result<Vec<Notice>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/notices_http.rs:22</sub>
- `pub async fn department<T: HttpTransport + Sync>( session: &Session<T>, board: Department, ) -> Result<Vec<Notice>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/notices_http.rs:26</sub>

## redirect_chain

- `pub(crate) enum RedirectStep<T>`
  <sub>enum · rust/crates/ginkgo_upstream/src/adapters/redirect_chain.rs:9</sub>
- `pub(crate) enum RedirectOutcome<T>`
  <sub>enum · rust/crates/ginkgo_upstream/src/adapters/redirect_chain.rs:14</sub>
- `pub(crate) async fn follow_get_redirects<T: HttpTransport, R>( session: &Session<T>, initial_url: String, max_hops: usize, mut build_request: impl FnMut(&str) -> HttpRequest, mut on_redirect: impl FnMut(&str, &str) -> Result<RedirectStep<R>, AppError>, ) -> Result<RedirectOutcome<R>, AppError> {…}` — Follow up to `max_hops` GET redirects using `Session::send_with_fallback`,
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/redirect_chain.rs:21</sub>
- `pub(crate) async fn follow_direct_campus_redirects<T: HttpTransport>( session: &Session<T>, mut response: HttpResponse, max_hops: usize, ) -> Result<HttpResponse, AppError> {…}` — Follow up to `max_hops` direct HTTPS campus redirects (`buaa.edu.cn` /
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/redirect_chain.rs:49</sub>

## reqwest_transport

- `pub struct ReqwestTransport`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/reqwest_transport.rs:60</sub>
- `pub fn new() -> Result<Self, TransportError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/reqwest_transport.rs:76</sub>

## schedule_http

- `pub const PORTAL_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/currentUser.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:11</sub>
- `pub const TERMS_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/schoolCalendars.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:12</sub>
- `pub const WEEKS_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/getTermWeeks.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:14</sub>
- `pub const COURSES_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/getMyScheduleDetail.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:15</sub>
- `pub const EXAMS_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/exams.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:17</sub>
- `pub const TODAY_URL: &str = "https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/teachingSchedule/detail.do";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:18</sub>
- `pub const ACTIVATION_URL: &str = "https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fbyxt.buaa.edu.cn%2Fjwapp%2Fsys%2Fhomeapp%2Findex.do%3FcontextPath%3D%2Fjwapp";` — Student-portal activation page used by the reference `buaa-api` AAS login.
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:21</sub>
- `pub enum Portal`
  <sub>enum · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:29</sub>
- `pub async fn detect_portal<T: HttpTransport>(session: &Session<T>) -> Result<Portal, AppError> {…}` — Probe the shared session once and classify the portal (API.md §2.1).
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:39</sub>
- `pub async fn activate_portal<T: HttpTransport>(session: &Session<T>) -> Result<(), AppError> {…}` — Visit the portal home once through the normal session so BYXT initialises
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:62</sub>
- `pub async fn load_terms<T: HttpTransport>(session: &Session<T>) -> Result<Vec<Term>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:75</sub>
- `pub async fn load_weeks<T: HttpTransport>( session: &Session<T>, term_id: &str, ) -> Result<Vec<Week>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:83</sub>
- `pub async fn load_week_courses<T: HttpTransport>( session: &Session<T>, term_id: &str, week: i32, ) -> Result<Vec<CourseMeeting>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:100</sub>
- `pub async fn load_exams<T: HttpTransport>( session: &Session<T>, term_id: &str, ) -> Result<Vec<Exam>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:125</sub>
- `pub async fn load_today<T: HttpTransport>( session: &Session<T>, date: &str, ) -> Result<Vec<TodayCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/schedule_http.rs:145</sub>

## shuttle_http

- `pub fn parse_response(response: &HttpResponse) -> Result<ShuttleTimetable, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/shuttle_http.rs:11</sub>
- `pub async fn load<T: HttpTransport + Sync>( shared: &Session<T>, preference: RouteMode, ) -> Result<ShuttleTimetable, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/shuttle_http.rs:25</sub>

## spoc_auth

- `pub const SPOC_BASE: &str = "https://spoc.buaa.edu.cn/spocnewht";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:13</sub>
- `pub struct SpocAuth`
  <sub>struct · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:16</sub>
    - `token: String`  <sub>:17</sub>
    - `role: String`  <sub>:18</sub>
- `pub(super) fn classify_refusal(response: &HttpResponse) -> AppError {…}` — Classify a SPOC answer that is not the expected JSON.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:22</sub>
- `pub(super) fn decode(response: &HttpResponse) -> Result<serde_json::Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:26</sub>
- `pub(super) fn headers(request: HttpRequest, auth: &SpocAuth) -> HttpRequest {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:38</sub>
- `pub(super) async fn get<T: HttpTransport>( session: &Session<T>, auth: &SpocAuth, path: &str, ) -> Result<serde_json::Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:47</sub>
- `pub async fn authenticate<T: HttpTransport>(session: &Session<T>) -> Result<SpocAuth, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:62</sub>
- `pub(super) fn resolve_spoc_redirect(location: &str, base: &str) -> Result<String, AppError> {…}` — Resolve a SPOC/SSO GET redirect. Like `evaluation_http` on the same
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:149</sub>
- `pub(super) async fn follow_spoc_redirects<T: HttpTransport>( session: &Session<T>, initial: HttpRequest, ) -> Result<(HttpResponse, Option<String>), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/spoc_auth.rs:187</sub>

## student_services

- `pub fn official_url(id: &str) -> Option<String> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/student_services.rs:3</sub>

## updates_http

- `pub const URL: &str = "https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases?per_page=100";`
  <sub>const · rust/crates/ginkgo_upstream/src/adapters/updates_http.rs:7</sub>
- `pub async fn load<T: HttpTransport + Sync>(session: &Session<T>) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/updates_http.rs:36</sub>

## upload_body

- `pub(super) fn wrap(mut payload: Vec<u8>, prefix: &[u8], trailer: &[u8]) -> Vec<u8> {…}` — Assemble the unchanged multipart wire bytes in the owned payload allocation.
  <sub>fn · rust/crates/ginkgo_upstream/src/adapters/upload_body.rs:4</sub>
