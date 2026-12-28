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
- [bhpan](#bhpan) (32)
- [bykc](#bykc) (17)
- [campus_info](#campusinfo) (16)
- [cgyy](#cgyy) (17)
- [checkin](#checkin) (6)
- [classroom](#classroom) (1)
- [cloud_print](#cloudprint) (15)
- [evaluation](#evaluation) (5)
- [exercise](#exercise) (3)
- [finance](#finance) (4)
- [graduate](#graduate) (15)
- [homework](#homework) (24)
- [learning](#learning) (33)
- [library](#library) (21)
- [library_loans](#libraryloans) (5)
- [mapping](#mapping) (15)
- [network_account](#networkaccount) (5)
- [public_catalog](#publiccatalog) (13)
- [runtime](#runtime) (32)
- [session](#session) (6)
- [snapshots](#snapshots) (4)
- [tasks](#tasks) (3)
- [updates](#updates) (8)
- [upload_buffer](#uploadbuffer) (6)
- [live](#live) (18)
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

- `pub struct GradeTermsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:6</sub>
    - `terms: Vec<ScheduleTerm>`  <sub>:7</sub>
    - `failure: Option<FailureCode>`  <sub>:8</sub>
    - `failure_detail: Option<String>`  <sub>:9</sub>
- `pub async fn load_schedule( term_id: Option<String>, week: Option<i32>, force_refresh: bool, ) -> ScheduleResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:12</sub>
- `pub async fn load_today(force_refresh: bool) -> TodayResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:38</sub>
- `pub async fn load_grade_terms() -> GradeTermsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:54</sub>
- `pub async fn load_grades(term_code: Option<String>, force_refresh: bool) -> GradeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/academic.rs:75</sub>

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

## bhpan

- `pub enum BhpanRootKindDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:19</sub>
- `pub enum BhpanItemKindDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:28</sub>
- `pub enum BhpanScopeDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:34</sub>
- `pub struct BhpanQuotaDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:43</sub>
    - `allocated_bytes: i64`  <sub>:44</sub>
    - `used_bytes: i64`  <sub>:45</sub>
- `pub struct BhpanItemDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:48</sub>
    - `id: String`  <sub>:49</sub>
    - `name: String`  <sub>:50</sub>
    - `kind: BhpanItemKindDto`  <sub>:51</sub>
    - `size_bytes: Option<i64>`  <sub>:52</sub>
    - `created_at: Option<i64>`  <sub>:53</sub>
    - `modified_at: Option<i64>`  <sub>:54</sub>
    - `scope: BhpanScopeDto`  <sub>:55</sub>
    - `parent_path: Option<String>`  <sub>:56</sub>
    - `rev: Option<String>`  <sub>:57</sub>
- `pub struct BhpanDirListingDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:60</sub>
    - `items: Vec<BhpanItemDto>`  <sub>:61</sub>
    - `complete: bool`  <sub>:62</sub>
    - `total_hint: Option<i64>`  <sub>:63</sub>
- `pub struct BhpanDirSizeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:66</sub>
    - `folders: i64`  <sub>:67</sub>
    - `files: i64`  <sub>:68</sub>
    - `total_bytes: i64`  <sub>:69</sub>
- `pub struct BhpanSearchHitDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:72</sub>
    - `item: BhpanItemDto`  <sub>:73</sub>
    - `parent_path: String`  <sub>:74</sub>
    - `highlight_name: Option<String>`  <sub>:75</sub>
- `pub struct BhpanSearchResultDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:78</sub>
    - `hits: Vec<BhpanSearchHitDto>`  <sub>:79</sub>
    - `total: i64`  <sub>:80</sub>
    - `has_more: bool`  <sub>:81</sub>
- `pub struct BhpanReceivedShareDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:84</sub>
    - `share_id: String`  <sub>:85</sub>
    - `title: String`  <sub>:86</sub>
    - `root: BhpanItemDto`  <sub>:87</sub>
    - `password_required: bool`  <sub>:88</sub>
    - `can_download: bool`  <sub>:89</sub>
    - `can_save: bool`  <sub>:90</sub>
    - `can_upload: bool`  <sub>:91</sub>
    - `expires_at: Option<String>`  <sub>:92</sub>
- `pub struct BhpanQuotaResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:95</sub>
    - `quota: Option<BhpanQuotaDto>`  <sub>:96</sub>
    - `failure: Option<FailureCode>`  <sub>:97</sub>
    - `failure_detail: Option<String>`  <sub>:98</sub>
- `pub struct BhpanRootsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:101</sub>
    - `roots: Vec<BhpanItemDto>`  <sub>:102</sub>
    - `failure: Option<FailureCode>`  <sub>:103</sub>
    - `failure_detail: Option<String>`  <sub>:104</sub>
- `pub struct BhpanDirResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:107</sub>
    - `listing: Option<BhpanDirListingDto>`  <sub>:108</sub>
    - `failure: Option<FailureCode>`  <sub>:109</sub>
    - `failure_detail: Option<String>`  <sub>:110</sub>
- `pub struct BhpanDirSizeResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:113</sub>
    - `size: Option<BhpanDirSizeDto>`  <sub>:114</sub>
    - `failure: Option<FailureCode>`  <sub>:115</sub>
    - `failure_detail: Option<String>`  <sub>:116</sub>
- `pub struct BhpanSearchResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:119</sub>
    - `result: Option<BhpanSearchResultDto>`  <sub>:120</sub>
    - `failure: Option<FailureCode>`  <sub>:121</sub>
    - `failure_detail: Option<String>`  <sub>:122</sub>
- `pub struct BhpanSuggestNameResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:125</sub>
    - `suggested_name: Option<String>`  <sub>:126</sub>
    - `failure: Option<FailureCode>`  <sub>:127</sub>
    - `failure_detail: Option<String>`  <sub>:128</sub>
- `pub struct BhpanShareOpenResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:131</sub>
    - `share: Option<BhpanReceivedShareDto>`  <sub>:132</sub>
    - `password_required: bool`  <sub>:133</sub>
    - `failure: Option<FailureCode>`  <sub>:134</sub>
    - `message: Option<String>`  <sub>:135</sub>
- `pub struct BhpanDownloadResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:138</sub>
    - `name: Option<String>`  <sub>:139</sub>
    - `bytes: Option<Vec<u8>>`  <sub>:140</sub>
    - `failure: Option<FailureCode>`  <sub>:141</sub>
    - `failure_detail: Option<String>`  <sub>:142</sub>
- `pub async fn load_bhpan_quota(expected_account: String) -> BhpanQuotaResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:266</sub>
- `pub async fn load_bhpan_roots( expected_account: String, kind: BhpanRootKindDto, ) -> BhpanRootsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:289</sub>
- `pub async fn list_bhpan_dir( expected_account: String, folder_id: String, scope: BhpanScopeDto, ) -> BhpanDirResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:316</sub>
- `pub async fn stat_bhpan_dir( expected_account: String, folder_id: String, scope: BhpanScopeDto, ) -> BhpanDirSizeResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:344</sub>
- `pub async fn search_bhpan_files( expected_account: String, query: String, scope_folder_id: Option<String>, ) -> BhpanSearchResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:372</sub>
- `pub async fn suggest_bhpan_name( expected_account: String, parent_id: String, name: String, ) -> BhpanSuggestNameResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:400</sub>
- `pub async fn open_bhpan_share( expected_account: String, share_id: String, password: Option<String>, ) -> BhpanShareOpenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:427</sub>
- `pub async fn download_bhpan_file( expected_account: String, item_id: String, scope: BhpanScopeDto, ) -> BhpanDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:471</sub>
- `pub async fn create_bhpan_dir( expected_account: String, parent_id: String, name: String, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:501</sub>
- `pub async fn rename_bhpan_item( expected_account: String, item_id: String, kind: BhpanItemKindDto, new_name: String, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:535</sub>
- `pub async fn move_bhpan_item( expected_account: String, item_id: String, kind: BhpanItemKindDto, dest_parent_id: String, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:564</sub>
- `pub async fn copy_bhpan_item( expected_account: String, item_id: String, kind: BhpanItemKindDto, dest_parent_id: String, from_share: bool, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:599</sub>
- `pub async fn delete_bhpan_item( expected_account: String, item_id: String, kind: BhpanItemKindDto, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:635</sub>
- `pub async fn upload_bhpan_file( expected_account: String, parent_id: String, scope: BhpanScopeDto, name: String, bytes: Vec<u8>, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bhpan.rs:663</sub>

## bykc

- `pub struct BykcSemesterDto` — Sanitized domain JSON, never raw upstream data, credentials or tokens.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:5</sub>
    - `id: String`  <sub>:6</sub>
    - `name: String`  <sub>:7</sub>
    - `start: Option<String>`  <sub>:8</sub>
    - `end: Option<String>`  <sub>:9</sub>
- `pub struct BykcCourseDetailsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:12</sub>
    - `start: Option<String>`  <sub>:13</sub>
    - `end: Option<String>`  <sub>:14</sub>
    - `select_start: Option<String>`  <sub>:15</sub>
    - `select_end: Option<String>`  <sub>:16</sub>
    - `cancel_end: Option<String>`  <sub>:17</sub>
    - `capacity: Option<i64>`  <sub>:18</sub>
    - `enrolled: Option<i64>`  <sub>:19</sub>
    - `campuses: Vec<String>`  <sub>:20</sub>
    - `summary: Option<String>`  <sub>:21</sub>
    - `summary_images: Vec<String>`  <sub>:22</sub>
    - `selected: Option<bool>`  <sub>:23</sub>
    - `has_sign_config: Option<bool>`  <sub>:24</sub>
- `pub struct BykcCourseDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:27</sub>
    - `id: i64`  <sub>:28</sub>
    - `name: String`  <sub>:29</sub>
    - `teacher: Option<String>`  <sub>:30</sub>
    - `position: Option<String>`  <sub>:31</sub>
    - `category: Option<String>`  <sub>:32</sub>
    - `subcategory: Option<String>`  <sub>:33</sub>
    - `details: Option<BykcCourseDetailsDto>`  <sub>:34</sub>
- `pub struct BykcCatalogDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:37</sub>
    - `terms: Vec<BykcSemesterDto>`  <sub>:38</sub>
    - `courses: Vec<BykcCourseDto>`  <sub>:39</sub>
    - `current_term: Option<BykcSemesterDto>` — Chosen by the shared Beijing semester policy, not by the device clock.  <sub>:41</sub>
- `pub struct BykcChosenRecordDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:44</sub>
    - `id: i64`  <sub>:45</sub>
    - `course: BykcCourseDto`  <sub>:46</sub>
    - `selected_at: Option<String>`  <sub>:47</sub>
    - `checkin: Option<i64>`  <sub>:48</sub>
    - `passed: Option<i64>`  <sub>:49</sub>
    - `score: Option<i64>`  <sub>:50</sub>
- `pub struct BykcChosenCoursesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:53</sub>
    - `term: Option<BykcSemesterDto>`  <sub>:54</sub>
    - `courses: Option<Vec<BykcChosenRecordDto>>` — `None` means no valid semester range was available, not zero selections.  <sub>:56</sub>
- `pub struct BykcStatisticsEntryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:59</sub>
    - `category: String`  <sub>:60</sub>
    - `subcategory: String`  <sub>:61</sub>
    - `required: i64`  <sub>:62</sub>
    - `completed: i64`  <sub>:63</sub>
- `pub struct BykcStatisticsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:66</sub>
    - `valid_course_count: Option<i64>`  <sub>:67</sub>
    - `entries: Vec<BykcStatisticsEntryDto>`  <sub>:68</sub>
- `pub struct BykcCatalogResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:71</sub>
    - `data: Option<BykcCatalogDto>`  <sub>:72</sub>
    - `failure: Option<FailureCode>`  <sub>:73</sub>
- `pub struct BykcChosenResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:76</sub>
    - `data: Option<BykcChosenCoursesDto>`  <sub>:77</sub>
    - `failure: Option<FailureCode>`  <sub>:78</sub>
- `pub struct BykcStatisticsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:81</sub>
    - `data: Option<BykcStatisticsDto>`  <sub>:82</sub>
    - `failure: Option<FailureCode>`  <sub>:83</sub>
- `pub async fn load_bykc(force_refresh: bool) -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:86</sub>
- `pub fn load_demo_bykc() -> BykcCatalogResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:97</sub>
- `pub async fn load_bykc_chosen(force_refresh: bool) -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:105</sub>
- `pub async fn load_bykc_statistics(force_refresh: bool) -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:110</sub>
- `pub fn load_demo_bykc_chosen() -> BykcChosenResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:116</sub>
- `pub fn load_demo_bykc_statistics() -> BykcStatisticsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/bykc.rs:120</sub>

## campus_info

- `pub struct NoticeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:4</sub>
    - `title: String`  <sub>:5</sub>
    - `summary: String`  <sub>:6</sub>
    - `published_at: String`  <sub>:7</sub>
    - `url: String`  <sub>:8</sub>
- `pub struct NoticesResponse` — A failure may accompany data only when it is a previous successful snapshot.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:12</sub>
    - `data: Option<Vec<NoticeDto>>`  <sub>:13</sub>
    - `failure: Option<FailureCode>`  <sub>:14</sub>
- `pub struct CampusCardBalanceResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:17</sub>
    - `balance_minor: Option<i64>`  <sub>:18</sub>
    - `fetched_at: Option<String>`  <sub>:19</sub>
    - `failure: Option<FailureCode>`  <sub>:20</sub>
    - `failure_detail: Option<String>`  <sub>:21</sub>
- `pub struct CareerEventDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:24</sub>
    - `id: String`  <sub>:25</sub>
    - `title: String`  <sub>:26</sub>
    - `campus: String`  <sub>:27</sub>
    - `place: String`  <sub>:28</sub>
    - `begins_at: String`  <sub>:29</sub>
    - `ends_at: String`  <sub>:30</sub>
    - `fair_type: String`  <sub>:31</sub>
    - `status: String`  <sub>:32</sub>
    - `url: String`  <sub>:33</sub>
- `pub struct CareerEventsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:36</sub>
    - `month: String`  <sub>:37</sub>
    - `events: Vec<CareerEventDto>`  <sub>:38</sub>
    - `fetched_at: String`  <sub>:39</sub>
- `pub struct CareerEventsResponse` — A failure may accompany data only when it is a previous successful snapshot.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:43</sub>
    - `data: Option<CareerEventsDto>`  <sub>:44</sub>
    - `failure: Option<FailureCode>`  <sub>:45</sub>
- `pub struct CampusActivityDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:48</sub>
    - `id: String`  <sub>:49</sub>
    - `title: String`  <sub>:50</sub>
    - `category: String`  <sub>:51</sub>
    - `published_at: String`  <sub>:52</sub>
    - `activity_time: String`  <sub>:53</sub>
    - `place: String`  <sub>:54</sub>
    - `url: String`  <sub>:55</sub>
- `pub struct CampusActivitiesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:58</sub>
    - `page: i32`  <sub>:59</sub>
    - `activities: Vec<CampusActivityDto>`  <sub>:60</sub>
    - `fetched_at: String`  <sub>:61</sub>
- `pub struct CampusActivitiesResponse` — Published and displayed dates stay separate fields; neither is a deadline.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:65</sub>
    - `data: Option<CampusActivitiesDto>`  <sub>:66</sub>
    - `failure: Option<FailureCode>`  <sub>:67</sub>
- `pub async fn load_notices(force_refresh: bool) -> NoticesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:70</sub>
- `pub async fn load_department_notices(department: String, force_refresh: bool) -> NoticesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:75</sub>
- `pub fn load_demo_notices() -> NoticesResponse {…}` — The demo campus data is the same typed value the native adapter produces,
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:115</sub>
- `pub async fn load_career_events(month: String, force_refresh: bool) -> CareerEventsResponse {…}` — Public career-calendar events for a school month (YYYY-MM). Read-only.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:129</sub>
- `pub async fn load_campus_activities(page: i32, force_refresh: bool) -> CampusActivitiesResponse {…}` — Public campus cultural activities (page 1-based). Read-only.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:179</sub>
- `pub async fn load_campus_card_balance() -> CampusCardBalanceResponse {…}` — Explicit, user-triggered campus-card balance read. No disk cache or bank data.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:226</sub>
- `pub fn load_demo_campus_card_balance() -> CampusCardBalanceResponse {…}` — Synthetic balance for the isolated demo workspace.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/campus_info.rs:248</sub>

## cgyy

- `pub struct CgyySiteDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:4</sub>
    - `id: i64`  <sub>:5</sub>
    - `name: String`  <sub>:6</sub>
    - `venue: String`  <sub>:7</sub>
    - `campus: String`  <sub>:8</sub>
    - `seats: Option<i64>`  <sub>:9</sub>
    - `open_start: String`  <sub>:10</sub>
    - `open_end: String`  <sub>:11</sub>
- `pub struct CgyySlotDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:14</sub>
    - `time: String`  <sub>:15</sub>
    - `status: String`  <sub>:16</sub>
- `pub struct CgyySpaceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:19</sub>
    - `name: String`  <sub>:20</sub>
    - `slots: Vec<CgyySlotDto>`  <sub>:21</sub>
- `pub struct CgyyDayDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:24</sub>
    - `site_id: i64`  <sub>:25</sub>
    - `date: String`  <sub>:26</sub>
    - `dates: Vec<String>`  <sub>:27</sub>
    - `spaces: Vec<CgyySpaceDto>`  <sub>:28</sub>
- `pub struct CgyyOrderDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:31</sub>
    - `order_status: Option<i64>`  <sub>:32</sub>
    - `check_status: Option<i64>`  <sub>:33</sub>
    - `can_cancel: bool`  <sub>:34</sub>
    - `id: i64`  <sub>:35</sub>
    - `place: String`  <sub>:36</sub>
    - `date: String`  <sub>:37</sub>
    - `time: String`  <sub>:38</sub>
    - `status: String`  <sub>:39</sub>
- `pub struct CgyyLockCodeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:42</sub>
    - `qr_code: Option<String>`  <sub>:43</sub>
    - `due_date: Option<String>`  <sub>:44</sub>
    - `trade_no: Option<String>`  <sub>:45</sub>
    - `venue_name: Option<String>`  <sub>:46</sub>
    - `site_name: Option<String>`  <sub>:47</sub>
    - `space_name: Option<String>`  <sub>:48</sub>
    - `order_name: Option<String>`  <sub>:49</sub>
    - `reservation_date: Option<String>`  <sub>:50</sub>
    - `reservation_date_detail: Option<String>`  <sub>:51</sub>
    - `reservation_start_date: Option<String>`  <sub>:52</sub>
    - `reservation_end_date: Option<String>`  <sub>:53</sub>
- `pub struct CgyyLoadResponse` — Exactly one shape field is `Some`; the rest stay `None` so Dart can switch
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:58</sub>
    - `venues: Option<Vec<CgyySiteDto>>`  <sub>:59</sub>
    - `day: Option<CgyyDayDto>`  <sub>:60</sub>
    - `orders: Option<Vec<CgyyOrderDto>>`  <sub>:61</sub>
    - `order: Option<CgyyOrderDto>`  <sub>:62</sub>
    - `lock_code: Option<CgyyLockCodeDto>`  <sub>:63</sub>
    - `failure: Option<FailureCode>`  <sub>:64</sub>
- `pub struct CgyyBookingChoiceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:67</sub>
    - `space_id: i64`  <sub>:68</sub>
    - `space_name: String`  <sub>:69</sub>
    - `time_id: i64`  <sub>:70</sub>
    - `time: String`  <sub>:71</sub>
- `pub struct CgyyPurposeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:74</sub>
    - `id: i64`  <sub>:75</sub>
    - `name: String`  <sub>:76</sub>
- `pub struct CgyyBookingOptionsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:79</sub>
    - `choices: Vec<CgyyBookingChoiceDto>`  <sub>:80</sub>
    - `purposes: Vec<CgyyPurposeDto>`  <sub>:81</sub>
    - `uses_fallback_purposes: bool`  <sub>:82</sub>
- `pub struct CgyyChallengeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:85</sub>
    - `id: String`  <sub>:86</sub>
    - `background: String`  <sub>:87</sub>
    - `jigsaw: String`  <sub>:88</sub>
- `pub struct CgyyReviewDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:91</sub>
    - `id: String`  <sub>:92</sub>
    - `orders: Vec<CgyyOrderDto>`  <sub>:93</sub>
- `pub struct CgyyActionResultDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:96</sub>
    - `state: String`  <sub>:97</sub>
    - `message: String`  <sub>:98</sub>
    - `options: Option<CgyyBookingOptionsDto>`  <sub>:99</sub>
    - `challenge: Option<CgyyChallengeDto>`  <sub>:100</sub>
    - `review: Option<CgyyReviewDto>`  <sub>:101</sub>
- `pub struct CgyyActionResultResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:104</sub>
    - `data: Option<CgyyActionResultDto>`  <sub>:105</sub>
    - `failure: Option<FailureCode>`  <sub>:106</sub>
- `pub async fn load_cgyy( kind: String, site_id: i64, date: String, force_refresh: bool, ) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:249</sub>
- `pub async fn execute_cgyy(command: String) -> CgyyActionResultResponse {…}` — User-confirmed CGYY commands; payload contains no upstream credentials.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:335</sub>
- `pub fn load_demo_cgyy(kind: String) -> CgyyLoadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs:359</sub>

## checkin

- `pub struct CheckinLoadProgressDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:4</sub>
    - `phase: String`  <sub>:5</sub>
    - `elapsed_ms: Option<i64>`  <sub>:6</sub>
- `pub struct CheckinLoadProgressResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:9</sub>
    - `data: Option<CheckinLoadProgressDto>`  <sub>:10</sub>
    - `failure: Option<FailureCode>`  <sub>:11</sub>
- `pub async fn load_checkin_today(force_refresh: bool) -> CheckInResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:14</sub>
- `pub async fn checkin_load_progress() -> CheckinLoadProgressResponse {…}` — Observe the current read without issuing any school request.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:26</sub>
- `pub async fn load_checkin_on_date(date: String, force_refresh: bool) -> CheckInResponse {…}` — Historical day in Asia/Shanghai, yyyy-MM-dd; no sign-in submission.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:54</sub>
- `pub async fn prepare_checkin_qr( course_id: String, revalidate_course: bool, offset_ms: u32, ) -> CheckInQrResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/checkin.rs:65</sub>

## classroom

- `pub async fn load_classrooms(scope: LiveScope, query: ClassroomQuery) -> ClassroomResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/classroom.rs:4</sub>

## cloud_print

- `pub enum CloudPrintColorDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:16</sub>
- `pub enum CloudPrintPaperDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:22</sub>
- `pub enum CloudPrintDuplexDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:29</sub>
- `pub struct CloudPrintOptionsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:35</sub>
    - `color: CloudPrintColorDto`  <sub>:36</sub>
    - `paper: CloudPrintPaperDto`  <sub>:37</sub>
    - `duplex: CloudPrintDuplexDto`  <sub>:38</sub>
    - `copies: u32`  <sub>:39</sub>
    - `page_from: Option<u32>`  <sub>:40</sub>
    - `page_to: Option<u32>`  <sub>:41</sub>
    - `convert_jpeg_to_pdf: bool`  <sub>:42</sub>
- `pub struct CloudPrintJobDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:45</sub>
    - `id: String`  <sub>:46</sub>
    - `name: String`  <sub>:47</sub>
    - `date: String`  <sub>:48</sub>
    - `time: String`  <sub>:49</sub>
    - `raw_create_time: String`  <sub>:50</sub>
    - `pages: Option<u32>`  <sub>:51</sub>
    - `copies: u32`  <sub>:52</sub>
- `pub struct CloudPrintJobsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:55</sub>
    - `jobs: Vec<CloudPrintJobDto>`  <sub>:56</sub>
    - `failure: Option<FailureCode>`  <sub>:57</sub>
    - `failure_detail: Option<String>`  <sub>:58</sub>
- `pub struct CloudPrintPreviewResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:61</sub>
    - `png_bytes: Option<Vec<u8>>`  <sub>:62</sub>
    - `failure: Option<FailureCode>`  <sub>:63</sub>
    - `failure_detail: Option<String>`  <sub>:64</sub>
- `pub enum CloudPrintStationStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:68</sub>
- `pub struct CloudPrintStationDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:75</sub>
    - `name: String`  <sub>:76</sub>
    - `group: Option<String>`  <sub>:77</sub>
    - `state: CloudPrintStationStateDto`  <sub>:78</sub>
    - `papers: Vec<String>`  <sub>:79</sub>
    - `capabilities: Vec<String>`  <sub>:80</sub>
- `pub struct CloudPrintStationsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:83</sub>
    - `stations: Vec<CloudPrintStationDto>`  <sub>:84</sub>
    - `failure: Option<FailureCode>`  <sub>:85</sub>
    - `failure_detail: Option<String>`  <sub>:86</sub>
- `pub async fn load_cloud_print_jobs(expected_account: String) -> CloudPrintJobsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:155</sub>
- `pub async fn load_cloud_print_preview( expected_account: String, job_id: String, raw_create_time: String, page: u32, ) -> CloudPrintPreviewResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:178</sub>
- `pub async fn load_cloud_print_stations(expected_account: String) -> CloudPrintStationsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:207</sub>
- `pub async fn upload_cloud_print_file( expected_account: String, name: String, bytes: Vec<u8>, options: CloudPrintOptionsDto, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:230</sub>
- `pub async fn delete_cloud_print_job(expected_account: String, job_id: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/cloud_print.rs:268</sub>

## evaluation

- `pub enum EvaluationCourseStatusDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:4</sub>
- `pub struct EvaluationCourseDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:10</sub>
    - `id: String`  <sub>:11</sub>
    - `course_name: String`  <sub>:12</sub>
    - `teacher_name: Option<String>`  <sub>:13</sub>
    - `questionnaire_name: Option<String>`  <sub>:14</sub>
    - `category: Option<String>`  <sub>:15</sub>
    - `status: EvaluationCourseStatusDto`  <sub>:16</sub>
- `pub struct TeachingEvaluationDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:19</sub>
    - `task_id: Option<String>`  <sub>:20</sub>
    - `task_name: Option<String>`  <sub>:21</sub>
    - `term: Option<String>`  <sub>:22</sub>
    - `courses: Vec<EvaluationCourseDto>`  <sub>:23</sub>
    - `fetched_at: String`  <sub>:24</sub>
    - `from_cache: bool`  <sub>:25</sub>
    - `stale: bool`  <sub>:26</sub>
- `pub struct TeachingEvaluationResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:29</sub>
    - `data: Option<TeachingEvaluationDto>`  <sub>:30</sub>
    - `failure: Option<FailureCode>`  <sub>:31</sub>
- `pub async fn load_teaching_evaluation( expected_account: String, force_refresh: bool, ) -> TeachingEvaluationResponse {…}` — Read-only teaching evaluation status check. Never submits evaluations.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/evaluation.rs:35</sub>

## exercise

- `pub struct ExerciseCountsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/exercise.rs:3</sub>
    - `credited: Option<u32>`  <sub>:4</sub>
    - `submitted: Option<u32>`  <sub>:5</sub>
    - `td: Option<u32>`  <sub>:6</sub>
    - `rewards: Option<u32>`  <sub>:7</sub>
    - `week: Option<u32>`  <sub>:8</sub>
    - `week_limit: Option<u32>`  <sub>:9</sub>
    - `target: Option<u32>`  <sub>:10</sub>
    - `total: Option<u32>`  <sub>:11</sub>
- `pub struct ExerciseResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/exercise.rs:13</sub>
    - `data: Option<ExerciseCountsDto>`  <sub>:14</sub>
    - `failure: Option<FailureCode>`  <sub>:15</sub>
- `pub async fn load_exercise_counts(expected_account: String) -> ExerciseResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/exercise.rs:18</sub>

## finance

- `pub struct FinanceIncomeEntryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/finance.rs:4</sub>
    - `id: String`  <sub>:5</sub>
    - `project: Option<String>`  <sub>:6</sub>
    - `description: Option<String>`  <sub>:7</sub>
    - `gross_minor: Option<i64>`  <sub>:8</sub>
    - `tax_minor: Option<i64>`  <sub>:9</sub>
    - `net_minor: Option<i64>`  <sub>:10</sub>
    - `tax_rate: Option<String>`  <sub>:11</sub>
    - `recorded_date: Option<String>`  <sub>:12</sub>
    - `year: Option<String>`  <sub>:13</sub>
    - `month: Option<String>`  <sub>:14</sub>
- `pub struct FinanceIncomeReportDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/finance.rs:17</sub>
    - `entries: Vec<FinanceIncomeEntryDto>`  <sub>:18</sub>
    - `total: u32`  <sub>:19</sub>
    - `fetched_at: String`  <sub>:20</sub>
- `pub struct FinanceIncomeResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/finance.rs:23</sub>
    - `data: Option<FinanceIncomeReportDto>`  <sub>:24</sub>
    - `failure: Option<FailureCode>`  <sub>:25</sub>
- `pub async fn load_finance_incomes(expected_account: String) -> FinanceIncomeResponse {…}` — Explicit on-demand student finance income read. No disk cache or bank numbers.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/finance.rs:29</sub>

## graduate

- `pub struct GraduateRowDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:4</sub>
    - `title: String`  <sub>:5</sub>
    - `detail: String`  <sub>:6</sub>
    - `is_course: bool` — Explicitly distinguishes a course with an unknown result from metadata.  <sub>:8</sub>
    - `completed: Option<bool>`  <sub>:9</sub>
    - `credit: Option<f64>`  <sub>:10</sub>
    - `semester: Option<String>`  <sub>:11</sub>
- `pub struct GraduateProgressDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:14</sub>
    - `required: Option<f64>`  <sub>:15</sub>
    - `earned: Option<f64>`  <sub>:16</sub>
    - `pending: Option<f64>`  <sub>:17</sub>
- `pub struct GraduateSectionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:20</sub>
    - `title: String`  <sub>:21</sub>
    - `rows: Vec<GraduateRowDto>`  <sub>:22</sub>
    - `progress: Option<GraduateProgressDto>`  <sub>:23</sub>
- `pub struct AcademicDataDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:26</sub>
    - `sections: Vec<GraduateSectionDto>`  <sub>:27</sub>
    - `notice: Option<String>`  <sub>:28</sub>
- `pub struct GraduateResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:31</sub>
    - `data: Option<AcademicDataDto>`  <sub>:32</sub>
    - `failure: Option<FailureCode>`  <sub>:33</sub>
- `pub enum GraduateCreditStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:36</sub>
- `pub struct GraduateCreditMetricsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:43</sub>
    - `state: GraduateCreditStateDto`  <sub>:44</sub>
    - `required: Option<f64>`  <sub>:45</sub>
    - `earned: Option<f64>`  <sub>:46</sub>
    - `pending: Option<f64>`  <sub>:47</sub>
    - `remaining: Option<f64>` — Derived only from this node's official requirement and earned credits.  <sub>:49</sub>
    - `ratio: Option<f64>`  <sub>:50</sub>
- `pub struct GraduateCreditRowDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:53</sub>
    - `title: String`  <sub>:54</sub>
    - `detail: String`  <sub>:55</sub>
    - `is_course: bool`  <sub>:56</sub>
    - `completed: Option<bool>`  <sub>:57</sub>
    - `credit: Option<f64>`  <sub>:58</sub>
    - `semester: Option<String>`  <sub>:59</sub>
- `pub struct GraduateCreditNodeDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:62</sub>
    - `source_index: u32` — Source ordinal, not an inferred category/group relationship.  <sub>:64</sub>
    - `title: String`  <sub>:65</sub>
    - `progress: Option<GraduateCreditMetricsDto>`  <sub>:66</sub>
    - `rows: Vec<GraduateCreditRowDto>`  <sub>:67</sub>
- `pub struct GraduateCreditMapDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:70</sub>
    - `summary: Option<GraduateCreditNodeDto>`  <sub>:71</sub>
    - `nodes: Vec<GraduateCreditNodeDto>`  <sub>:72</sub>
    - `notice: Option<String>`  <sub>:73</sub>
- `pub struct GraduateCreditMapResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:76</sub>
    - `data: Option<GraduateCreditMapDto>`  <sub>:77</sub>
    - `failure: Option<FailureCode>`  <sub>:78</sub>
- `pub async fn load_graduate_part(report: bool, force_refresh: bool) -> GraduateResponse {…}` — Independently cached sections, allowing Flutter to render the first response
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:83</sub>
- `pub fn load_demo_graduate_status() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:99</sub>
- `pub fn load_demo_graduate() -> GraduateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:110</sub>
- `pub async fn load_graduate_credit_map( expected_account: String, force_refresh: bool, ) -> GraduateCreditMapResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/graduate.rs:163</sub>

## homework

- `pub struct HomeworkDetailResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:4</sub>
    - `source_url: Option<String>`  <sub>:5</sub>
    - `content: Option<String>`  <sub>:6</sub>
    - `published_at: Option<String>`  <sub>:7</sub>
    - `due_at: Option<String>`  <sub>:8</sub>
    - `score: Option<String>`  <sub>:9</sub>
    - `status: String`  <sub>:10</sub>
    - `submitted_at: Option<String>`  <sub>:11</sub>
    - `stale: bool`  <sub>:12</sub>
    - `failure: Option<FailureCode>`  <sub>:13</sub>
- `pub struct HomeworkAttachmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:16</sub>
    - `id: String`  <sub>:17</sub>
    - `name: String`  <sub>:18</sub>
    - `kind: String`  <sub>:19</sub>
- `pub struct HomeworkWorkspaceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:22</sub>
    - `assignment_id: String`  <sub>:23</sub>
    - `allowed_methods: Vec<String>`  <sub>:24</sub>
    - `allowed_extensions: Vec<String>`  <sub>:25</sub>
    - `submission_limit: Option<u32>`  <sub>:26</sub>
    - `submitted_count: Option<u32>`  <sub>:27</sub>
    - `returned: bool`  <sub>:28</sub>
    - `submitted_text: Option<String>`  <sub>:29</sub>
    - `feedback: Option<String>`  <sub>:30</sub>
    - `attachments: Vec<HomeworkAttachmentDto>`  <sub>:31</sub>
    - `can_submit_file: bool`  <sub>:32</sub>
    - `blocked_reason: Option<String>`  <sub>:33</sub>
    - `file_limit_bytes: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:35</sub>
- `pub struct HomeworkFileWorkspaceResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:38</sub>
    - `data: Option<HomeworkWorkspaceDto>`  <sub>:39</sub>
    - `failure: Option<FailureCode>`  <sub>:40</sub>
- `pub struct HomeworkUploadReceiptDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:43</sub>
    - `handle: String`  <sub>:44</sub>
    - `file_name: String`  <sub>:45</sub>
    - `size: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:47</sub>
- `pub struct HomeworkUploadResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:50</sub>
    - `data: Option<HomeworkUploadReceiptDto>`  <sub>:51</sub>
    - `failure: Option<FailureCode>`  <sub>:52</sub>
- `pub struct HomeworkFileDownloadResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:55</sub>
    - `name: Option<String>`  <sub>:56</sub>
    - `bytes: Option<Vec<u8>>`  <sub>:57</sub>
    - `failure: Option<FailureCode>`  <sub>:58</sub>
- `pub struct HomeworkPendingSubmissionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:61</sub>
    - `handle: String`  <sub>:62</sub>
    - `assignment_id: String`  <sub>:63</sub>
    - `file_name: String`  <sub>:64</sub>
    - `size: i64` — Widened from `u64`; the 20 MB upload cap keeps this lossless.  <sub>:66</sub>
- `pub struct HomeworkPendingResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:69</sub>
    - `data: Option<Vec<HomeworkPendingSubmissionDto>>`  <sub>:70</sub>
    - `failure: Option<FailureCode>`  <sub>:71</sub>
- `pub enum HomeworkCapabilityStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:74</sub>
- `pub struct HomeworkCapabilityEvidenceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:83</sub>
    - `capability: String`  <sub>:84</sub>
    - `state: HomeworkCapabilityStateDto`  <sub>:85</sub>
    - `reason: String`  <sub>:86</sub>
    - `evidence: String`  <sub>:87</sub>
- `pub struct HomeworkCapabilitiesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:90</sub>
    - `data: Option<Vec<HomeworkCapabilityEvidenceDto>>`  <sub>:91</sub>
    - `failure: Option<FailureCode>`  <sub>:92</sub>
- `pub struct HomeworkRecoveryResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:95</sub>
    - `configured: Option<bool>` — `Some(true)` only after the store accepted the private directory.  <sub>:97</sub>
    - `failure: Option<FailureCode>`  <sub>:98</sub>
- `pub async fn load_homework(force_refresh: bool) -> crate::api::mirror::HomeworkResponse {…}` — Real SPOC list, API.md §7.1. Demo remains an explicit separate command.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:104</sub>
- `pub(super) fn homework_response( result: Result<ginkgo_core::application::HomeworkOutcome, AppError>, ) -> crate::api::mirror::HomeworkResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:117</sub>
- `pub async fn load_homework_detail( assignment_id: String, force_refresh: bool, ) -> HomeworkDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:140</sub>
- `pub async fn homework_file_workspace( expected_account: String, assignment_id: String, ) -> HomeworkFileWorkspaceResponse {…}` — Homework business JSON only; raw SPOC payloads never leave upstream.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:242</sub>
- `pub async fn upload_homework_file( expected_account: String, assignment_id: String, name: String, bytes: Vec<u8>, ) -> HomeworkUploadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:264</sub>
- `pub async fn submit_homework_file( expected_account: String, handle: String, confirmed: bool, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:314</sub>
- `pub async fn reconcile_homework_file(expected_account: String, handle: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:322</sub>
- `pub async fn download_homework_file( expected_account: String, assignment_id: String, attachment_id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:355</sub>
- `pub async fn configure_homework_recovery( expected_account: String, storage_root: String, ) -> HomeworkRecoveryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:380</sub>
- `pub async fn pending_homework_submissions( expected_account: String, assignment_id: Option<String>, ) -> HomeworkPendingResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:405</sub>
- `pub async fn homework_capabilities( expected_account: String, assignment_id: String, ) -> HomeworkCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/homework.rs:436</sub>

## learning

- `pub struct LearningCourseDto` — Learning queries return business DTO JSON, never school response envelopes.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:6</sub>
    - `id: String`  <sub>:7</sub>
    - `name: String`  <sub>:8</sub>
    - `teacher: Option<String>`  <sub>:9</sub>
    - `term: Option<String>`  <sub>:10</sub>
    - `source_url: String`  <sub>:11</sub>
- `pub struct LearningCoursesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:14</sub>
    - `data: Option<Vec<LearningCourseDto>>`  <sub>:15</sub>
    - `failure: Option<FailureCode>`  <sub>:16</sub>
- `pub struct CourseAnnouncementDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:19</sub>
    - `id: String`  <sub>:20</sub>
    - `title: String`  <sub>:21</sub>
    - `published_at: Option<String>`  <sub>:22</sub>
- `pub struct CourseAnnouncementsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:25</sub>
    - `data: Option<Vec<CourseAnnouncementDto>>`  <sub>:26</sub>
    - `failure: Option<FailureCode>`  <sub>:27</sub>
- `pub struct LearningAttachmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:30</sub>
    - `id: String`  <sub>:31</sub>
    - `name: String`  <sub>:32</sub>
- `pub struct CourseAnnouncementDetailDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:35</sub>
    - `id: String`  <sub>:36</sub>
    - `title: String`  <sub>:37</sub>
    - `content: Option<String>`  <sub>:38</sub>
    - `attachments: Vec<LearningAttachmentDto>`  <sub>:39</sub>
- `pub struct CourseAnnouncementDetailResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:42</sub>
    - `data: Option<CourseAnnouncementDetailDto>`  <sub>:43</sub>
    - `failure: Option<FailureCode>`  <sub>:44</sub>
- `pub struct CourseResourceDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:47</sub>
    - `id: String`  <sub>:48</sub>
    - `name: String`  <sub>:49</sub>
    - `folder: bool`  <sub>:50</sub>
    - `downloadable: bool`  <sub>:51</sub>
    - `updated_at: Option<String>`  <sub>:52</sub>
    - `extension: Option<String>`  <sub>:53</sub>
- `pub struct CourseResourcePageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:56</sub>
    - `items: Vec<CourseResourceDto>`  <sub>:57</sub>
    - `page: u32`  <sub>:58</sub>
    - `has_next: bool`  <sub>:59</sub>
- `pub struct CourseResourcePageResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:62</sub>
    - `data: Option<CourseResourcePageDto>`  <sub>:63</sub>
    - `failure: Option<FailureCode>`  <sub>:64</sub>
- `pub struct CourseAssessmentDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:67</sub>
    - `id: String`  <sub>:68</sub>
    - `title: String`  <sub>:69</sub>
    - `starts_at: Option<String>`  <sub>:70</sub>
    - `due_at: Option<String>`  <sub>:71</sub>
    - `score: Option<String>`  <sub>:72</sub>
    - `source_url: String`  <sub>:73</sub>
- `pub struct CourseAssessmentsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:76</sub>
    - `data: Option<Vec<CourseAssessmentDto>>`  <sub>:77</sub>
    - `failure: Option<FailureCode>`  <sub>:78</sub>
- `pub enum LearningColumnKindDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:81</sub>
- `pub struct LearningColumnDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:86</sub>
    - `id: String`  <sub>:87</sub>
    - `name: String`  <sub>:88</sub>
    - `kind: LearningColumnKindDto`  <sub>:89</sub>
- `pub struct LearningColumnsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:92</sub>
    - `data: Option<Vec<LearningColumnDto>>`  <sub>:93</sub>
    - `failure: Option<FailureCode>`  <sub>:94</sub>
- `pub enum LearningCapabilityStateDto`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:97</sub>
- `pub struct LearningCapabilitiesDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:106</sub>
    - `columns: LearningCapabilityStateDto`  <sub>:107</sub>
    - `announcements: LearningCapabilityStateDto`  <sub>:108</sub>
    - `resources: LearningCapabilityStateDto`  <sub>:109</sub>
    - `assessments: LearningCapabilityStateDto`  <sub>:110</sub>
    - `resource_download: LearningCapabilityStateDto`  <sub>:111</sub>
    - `announcement_download: LearningCapabilityStateDto`  <sub>:112</sub>
- `pub struct LearningCapabilitiesResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:115</sub>
    - `data: Option<LearningCapabilitiesDto>`  <sub>:116</sub>
    - `failure: Option<FailureCode>`  <sub>:117</sub>
- `pub async fn learning_courses(expected_account: String, force: bool) -> LearningCoursesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:120</sub>
- `pub async fn course_announcements( expected_account: String, course: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:146</sub>
- `pub async fn course_resources( expected_account: String, course: String, folder: Option<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:173</sub>
- `pub async fn course_assessments( expected_account: String, course: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:203</sub>
- `pub async fn course_announcement_detail( expected_account: String, course: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:233</sub>
- `pub async fn course_resource_download( expected_account: String, course: String, folder: Option<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:273</sub>
- `pub async fn course_announcement_attachment( expected_account: String, course: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:290</sub>
- `pub async fn course_learning_columns( expected_account: String, course: String, force: bool, ) -> LearningColumnsResponse {…}` — Explicit module context; all identifiers are revalidated by the source.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:307</sub>
- `pub async fn course_learning_capabilities( expected_account: String, course: String, ) -> LearningCapabilitiesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:341</sub>
- `pub async fn course_announcements_in( expected_account: String, course: String, column: String, force: bool, ) -> CourseAnnouncementsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:363</sub>
- `pub async fn course_assessments_in( expected_account: String, course: String, column: String, force: bool, ) -> CourseAssessmentsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:391</sub>
- `pub async fn course_announcement_detail_in( expected_account: String, course: String, column: String, id: String, ) -> CourseAnnouncementDetailResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:422</sub>
- `pub async fn course_announcement_attachment_in( expected_account: String, course: String, column: String, id: String, file: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:446</sub>
- `pub async fn course_resources_at( expected_account: String, course: String, path: Vec<String>, page: u32, force: bool, ) -> CourseResourcePageResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:463</sub>
- `pub async fn course_resource_download_at( expected_account: String, course: String, path: Vec<String>, page: u32, id: String, ) -> HomeworkFileDownloadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/learning.rs:484</sub>

## library

- `pub struct LibraryHistoryResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:4</sub>
    - `bookings: Vec<crate::api::mirror::LibraryBooking>`  <sub>:5</sub>
    - `page: i32`  <sub>:6</sub>
    - `page_size: i32`  <sub>:7</sub>
    - `total: Option<i32>`  <sub>:8</sub>
    - `has_next: bool`  <sub>:9</sub>
    - `fetched_at: Option<String>`  <sub>:10</sub>
    - `from_cache: bool`  <sub>:11</sub>
    - `stale: bool`  <sub>:12</sub>
    - `failure: Option<FailureCode>`  <sub>:13</sub>
    - `failure_detail: Option<String>`  <sub>:14</sub>
- `pub enum LibraryQrKind`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:18</sub>
- `pub struct LibraryQrResolutionResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:24</sub>
    - `kind: LibraryQrKind`  <sub>:25</sub>
    - `isbn: Option<String>`  <sub>:26</sub>
    - `area_id: Option<String>`  <sub>:27</sub>
    - `area_name: Option<String>`  <sub>:28</sub>
    - `seat_id: Option<String>`  <sub>:29</sub>
    - `seat: Option<crate::api::mirror::LibrarySeat>`  <sub>:30</sub>
    - `slots: Vec<crate::api::mirror::LibrarySlot>`  <sub>:31</sub>
    - `default_slot_id: Option<String>`  <sub>:32</sub>
    - `matched_booking: Option<crate::api::mirror::LibraryBooking>`  <sub>:33</sub>
    - `active_bookings: Vec<crate::api::mirror::LibraryBooking>`  <sub>:34</sub>
    - `message: String`  <sub>:35</sub>
    - `failure: Option<FailureCode>`  <sub>:36</sub>
    - `failure_detail: Option<String>`  <sub>:37</sub>
- `pub struct CountPairDto` — Public counts only. No school identity or library token is serialized.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:41</sub>
    - `available: i32`  <sub>:42</sub>
    - `total: i32`  <sub>:43</sub>
- `pub struct ReadingRoomDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:46</sub>
    - `name: String`  <sub>:47</sub>
    - `people: i32`  <sub>:48</sub>
- `pub struct LibraryCampusStatsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:51</sub>
    - `id: String`  <sub>:52</sub>
    - `name: String`  <sub>:53</sub>
    - `people: i32`  <sub>:54</sub>
    - `reading_rooms: Vec<ReadingRoomDto>`  <sub>:55</sub>
    - `seats: Option<CountPairDto>` — Absent means the school did not publish that resource, not zero.  <sub>:57</sub>
    - `study_rooms: Option<CountPairDto>`  <sub>:58</sub>
    - `lockers: Option<CountPairDto>`  <sub>:59</sub>
- `pub struct LibraryStatsDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:62</sub>
    - `campuses: Vec<LibraryCampusStatsDto>`  <sub>:63</sub>
    - `fetched_at: Option<String>`  <sub>:64</sub>
    - `from_cache: bool`  <sub>:65</sub>
- `pub struct LibraryStatsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:68</sub>
    - `data: Option<LibraryStatsDto>`  <sub>:69</sub>
    - `failure: Option<FailureCode>`  <sub>:70</sub>
- `pub async fn load_library_venues(force_refresh: bool) -> LibraryVenuesResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:73</sub>
- `pub async fn load_library_areas(library_id: String) -> LibraryAreasResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:105</sub>
- `pub async fn load_library_slots(area_id: String) -> LibrarySlotsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:124</sub>
- `pub async fn load_library_seats( area_id: String, slot_id: String, day: String, start: String, end: String, ) -> LibrarySeatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:143</sub>
- `pub async fn load_library_bookings(force_refresh: bool) -> LibraryBookingsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:170</sub>
- `pub async fn load_library_history(page: i32, force_refresh: bool) -> LibraryHistoryResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:202</sub>
- `pub fn load_demo_library_history(page: i32) -> LibraryHistoryResponse {…}` — Synthetic page runs the same domain parser as live history.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:248</sub>
- `pub fn resolve_demo_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:278</sub>
- `pub async fn resolve_library_qr(raw: String) -> LibraryQrResolutionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:288</sub>
- `pub async fn load_library_stats(force_refresh: bool) -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:357</sub>
- `pub fn load_demo_library_stats() -> LibraryStatsResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:404</sub>
- `pub async fn reserve_library_seat( area_id: String, seat_id: String, slot: crate::api::mirror::LibrarySlot, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:421</sub>
- `pub async fn perform_library_action(booking_id: String, action: String) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library.rs:463</sub>

## library_loans

- `pub fn library_loans_portal_url() -> String {…}` — Public website metadata only. Does not initialize an authenticated session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:6</sub>
- `pub struct LibraryLoanDto` — Explicit private read, scoped to the caller's account. No disk cache or writes.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:11</sub>
    - `id: String`  <sub>:12</sub>
    - `title: Option<String>`  <sub>:13</sub>
    - `author: Option<String>`  <sub>:14</sub>
    - `call_number: Option<String>`  <sub>:15</sub>
    - `borrowed_at: Option<String>`  <sub>:16</sub>
    - `due_at: Option<String>`  <sub>:17</sub>
- `pub struct LibraryLoanPageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:20</sub>
    - `items: Vec<LibraryLoanDto>`  <sub>:21</sub>
    - `page: u32`  <sub>:22</sub>
    - `total: u32`  <sub>:23</sub>
    - `has_more: bool`  <sub>:24</sub>
- `pub struct LibraryLoansResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:27</sub>
    - `data: Option<LibraryLoanPageDto>`  <sub>:28</sub>
    - `failure: Option<FailureCode>`  <sub>:29</sub>
- `pub async fn load_library_loans(expected_account: String, page: u32) -> LibraryLoansResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/library_loans.rs:32</sub>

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

- `pub struct PortalMetricDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:4</sub>
    - `value: String`  <sub>:5</sub>
    - `unit: Option<String>`  <sub>:6</sub>
- `pub struct NetworkTrafficProductDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:9</sub>
    - `product_name: Option<String>`  <sub>:10</sub>
    - `used_text: String`  <sub>:11</sub>
    - `free_remaining_text: String`  <sub>:12</sub>
    - `paid_remaining_text: String`  <sub>:13</sub>
    - `package_count: u32`  <sub>:14</sub>
- `pub struct NetworkAccountDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:17</sub>
    - `net_fee_minor: Option<i64>`  <sub>:18</sub>
    - `net_fee_failure: Option<FailureCode>`  <sub>:19</sub>
    - `unreturned_books: Option<PortalMetricDto>`  <sub>:20</sub>
    - `unread_mail: Option<PortalMetricDto>`  <sub>:21</sub>
    - `cloud_drive_free: Option<PortalMetricDto>`  <sub>:22</sub>
    - `portal_failure: Option<FailureCode>`  <sub>:23</sub>
    - `traffic_products: Vec<NetworkTrafficProductDto>`  <sub>:24</sub>
    - `traffic_failure: Option<FailureCode>`  <sub>:25</sub>
    - `fetched_at: String`  <sub>:26</sub>
- `pub struct NetworkAccountResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:29</sub>
    - `data: Option<NetworkAccountDto>`  <sub>:30</sub>
    - `failure: Option<FailureCode>`  <sub>:31</sub>
- `pub async fn load_network_account(expected_account: String) -> NetworkAccountResponse {…}` — Explicit on-demand portal metrics & campus network traffic read. No recharge writes.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/network_account.rs:35</sub>

## public_catalog

- `pub struct BookHitDto` — Public OPAC search (read-only, anonymous). Payload is the projected page.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:5</sub>
    - `bib_id: String`  <sub>:6</sub>
    - `title: String`  <sub>:7</sub>
    - `author: String`  <sub>:8</sub>
    - `publisher: String`  <sub>:9</sub>
    - `year: String`  <sub>:10</sub>
    - `callno: String`  <sub>:11</sub>
    - `isbn: String`  <sub>:12</sub>
    - `items_available: Option<i64>` — Reported copy availability, or `None` when the source stays silent.  <sub>:14</sub>
    - `item_count: Option<i64>`  <sub>:15</sub>
- `pub struct BookPageDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:18</sub>
    - `page: i64`  <sub>:19</sub>
    - `page_size: i64`  <sub>:20</sub>
    - `total: i64`  <sub>:21</sub>
    - `actual_total: i64`  <sub>:22</sub>
    - `items: Vec<BookHitDto>`  <sub>:23</sub>
    - `has_more: bool` — True when the school reported more matches than this page returned.  <sub>:25</sub>
- `pub struct BookPageResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:28</sub>
    - `data: Option<BookPageDto>`  <sub>:29</sub>
    - `failure: Option<FailureCode>`  <sub>:30</sub>
- `pub struct ShuttleRunDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:33</sub>
    - `index: String`  <sub>:34</sub>
    - `time: String`  <sub>:35</sub>
    - `capacity: String`  <sub>:36</sub>
- `pub struct ShuttleSectionDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:39</sub>
    - `label: String`  <sub>:40</sub>
    - `left: Vec<ShuttleRunDto>`  <sub>:41</sub>
    - `right: Vec<ShuttleRunDto>`  <sub>:42</sub>
- `pub struct ShuttleTableDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:45</sub>
    - `left: String`  <sub>:46</sub>
    - `right: String`  <sub>:47</sub>
    - `sections: Vec<ShuttleSectionDto>`  <sub>:48</sub>
- `pub struct ShuttleTimetableDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:51</sub>
    - `tables: Vec<ShuttleTableDto>`  <sub>:52</sub>
    - `source: String`  <sub>:53</sub>
    - `live_source: String`  <sub>:54</sub>
- `pub struct ShuttleTimetableResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:57</sub>
    - `data: Option<ShuttleTimetableDto>`  <sub>:58</sub>
    - `failure: Option<FailureCode>`  <sub>:59</sub>
- `pub struct BookHoldingDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:62</sub>
    - `call_no: String`  <sub>:63</sub>
    - `bar_code: String`  <sub>:64</sub>
    - `library: String`  <sub>:65</sub>
    - `location: String`  <sub>:66</sub>
    - `status: String` — The school's own status text; never a local available/unavailable flag.  <sub>:68</sub>
- `pub struct BookHoldingsResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:71</sub>
    - `data: Option<Vec<BookHoldingDto>>`  <sub>:72</sub>
    - `failure: Option<FailureCode>`  <sub>:73</sub>
- `pub async fn load_library_books( query: String, page: i64, sort: String, descending: bool, ) -> BookPageResponse {…}` — Public OPAC search. Read-only, anonymous and bounded by the public service.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:77</sub>
- `pub async fn load_shuttle_timetable() -> ShuttleTimetableResponse {…}` — Published shuttle timetable. Public page, no identity, no ticketing.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:125</sub>
- `pub async fn load_library_holdings(bib_id: String) -> BookHoldingsResponse {…}` — Public holdings for one bib id. The nested JSON string is decoded in Rust.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/public_catalog.rs:174</sub>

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

- `pub struct LearningSnapshotResponse` — Transient archive bytes. Hosts must use explicitly opted-in encrypted storage.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:5</sub>
    - `bytes: Option<Vec<u8>>`  <sub>:6</sub>
    - `failure: Option<FailureCode>`  <sub>:7</sub>
- `pub struct SnapshotImportResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:10</sub>
    - `imported: Option<u32>` — Count of snapshots actually merged, not the number offered.  <sub>:12</sub>
    - `failure: Option<FailureCode>`  <sub>:13</sub>
- `pub async fn export_learning_snapshots(expected_account: String) -> LearningSnapshotResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:16</sub>
- `pub async fn import_learning_snapshots( expected_account: String, bytes: Vec<u8>, ) -> SnapshotImportResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/snapshots.rs:34</sub>

## tasks

- `pub struct LocalTaskDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/tasks.rs:4</sub>
    - `id: String`  <sub>:5</sub>
    - `title: String`  <sub>:6</sub>
    - `due: String` — Empty means no deadline; a calendar date stays a date.  <sub>:8</sub>
    - `completed: bool`  <sub>:9</sub>
    - `source_assignment_id: Option<String>` — Set only for a historical record linked to a school assignment.  <sub>:11</sub>
- `pub struct LocalTasksResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/tasks.rs:14</sub>
    - `data: Option<Vec<LocalTaskDto>>`  <sub>:15</sub>
    - `failure: Option<FailureCode>`  <sub>:16</sub>
- `pub async fn edit_tasks( root: String, demo: bool, action: String, id: Option<String>, title: Option<String>, due: Option<String>, completed: Option<bool>, ) -> LocalTasksResponse {…}` — Local CRUD only. Account identity comes from Rust, never a Dart-supplied identifier.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/tasks.rs:20</sub>

## updates

- `pub struct UpdateDownloadDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:4</sub>
    - `version: String`  <sub>:5</sub>
    - `name: String`  <sub>:6</sub>
    - `url: String`  <sub>:7</sub>
    - `api_url: String`  <sub>:8</sub>
    - `size: i64` — Upstream only ever publishes a verified asset inside  <sub>:11</sub>
    - `sha256: String`  <sub>:12</sub>
    - `signature: Option<String>`  <sub>:13</sub>
- `pub struct UpdateSummaryDto`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:16</sub>
    - `current: String`  <sub>:17</sub>
    - `latest: Option<String>`  <sub>:18</sub>
    - `available: bool`  <sub>:19</sub>
    - `page_url: Option<String>`  <sub>:20</sub>
    - `notes: Option<String>`  <sub>:21</sub>
    - `apk_available: bool`  <sub>:22</sub>
    - `download: Option<UpdateDownloadDto>`  <sub>:23</sub>
- `pub struct UpdateResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:26</sub>
    - `data: Option<UpdateSummaryDto>`  <sub>:27</sub>
    - `failure: Option<FailureCode>`  <sub>:28</sub>
- `pub async fn check_android_update(current: String) -> UpdateResponse {…}` — Deliberately independent from login, school routes and account caches.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:32</sub>
- `pub enum UpdatePlatform`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:36</sub>
- `pub async fn check_platform_update(current: String, platform: UpdatePlatform) -> UpdateResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:43</sub>
- `pub fn verify_update_signature(digest: Vec<u8>, signature: String) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:54</sub>
- `pub fn update_resume_offset( size: i32, offset: i32, status: i32, length: i32, range: Option<String>, ) -> Option<i32> {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/updates.rs:58</sub>

## upload_buffer

- `pub struct UploadBuffer`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:17</sub>
- `pub fn start_upload_buffer(expected_account: String, size: u32) -> Result<UploadBuffer, String> {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:23</sub>
- `pub fn append_upload_chunk(buffer: &mut UploadBuffer, offset: u32, chunk: Vec<u8>) -> bool {…}` — Invalid or repeated chunks invalidate the whole buffer. No replays.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:43</sub>
- `pub async fn upload_buffer_to_bhpan( expected_account: String, parent_id: String, scope: BhpanScopeDto, name: String, buffer: UploadBuffer, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:72</sub>
- `pub async fn upload_buffer_to_cloud_print( expected_account: String, name: String, buffer: UploadBuffer, options: CloudPrintOptionsDto, ) -> MutationResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:85</sub>
- `pub async fn upload_buffer_to_homework( expected_account: String, assignment_id: String, name: String, buffer: UploadBuffer, ) -> HomeworkUploadResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live/upload_buffer.rs:97</sub>

## live

- `pub enum RouteChoice`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:27</sub>
- `pub enum SessionState`
  <sub>enum · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:34</sub>
- `pub struct SessionResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:40</sub>
    - `state: SessionState`  <sub>:41</sub>
    - `account: Option<String>`  <sub>:42</sub>
    - `name: Option<String>`  <sub>:43</sub>
    - `captcha_id: Option<String>`  <sub>:44</sub>
    - `captcha_image_url: Option<String>`  <sub>:45</sub>
    - `remembered: bool`  <sub>:46</sub>
    - `route: Option<RouteChoice>`  <sub>:47</sub>
    - `failure: Option<FailureCode>`  <sub>:48</sub>
    - `failure_detail: Option<String>`  <sub>:49</sub>
- `pub struct LiveScope`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:52</sub>
    - `campus: i32`  <sub>:53</sub>
    - `date: String`  <sub>:54</sub>
    - `force_refresh: bool`  <sub>:55</sub>
- `pub struct SavedCredentialResponse`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:58</sub>
    - `account: Option<String>`  <sub>:59</sub>
    - `password: Option<String>`  <sub>:60</sub>
    - `failure: Option<FailureCode>`  <sub>:61</sub>
- `pub struct BackgroundReminderRead`
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:64</sub>
    - `account: Option<String>`  <sub>:65</sub>
    - `checkin: Option<CheckInResponse>`  <sub>:66</sub>
    - `homework: Option<super::mirror::HomeworkResponse>`  <sub>:67</sub>
    - `failure: Option<FailureCode>`  <sub>:68</sub>
- `pub struct MutationResponse` — User-confirmed write. Never retries the mutation and never exposes raw upstream text.
  <sub>struct · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:73</sub>
    - `state: String`  <sub>:74</sub>
    - `message: String`  <sub>:75</sub>
- `pub async fn login( account: String, password: String, captcha: Option<String>, remember: bool, ) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:78</sub>
- `pub async fn restore_session() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:87</sub>
- `pub async fn load_saved_credential() -> SavedCredentialResponse {…}` — Reads the single saved credential from the platform secure vault on a
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:94</sub>
- `pub async fn last_verified_route() -> Option<RouteChoice> {…}` — Local observation only: never initialize a client or probe the school.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:125</sub>
- `pub async fn switch_verified_route( expected_account: String, route: RouteChoice, ) -> Option<FailureCode> {…}` — Explicit workspace action. Unlike login setup, never discards a valid session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:135</sub>
- `pub async fn read_background_reminders( owner: String, checkin: bool, homework: bool, ) -> BackgroundReminderRead {…}` — Cookie-only reads; never calls the interactive/saved-password restore API.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:151</sub>
- `pub async fn sign_out() -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:159</sub>
- `pub async fn set_route(route: RouteChoice) -> SessionResponse {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:165</sub>
- `pub async fn clear_cache() -> bool {…}`
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:173</sub>
- `pub fn verify_credential_storage(account: String, secret: String) -> bool {…}` — Device-acceptance diagnostic: write, read and delete one synthetic secret.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:183</sub>
- `pub fn student_service_url(id: String) -> Option<String> {…}` — Public destination metadata; does not initialize an authenticated session.
  <sub>fn · rust/crates/ginkgo_flutter_bridge/src/api/live.rs:189</sub>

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
