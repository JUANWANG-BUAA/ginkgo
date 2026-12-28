# 上游解析（ginkgo_upstream::codecs）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
响应结构到领域值的映射；不推断缺失字段。

## 目录

- [bhpan](#bhpan) (23)
- [bykc](#bykc) (4)
- [campus_card](#campuscard) (3)
- [cgyy](#cgyy) (10)
- [checkin](#checkin) (6)
- [classroom](#classroom) (1)
- [cloud_print](#cloudprint) (6)
- [evaluation](#evaluation) (5)
- [exercise](#exercise) (4)
- [finance](#finance) (4)
- [grades](#grades) (1)
- [graduate](#graduate) (3)
- [homework](#homework) (5)
- [html](#html) (11)
- [json](#json) (9)
- [announcements](#announcements) (2)
- [assessments](#assessments) (1)
- [mod](#mod) (7)
- [resources](#resources) (1)
- [library](#library) (8)
- [library_books](#librarybooks) (6)
- [library_loans](#libraryloans) (2)
- [library_mutation](#librarymutation) (2)
- [library_qr](#libraryqr) (4)
- [library_stats](#librarystats) (1)
- [portal](#portal) (10)
- [quantity](#quantity) (3)
- [traffic](#traffic) (1)
- [notices](#notices) (2)
- [graduate](#graduate) (4)
- [schedule](#schedule) (4)
- [shuttle](#shuttle) (2)
- [today](#today) (1)
- [updates](#updates) (4)

## bhpan

- `pub struct ShareLinkMeta` — Parsed metadata from `GET /api/shared-link/v1/links/{id}`.
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:19</sub>
    - `title: String`  <sub>:20</sub>
    - `password_required: bool`  <sub>:21</sub>
    - `expires_at: Option<String>`  <sub>:22</sub>
    - `is_anonymous: bool`  <sub>:23</sub>
- `pub struct OsDownloadAuth` — Parsed single-file download authorization from `POST /api/efast/v1/file/osdownload`.
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:28</sub>
    - `name: Option<String>`  <sub>:29</sub>
    - `size: Option<u64>`  <sub>:30</sub>
    - `url: String`  <sub>:31</sub>
    - `headers: Vec<(String, String)>`  <sub>:32</sub>
- `pub struct OsBeginUploadAuth` — Parsed single-file POST upload authorization from `POST /api/efast/v1/file/osbeginupload`.
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:48</sub>
    - `docid: String`  <sub>:49</sub>
    - `rev: String`  <sub>:50</sub>
    - `url: Option<String>` — `None` only for 0-byte files when AnyShare returns `authrequest: []`  <sub>:53</sub>
    - `form_fields: Vec<(String, String)>`  <sub>:54</sub>
- `pub fn parse_api_error_code(body: &str) -> Option<i64> {…}` — Extracts AnyShare numeric `code` from an error JSON payload, if present.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:68</sub>
- `pub fn is_auth_expired_response(status: u16, body: &str) -> bool {…}` — Returns true when an AnyShare HTTP response indicates an expired/invalid
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:76</sub>
- `pub fn parse_read_json(status: u16, body: &str) -> Result<Value, AppError> {…}` — Classifies an AnyShare read HTTP response into parsed JSON or a typed `AppError`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:81</sub>
- `pub fn classify_mutation_error(status: u16, body: &str, action_label: &str) -> MutationOutcome {…}` — Classifies a non-2xx write response from an AnyShare API endpoint after
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:120</sub>
- `pub fn parse_quota(value: &Value) -> Result<BhpanQuota, AppError> {…}` — Parses `GET /api/efast/v1/quota/user` or `/api/efast/v1/quota/doc-lib/{id}`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:167</sub>
- `pub fn parse_roots(value: &Value, kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {…}` — Parses `GET /api/efast/v1/entry-doc-lib` or `GET /api/efast/v1/owned-doc-lib`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:177</sub>
- `pub fn parse_sub_objects( value: &Value, scope: BhpanScope, ) -> Result<(Vec<BhpanItem>, Option<String>), AppError> {…}` — Parses one page of `GET /api/efast/v1/folders/{id}/sub_objects`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:209</sub>
- `pub fn parse_dir_list(value: &Value, scope: BhpanScope) -> Result<Vec<BhpanItem>, AppError> {…}` — Parses `POST /api/efast/v1/dir/list`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:243</sub>
- `pub fn parse_dir_size(value: &Value) -> Result<BhpanDirSize, AppError> {…}` — Parses `POST /api/efast/v1/dir/size`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:300</sub>
- `pub fn parse_search_result(value: &Value) -> Result<BhpanSearchResult, AppError> {…}` — Parses `POST /api/ecosearch/v1/file-search`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:312</sub>
- `pub fn parse_suggest_name(value: &Value) -> Result<String, AppError> {…}` — Parses `POST /api/efast/v1/file/getsuggestname`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:420</sub>
- `pub fn parse_share_link_meta(value: &Value) -> Result<ShareLinkMeta, AppError> {…}` — Parses `GET /api/shared-link/v1/links/{id}`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:425</sub>
- `pub fn parse_entry_item(value: &Value) -> Result<BhpanItem, AppError> {…}` — Parses `GET /api/efast/v1/entry-item` (strict single-element array for a share root).
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:457</sub>
- `pub fn parse_perm_check(value: &Value) -> Result<bool, AppError> {…}` — Parses `POST /api/eacp/v1/perm1/check` (`{"result": 0}` means granted).
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:512</sub>
- `pub fn parse_osdownload(value: &Value) -> Result<OsDownloadAuth, AppError> {…}` — Parses `POST /api/efast/v1/file/osdownload`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:521</sub>
- `pub fn parse_predupload(value: &Value) -> Result<bool, AppError> {…}` — Parses `POST /api/efast/v1/file/predupload`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:571</sub>
- `pub fn parse_dupload(value: &Value) -> Result<bool, AppError> {…}` — Parses `POST /api/efast/v1/file/dupload`.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:579</sub>
- `pub fn parse_osbeginupload( value: &Value, allow_empty_auth: bool, ) -> Result<OsBeginUploadAuth, AppError> {…}` — Parses `POST /api/efast/v1/file/osbeginupload` (with `reqmethod: "POST"`).
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:590</sub>
- `pub fn parse_docid_field(value: &Value) -> Result<String, AppError> {…}` — Extracts a required non-empty `docid` from mutation responses (`dir/create`, `move`, `copy`).
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:642</sub>
- `pub fn parse_timestamp_seconds(value: &Value) -> Option<i64> {…}` — Normalizes AnyShare timestamps (RFC 3339 string, microseconds, milliseconds,
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bhpan.rs:650</sub>

## bykc

- `pub fn parse_chosen(data: &serde_json::Value) -> Result<Vec<ChosenCourse>, AppError> {…}` — BykcClient.chosenCourses / EDUCATION-DATA-MAP §2.3. Reject a partial or
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bykc.rs:100</sub>
- `pub fn parse_statistics(data: &serde_json::Value) -> Result<LearningStatistics, AppError> {…}` — BykcClient.statistics / EDUCATION-DATA-MAP §2.3. Counts remain exact,
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bykc.rs:137</sub>
- `pub fn parse_catalog( config: &serde_json::Value, pages: &[serde_json::Value], ) -> Result<Catalog, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bykc.rs:182</sub>
- `pub fn sanitize_course_desc(raw: Option<String>) -> (Option<String>, Vec<String>) {…}` — Extracts whitelisted `<img>` sources from BYKC `courseDesc` HTML and
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/bykc.rs:247</sub>

## campus_card

- `pub fn ensure_success(value: &Value) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/campus_card.rs:4</sub>
- `pub fn campus_card_number(value: &Value) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/campus_card.rs:20</sub>
- `pub fn balance_minor(value: &Value) -> Result<i64, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/campus_card.rs:69</sub>

## cgyy

- `pub fn number(v: &Value) -> Option<i64> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:5</sub>
- `pub fn envelope(value: &Value) -> Result<&Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:14</sub>
- `pub fn sites(value: &Value) -> Result<Vec<Site>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:27</sub>
- `pub fn day(value: &Value, site_id: i64, date: &str) -> Result<Day, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:69</sub>
- `pub fn week_start(value: &Value) -> Option<String> {…}` — Draft `weekStartDate`: the first date the day response advertises
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:147</sub>
- `pub(crate) fn can_cancel(row: &Value) -> bool {…}` — Conservative local cancellation gate; the mutation service rechecks fresh data.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:165</sub>
- `pub fn orders(value: &Value) -> Result<Vec<Order>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:176</sub>
- `pub fn order(value: &Value) -> Result<Order, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:205</sub>
- `pub fn lock_code(value: &Value) -> Result<CgyyLockCode, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:217</sub>
- `pub fn order_page(value: &Value) -> Result<(Vec<Order>, Option<i64>), AppError> {…}` — One official orders page: the `content` rows plus `totalElements` when the
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cgyy.rs:238</sub>

## checkin

- `pub fn parse_app_login(value: &Value) -> Result<IClassSession, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:46</sub>
- `pub fn parse_course_schedule(value: &Value) -> Result<Vec<CheckInCourse>, AppError> {…}` — Parse the day's course list. STATUS == "2" is upstream's documented
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:76</sub>
- `pub fn login_name_from_url(url: &str) -> Option<String> {…}` — The only field borrowed from the SSO landing URL. It is used once for the
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:284</sub>
- `pub fn summary(courses: &[CheckInCourse]) -> Value {…}` — Compact shape shared with the fixture contracts.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:303</sub>
- `pub struct DayInput`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:320</sub>
    - `body: Value`  <sub>:321</sub>
- `pub fn parse_sign_in(value: &Value) -> ginkgo_domain::features::mutation::MutationOutcome {…}` — Match Apple STATUS + result.stuSignStatus confirmation, never assume HTTP 200.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/checkin.rs:449</sub>

## classroom

- `pub fn parse_upstream_response(value: Value) -> Result<BTreeMap<String, Vec<Room>>, AppError> {…}` — Decode the documented `buaafreeclass/search1` envelope without treating a
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/classroom.rs:20</sub>

## cloud_print

- `pub fn parse_envelope(status: u16, body: &str) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:9</sub>
- `pub fn parse_auth_account(envelope: &Value) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:28</sub>
- `pub fn parse_jobs(envelope: &Value) -> Result<Vec<CloudPrintJob>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:39</sub>
- `pub fn parse_preview_png(envelope: &Value) -> Result<Vec<u8>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:91</sub>
- `pub fn parse_stations( groups_envelope: &Value, devices_envelope: &Value, ) -> Result<Vec<CloudPrintStation>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:104</sub>
- `pub fn wrap_jpeg_as_single_page_pdf(jpeg: &[u8], paper: CloudPrintPaper) -> Option<Vec<u8>> {…}` — Wraps a standard 8-bit RGB or grayscale JPEG into a single-page PDF 1.4
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/cloud_print.rs:178</sub>

## evaluation

- `pub struct EvaluationTaskMeta`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/evaluation.rs:8</sub>
    - `task_id: String`  <sub>:9</sub>
    - `task_name: Option<String>`  <sub>:10</sub>
    - `term: Option<String>`  <sub>:11</sub>
- `pub struct EvaluationQuestionnaire`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/evaluation.rs:15</sub>
    - `id: String`  <sub>:16</sub>
    - `name: Option<String>`  <sub>:17</sub>
- `pub fn parse_tasks(value: &Value) -> Result<Option<EvaluationTaskMeta>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/evaluation.rs:66</sub>
- `pub fn parse_questionnaires(value: &Value) -> Result<Vec<EvaluationQuestionnaire>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/evaluation.rs:89</sub>
- `pub fn parse_required_reviews( value: &Value, questionnaire_id: &str, questionnaire_name: Option<&str>, ) -> Result<Vec<EvaluationCourseItem>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/evaluation.rs:113</sub>

## exercise

- `pub(crate) fn result(body: &str) -> Result<Value, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/exercise.rs:6</sub>
- `pub(crate) fn identity(value: &Value) -> Result<(u32, String), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/exercise.rs:38</sub>
- `pub(crate) fn sports_id(value: &Value) -> Result<u32, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/exercise.rs:59</sub>
- `pub(crate) fn counts(value: &Value) -> Result<ExerciseCounts, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/exercise.rs:74</sub>

## finance

- `pub fn parse_login_token(value: &Value) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/finance.rs:7</sub>
- `pub fn parse_page(value: &Value) -> Result<(Vec<FinanceIncomeEntry>, usize), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/finance.rs:15</sub>
- `pub fn optional_minor(value: Option<&Value>) -> Result<Option<i64>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/finance.rs:179</sub>
- `pub fn parse_decimal_minor(raw: &str) -> Result<i64, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/finance.rs:189</sub>

## grades

- `pub fn parse_courses(value: Value) -> Result<Vec<GradeCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/grades.rs:6</sub>

## graduate

- `pub fn parse_execution(envelope: &Value) -> Result<Vec<ReadSection>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/graduate.rs:70</sub>
- `pub fn parse_status(value: &Value) -> Result<ReadSection, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/graduate.rs:185</sub>
- `pub fn parse_plan(header: &Value, pool: &Value) -> Result<Vec<ReadSection>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/graduate.rs:220</sub>

## homework

- `pub fn encrypt_page_param(plain: &str) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/homework.rs:17</sub>
- `pub fn parse_page(value: Value) -> Result<HomeworkPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/homework.rs:37</sub>
- `pub fn apply_course_context(items: &mut [HomeworkItem], courses: &Value) -> Result<(), AppError> {…}` — Course context uses kcid/kcmc/skjs (and optional juese from /jxkj/queryKclb:
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/homework.rs:105</sub>
- `pub fn content(value: &Value) -> Result<&Value, AppError> {…}` — SPOC envelope success is 200 (API.md §7.1), independent of other portals.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/homework.rs:190</sub>
- `pub fn parse_detail(value: &Value) -> Result<HomeworkDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/homework.rs:206</sub>

## html

- `pub(crate) fn decode_entities(raw: &str) -> String {…}` — Single-pass O(N) HTML entity decoder.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:107</sub>
- `pub(crate) fn strip_tags_and_decode(raw: &str, tag_replacement: &str) -> String {…}` — Strip HTML tags, decode entities in a single pass, and trim surrounding whitespace.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:150</sub>
- `pub(crate) fn html_to_readable_text(raw: &str) -> Option<String> {…}` — Converts upstream HTML/plain text into clean, readable multi-paragraph plain text.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:510</sub>
- `pub(crate) fn collapse_whitespace(raw: &str) -> String {…}` — Collapse all ASCII/Unicode whitespace runs into single spaces.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:564</sub>
- `pub(crate) fn strip_ignored_blocks(html: &str) -> String {…}` — Strip HTML comments (`<!-- ... -->`) and raw `<script>` / `<style>` blocks.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:576</sub>
- `pub(crate) struct ParsedCell`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/html.rs:642</sub>
    - `is_th: bool`  <sub>:643</sub>
    - `col_seq: Option<String>`  <sub>:644</sub>
    - `text: String`  <sub>:645</sub>
    - `buttons: Vec<String>`  <sub>:646</sub>
    - `nested_tables: Vec<ParsedTable>`  <sub>:647</sub>
- `pub(crate) struct ParsedRow`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/html.rs:651</sub>
    - `in_thead: bool`  <sub>:652</sub>
    - `cells: Vec<ParsedCell>`  <sub>:653</sub>
- `pub(crate) struct ParsedTable`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/html.rs:657</sub>
    - `rows: Vec<ParsedRow>`  <sub>:658</sub>
- `pub(crate) fn parse_tables(html: &str) -> Vec<ParsedTable> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:728</sub>
- `pub(crate) fn collect_tables<'a>(table: &'a ParsedTable, out: &mut Vec<&'a ParsedTable>) {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:873</sub>
- `pub(crate) fn extract_attr(attrs: &str, target: &str) -> Option<String> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/html.rs:906</sub>

## json

- `pub(crate) fn scalar_string(value: &Value) -> Option<String> {…}` — Extract a JSON string or number as an untrimmed string.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:6</sub>
- `pub(crate) fn trimmed_scalar(value: &Value) -> Option<String> {…}` — Extract a non-blank trimmed string or number as a string.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:15</sub>
- `pub(crate) fn optional_string(row: &Value, key: &str) -> Option<String> {…}` — Extract an optional scalar string field from an object (`row[key]`).
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:27</sub>
- `pub(crate) fn required_string(row: &Value, key: &str) -> Result<String, AppError> {…}` — Extract a required non-blank scalar string field from an object.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:32</sub>
- `pub(crate) fn strict_optional_scalar(row: &Value, key: &str) -> Result<Option<String>, AppError> {…}` — Strictly extract an optional scalar string field (`null`/absent => `None`,
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:40</sub>
- `pub(crate) fn strict_required_scalar(row: &Value, key: &str) -> Result<String, AppError> {…}` — Strictly extract a required non-blank scalar string field.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:50</sub>
- `pub(crate) fn i64_value(value: &Value) -> Option<i64> {…}` — Extract an integer from either a JSON integer or a trimmed decimal string.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:55</sub>
- `pub(crate) fn optional_i64(row: &Value, key: &str) -> Option<i64> {…}` — Extract an optional integer field from an object.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:62</sub>
- `pub(crate) fn required_i64(row: &Value, key: &str) -> Result<i64, AppError> {…}` — Extract a required integer field from an object.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/json.rs:67</sub>

## announcements

- `pub fn list(v: &Value) -> Result<Vec<CourseAnnouncement>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/announcements.rs:3</sub>
- `pub fn detail(v: &Value, id: &str) -> Result<CourseAnnouncementDetail, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/announcements.rs:19</sub>

## assessments

- `pub fn list(v: &Value, course: &str) -> Result<Vec<CourseAssessment>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/assessments.rs:3</sub>

## mod

- `pub fn optional(v: &Value, k: &str) -> Result<Option<String>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:7</sub>
- `pub fn required(v: &Value, k: &str) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:10</sub>
- `pub fn rows(v: &Value) -> Result<&Vec<Value>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:13</sub>
- `pub fn columns(v: &Value) -> Result<Vec<ginkgo_domain::ports::LearningColumn>, AppError> {…}` — Verified student kinds only; titles never determine dispatch.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:21</sub>
- `pub fn column(v: &Value, parent_kind: &str, child_kind: &str) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:78</sub>
- `pub fn course_url(_id: &str) -> String {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:95</sub>
- `pub fn courses(v: &Value) -> Result<Vec<ginkgo_domain::ports::LearningCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/mod.rs:99</sub>

## resources

- `pub fn page(v: &Value, requested: u32) -> Result<CourseResourcePage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/learning/resources.rs:3</sub>

## library

- `pub fn parse_login_user(value: &Value) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:6</sub>
- `pub fn parse_venues(data: &Value) -> Result<Vec<LibraryVenue>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:16</sub>
- `pub fn parse_areas(data: &Value) -> Result<Vec<LibraryArea>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:40</sub>
- `pub fn parse_area_map(data: &Value) -> Result<(Option<String>, Vec<LibrarySlot>), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:64</sub>
- `pub fn parse_slots(data: &Value) -> Result<Vec<LibrarySlot>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:73</sub>
- `pub fn parse_seats(data: &Value) -> Result<Vec<LibrarySeat>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:105</sub>
- `pub fn parse_bookings(data: &Value) -> Result<Vec<LibraryBooking>, AppError> {…}` — The current-booking endpoint answers data as an array; older bodies wrap it
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:138</sub>
- `pub fn parse_history( data: &Value, requested_page: i32, limit: i32, ) -> Result<LibraryHistoryPage, AppError> {…}` — member/seat pagination, matching LibraryClient.swift:392–453.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library.rs:326</sub>

## library_books

- `pub const HOLDINGS_MAX_BYTES: usize = 512 * 1024;` — A holdings document larger than this is treated as a changed response.
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:9</sub>
- `pub const HOLDINGS_MAX_DEPTH: usize = 8;` — Nesting bound for the second decode; the real document is two levels deep.
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:11</sub>
- `pub const HOLDINGS_MAX_ITEMS: usize = 500;` — Copy bound for one book's holdings.
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:13</sub>
- `pub fn envelope(value: &Value) -> Result<&Value, AppError> {…}` — The OPAC envelope uses a numeric `code === 0`; HTTP 200 alone is not success.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:52</sub>
- `pub fn page(value: &Value, page: i64, page_size: i64) -> Result<BookPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:60</sub>
- `pub fn holdings(value: &Value) -> Result<Vec<BookHolding>, AppError> {…}` — `data.holdings` is a JSON string; anything else is a changed response.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_books.rs:124</sub>

## library_loans

- `pub const PAGE_SIZE: u32 = 100;`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/library_loans.rs:5</sub>
- `pub fn page(v: &Value, requested: u32) -> Result<LibraryLoanPage, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_loans.rs:30</sub>

## library_mutation

- `pub fn encrypt(value: &Value, day: &str) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_mutation.rs:11</sub>
- `pub fn parse_result(value: &Value) -> MutationOutcome {…}` — Classify one library write answer.
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_mutation.rs:79</sub>

## library_qr

- `pub enum ParsedQrInput`
  <sub>enum · rust/crates/ginkgo_upstream/src/codecs/library_qr.rs:8</sub>
- `pub fn is_valid_short_code(code: &str) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_qr.rs:15</sub>
- `pub fn parse_qr_input(raw: &str) -> ParsedQrInput {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_qr.rs:69</sub>
- `pub fn parse_short_redirect_location( location: &str, base: &str, ) -> Result<(String, String), AppError> {…}` — Validates and extracts `(area_id, seat_id)` from the `Location` header
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_qr.rs:98</sub>

## library_stats

- `pub fn parse(html_doc: &str) -> Result<Vec<CampusStats>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/library_stats.rs:49</sub>

## portal

- `pub const KEY_NET_FEE: &str = "net.netFee";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:10</sub>
- `pub const KEY_BOOK_NUM: &str = "book.bookNum";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:11</sub>
- `pub const KEY_MAIL_UNREAD: &str = "mail.unread";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:12</sub>
- `pub const KEY_CLOUD_DRIVE: &str = "wangPan.wangPan";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:13</sub>
- `pub const TARGET_PORTAL_KEYS: [&str; 4] =`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:15</sub>
- `pub fn parse_portal_info(value: &Value) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:34</sub>
- `pub fn parse_portal_items( value: &Value, ) -> Result<BTreeMap<String, Result<String, AppError>>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:42</sub>
- `pub fn parse_portal_detail(value: &Value) -> Result<PortalMetricValue, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:89</sub>
- `pub fn parse_net_fee_minor(metric: &PortalMetricValue) -> Result<i64, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:116</sub>
- `pub fn parse_non_negative_count(metric: &PortalMetricValue) -> Result<u64, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/portal.rs:124</sub>

## quantity

- `pub(super) struct TrafficQuantity`
  <sub>struct · rust/crates/ginkgo_upstream/src/codecs/network_account/quantity.rs:5</sub>
- `pub(super) fn parse_traffic_quantity(raw: &str) -> Result<TrafficQuantity, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/quantity.rs:10</sub>
- `pub(super) fn sum_and_format_quantities(items: &[TrafficQuantity]) -> Result<String, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/quantity.rs:71</sub>

## traffic

- `pub fn parse_traffic_html(html: &str) -> Result<Vec<NetworkTrafficProduct>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/network_account/traffic.rs:10</sub>

## notices

- `pub fn parse(html: &str) -> Result<Vec<Notice>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/notices.rs:31</sub>
- `pub fn parse_department( board: ginkgo_domain::ports::Department, html: &str, ) -> Result<Vec<Notice>, AppError> {…}` — The student centre pins older items first. Read the full first page,
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/notices.rs:85</sub>

## graduate

- `pub fn parse_graduate_terms(value: Value) -> Result<Vec<Term>, AppError> {…}` — GSMIS terms (`20261` form). GSMIS does not return a selected flag; the
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule/graduate.rs:17</sub>
- `pub fn parse_graduate_weeks(value: Value, term_id: &str) -> Result<Vec<Week>, AppError> {…}` — GSMIS weeks are not returned directly: the term start is inferred from each
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule/graduate.rs:58</sub>
- `pub fn parse_graduate_weeks_at( value: Value, term_id: &str, today: NaiveDate, ) -> Result<Vec<Week>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule/graduate.rs:64</sub>
- `pub fn parse_graduate_courses( value: Value, term_id: &str, week: i32, ) -> Result<Vec<CourseMeeting>, AppError> {…}` — Parse one week from the all-term GSMIS response. Courses are filtered by the
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule/graduate.rs:165</sub>

## schedule

- `pub fn parse_terms(value: Value) -> Result<Vec<Term>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule.rs:7</sub>
- `pub fn parse_weeks(value: Value) -> Result<Vec<Week>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule.rs:36</sub>
- `pub fn parse_undergraduate_courses(value: Value) -> Result<Vec<CourseMeeting>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule.rs:77</sub>
- `pub fn parse_exams(value: Value) -> Result<Vec<Exam>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/schedule.rs:116</sub>

## shuttle

- `pub const SOURCE_URL: &str = "https://www.buaa.edu.cn/info/1065/1762.htm";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/shuttle.rs:12</sub>
- `pub fn parse(html: &str) -> Result<ShuttleTimetable, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/shuttle.rs:66</sub>

## today

- `pub fn parse_courses(value: Value) -> Result<Vec<TodayCourse>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/today.rs:6</sub>

## updates

- `pub const REPOSITORY: &str = "https://github.com/JUANWANG-BUAA/ginkgo";`
  <sub>const · rust/crates/ginkgo_upstream/src/codecs/updates.rs:7</sub>
- `pub fn parse(body: &str, current: &str) -> Result<UpdateSummary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/updates.rs:25</sub>
- `pub fn parse_for( body: &str, current: &str, target: UpdateTarget, ) -> Result<UpdateSummary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/updates.rs:29</sub>
- `pub fn verify_update_signature(digest: &[u8], signature: &str) -> bool {…}` — The host streams SHA-256. Only the pinned release key may authorize the
  <sub>fn · rust/crates/ginkgo_upstream/src/codecs/updates.rs:135</sub>
