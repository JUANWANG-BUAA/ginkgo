# 领域值类型与纯规则（ginkgo_domain::features）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
业务数据结构与不依赖网络的规则；此处禁止出现学校 URL 与 HTTP。

## 目录

- [bhpan](#bhpan) (29)
- [bykc](#bykc) (16)
- [campus_activities](#campusactivities) (2)
- [campus_card](#campuscard) (1)
- [career](#career) (2)
- [cgyy](#cgyy) (8)
- [cgyy_booking](#cgyybooking) (9)
- [checkin](#checkin) (4)
- [checkin_qr](#checkinqr) (1)
- [classroom](#classroom) (11)
- [cloud_print](#cloudprint) (19)
- [evaluation](#evaluation) (3)
- [exercise](#exercise) (3)
- [finance](#finance) (2)
- [grades](#grades) (4)
- [graduate](#graduate) (4)
- [homework](#homework) (18)
- [learning](#learning) (12)
- [library](#library) (16)
- [library_books](#librarybooks) (3)
- [library_loans](#libraryloans) (2)
- [library_stats](#librarystats) (3)
- [mutation](#mutation) (5)
- [network_account](#networkaccount) (3)
- [notices](#notices) (1)
- [reminders](#reminders) (8)
- [schedule](#schedule) (9)
- [shuttle](#shuttle) (4)
- [tasks](#tasks) (9)
- [today](#today) (1)
- [updates](#updates) (6)

## bhpan

- `pub const BHPAN_SINGLE_UPLOAD_MAX_BYTES: u64 = 100 * 1024 * 1024;` — Single-request upload ceiling before switching to 20 MiB multipart parts.
  <sub>const · rust/crates/ginkgo_domain/src/features/bhpan.rs:11</sub>
- `pub const BHPAN_MULTIPART_CHUNK_BYTES: u64 = 20 * 1024 * 1024;` — Fixed multipart chunk size (20 MiB).
  <sub>const · rust/crates/ginkgo_domain/src/features/bhpan.rs:13</sub>
- `pub const BHPAN_FAST_SLICE_BYTES: u64 = 200 * 1024;` — Leading byte prefix hashed for `predupload` fast-upload probe (200 KiB).
  <sub>const · rust/crates/ginkgo_domain/src/features/bhpan.rs:15</sub>
- `pub const BHPAN_MAX_NAME_CHARS: usize = 255;` — Maximum file/folder display name length (255 Unicode scalar values).
  <sub>const · rust/crates/ginkgo_domain/src/features/bhpan.rs:17</sub>
- `pub const BHPAN_MAX_SEARCH_QUERY_CHARS: usize = 128;` — Maximum search query length in characters.
  <sub>const · rust/crates/ginkgo_domain/src/features/bhpan.rs:19</sub>
- `pub enum BhpanRootKind`
  <sub>enum · rust/crates/ginkgo_domain/src/features/bhpan.rs:22</sub>
- `pub enum BhpanItemKind`
  <sub>enum · rust/crates/ginkgo_domain/src/features/bhpan.rs:31</sub>
- `pub enum BhpanScope`
  <sub>enum · rust/crates/ginkgo_domain/src/features/bhpan.rs:37</sub>
- `pub struct BhpanQuota`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:47</sub>
    - `allocated_bytes: u64`  <sub>:48</sub>
    - `used_bytes: u64`  <sub>:49</sub>
- `pub fn remaining_bytes(self) -> u64 {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:54</sub>
- `pub fn usage_ratio(self) -> f64 {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:59</sub>
- `pub struct BhpanItem`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:69</sub>
    - `id: String`  <sub>:70</sub>
    - `name: String`  <sub>:71</sub>
    - `kind: BhpanItemKind`  <sub>:72</sub>
    - `size_bytes: Option<u64>`  <sub>:73</sub>
    - `created_at: Option<i64>`  <sub>:74</sub>
    - `modified_at: Option<i64>`  <sub>:75</sub>
    - `scope: BhpanScope`  <sub>:76</sub>
    - `parent_path: Option<String>`  <sub>:77</sub>
    - `rev: Option<String>`  <sub>:78</sub>
- `pub fn is_cloud_print_compatible(&self) -> bool {…}` — True only when this item is a non-empty file compatible with library
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:85</sub>
- `pub struct BhpanDirListing`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:100</sub>
    - `items: Vec<BhpanItem>`  <sub>:101</sub>
    - `complete: bool`  <sub>:102</sub>
    - `total_hint: Option<u64>`  <sub>:103</sub>
- `pub struct BhpanDirSize`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:107</sub>
    - `folders: u64`  <sub>:108</sub>
    - `files: u64`  <sub>:109</sub>
    - `total_bytes: u64`  <sub>:110</sub>
- `pub struct BhpanSearchHit`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:114</sub>
    - `item: BhpanItem`  <sub>:115</sub>
    - `parent_path: String`  <sub>:116</sub>
    - `highlight_name: Option<String>`  <sub>:117</sub>
- `pub struct BhpanSearchResult`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:121</sub>
    - `hits: Vec<BhpanSearchHit>`  <sub>:122</sub>
    - `total: u64`  <sub>:123</sub>
    - `has_more: bool`  <sub>:124</sub>
- `pub struct BhpanReceivedShare`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:128</sub>
    - `share_id: String`  <sub>:129</sub>
    - `title: String`  <sub>:130</sub>
    - `root: BhpanItem`  <sub>:131</sub>
    - `password_required: bool`  <sub>:132</sub>
    - `can_download: bool`  <sub>:133</sub>
    - `can_save: bool`  <sub>:134</sub>
    - `can_upload: bool`  <sub>:135</sub>
    - `expires_at: Option<String>`  <sub>:136</sub>
- `pub struct BhpanParsedShareInput`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:140</sub>
    - `share_id: String`  <sub>:141</sub>
    - `extracted_password: Option<String>`  <sub>:142</sub>
- `pub enum BhpanUploadChannel`
  <sub>enum · rust/crates/ginkgo_domain/src/features/bhpan.rs:146</sub>
- `pub struct BhpanDownloadBytes`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bhpan.rs:153</sub>
    - `name: String`  <sub>:154</sub>
    - `bytes: Vec<u8>`  <sub>:155</sub>
- `pub fn validate_bhpan_name(name: &str) -> Result<(), AppError> {…}` — Validates a file or folder name for AnyShare / cross-platform safety.
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:159</sub>
- `pub fn validate_bhpan_doc_id(id: &str) -> Result<(), AppError> {…}` — Validates an opaque AnyShare document/folder identifier (`gns://...` or synthetic handle).
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:179</sub>
- `pub fn validate_bhpan_search_query(query: &str) -> Result<&str, AppError> {…}` — Validates and trims a full-disk search keyword.
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:191</sub>
- `pub fn validate_bhpan_share_id(id: &str) -> Result<&str, AppError> {…}` — Validates a bare AnyShare anonymous share link identifier.
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:203</sub>
- `pub fn parse_bhpan_share_input( raw: &str, allowed_host: &str, ) -> Result<BhpanParsedShareInput, AppError> {…}` — Parses a bare share ID, an `https://<allowed_host>/link/<id>` URL, or a
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:218</sub>
- `pub fn select_bhpan_upload_channel( scope: BhpanScope, bytes: u64, fast_match: bool, ) -> Result<BhpanUploadChannel, AppError> {…}` — Chooses the AnyShare upload channel for a destination scope and file length.
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:301</sub>
- `pub fn crc32_ieee(bytes: &[u8]) -> u32 {…}` — Pure-Rust IEEE 802.3 CRC32 (no extra crate dependency, lockfile-neutral).
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:321</sub>
- `pub fn crc32_hex(bytes: &[u8]) -> String {…}` — Lowercase 8-character hex IEEE CRC32 required by AnyShare `file/dupload`.
  <sub>fn · rust/crates/ginkgo_domain/src/features/bhpan.rs:335</sub>

## bykc

- `pub struct Course`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:6</sub>
    - `id: i64`  <sub>:7</sub>
    - `name: String`  <sub>:8</sub>
    - `teacher: Option<String>`  <sub>:9</sub>
    - `position: Option<String>`  <sub>:10</sub>
    - `category: Option<String>`  <sub>:11</sub>
    - `subcategory: Option<String>`  <sub>:12</sub>
    - `details: Option<CourseDetails>`  <sub>:14</sub>
- `pub struct CourseDetails`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:18</sub>
    - `start: Option<String>`  <sub>:19</sub>
    - `end: Option<String>`  <sub>:20</sub>
    - `select_start: Option<String>`  <sub>:21</sub>
    - `select_end: Option<String>`  <sub>:22</sub>
    - `cancel_end: Option<String>`  <sub>:23</sub>
    - `capacity: Option<i64>`  <sub>:24</sub>
    - `enrolled: Option<i64>`  <sub>:25</sub>
    - `campuses: Vec<String>`  <sub>:26</sub>
    - `summary: Option<String>`  <sub>:27</sub>
    - `summary_images: Vec<String>`  <sub>:29</sub>
    - `selected: Option<bool>`  <sub>:30</sub>
    - `has_sign_config: Option<bool>`  <sub>:31</sub>
- `pub enum Category`
  <sub>enum · rust/crates/ginkgo_domain/src/features/bykc.rs:36</sub>
- `pub struct Filter`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:43</sub>
    - `search_text: String`  <sub>:44</sub>
    - `category: Category`  <sub>:45</sub>
- `pub struct Request`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:48</sub>
    - `courses: Vec<Course>`  <sub>:49</sub>
    - `filter: Filter`  <sub>:50</sub>
- `pub struct Count`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:53</sub>
    - `category: Category`  <sub>:54</sub>
    - `count: usize`  <sub>:55</sub>
- `pub struct ResultSet`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:59</sub>
    - `matching_course_ids: Vec<i64>`  <sub>:61</sub>
    - `category_counts: Vec<Count>`  <sub>:62</sub>
- `pub fn filter(request: Request) -> Result<ResultSet, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/bykc.rs:74</sub>
- `pub struct Catalog`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:117</sub>
    - `terms: Vec<Semester>`  <sub>:118</sub>
    - `courses: Vec<Course>`  <sub>:119</sub>
- `pub struct Semester`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:122</sub>
    - `id: String`  <sub>:123</sub>
    - `name: String`  <sub>:124</sub>
    - `start: Option<String>`  <sub>:125</sub>
    - `end: Option<String>`  <sub>:126</sub>
- `pub struct ChosenCourse` — A chosen-record ID is distinct from its nested course ID. Only fields shown
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:134</sub>
    - `id: i64`  <sub>:135</sub>
    - `course: Course`  <sub>:136</sub>
    - `selected_at: Option<String>`  <sub>:137</sub>
    - `checkin: Option<i64>`  <sub>:138</sub>
    - `passed: Option<i64>`  <sub>:139</sub>
    - `score: Option<i64>`  <sub>:140</sub>
- `pub struct ChosenCourses`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:144</sub>
    - `term: Option<Semester>`  <sub>:145</sub>
    - `courses: Option<Vec<ChosenCourse>>` — None means no valid semester range was available, not zero selections.  <sub>:147</sub>
- `pub struct StatisticsEntry`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:151</sub>
    - `category: String`  <sub>:152</sub>
    - `subcategory: String`  <sub>:153</sub>
    - `required: i64`  <sub>:154</sub>
    - `completed: i64`  <sub>:155</sub>
- `pub struct LearningStatistics`
  <sub>struct · rust/crates/ginkgo_domain/src/features/bykc.rs:160</sub>
    - `valid_course_count: Option<i64>`  <sub>:161</sub>
    - `entries: Vec<StatisticsEntry>`  <sub>:162</sub>
- `pub fn current_semester(terms: &[Semester], instant: &str) -> Result<Option<Semester>, AppError> {…}` — Same active-first, latest-end fallback as BykcSemesterPolicy.swift. Naive
  <sub>fn · rust/crates/ginkgo_domain/src/features/bykc.rs:196</sub>
- `pub fn semester_range(term: &Semester) -> Option<(String, String)> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/bykc.rs:219</sub>

## campus_activities

- `pub struct CampusActivity`
  <sub>struct · rust/crates/ginkgo_domain/src/features/campus_activities.rs:7</sub>
    - `id: String`  <sub>:8</sub>
    - `title: String`  <sub>:9</sub>
    - `category: String`  <sub>:10</sub>
    - `published_at: String`  <sub>:11</sub>
    - `activity_time: String`  <sub>:12</sub>
    - `place: String`  <sub>:13</sub>
    - `url: String`  <sub>:14</sub>
- `pub struct CampusActivities`
  <sub>struct · rust/crates/ginkgo_domain/src/features/campus_activities.rs:19</sub>
    - `page: i32`  <sub>:20</sub>
    - `activities: Vec<CampusActivity>`  <sub>:21</sub>
    - `fetched_at: String`  <sub>:22</sub>

## campus_card

- `pub struct CampusCardBalance`
  <sub>struct · rust/crates/ginkgo_domain/src/features/campus_card.rs:2</sub>
    - `balance_minor: i64`  <sub>:3</sub>
    - `fetched_at: String`  <sub>:4</sub>

## career

- `pub struct CareerEvent`
  <sub>struct · rust/crates/ginkgo_domain/src/features/career.rs:7</sub>
    - `id: String`  <sub>:8</sub>
    - `title: String`  <sub>:9</sub>
    - `campus: String`  <sub>:10</sub>
    - `place: String`  <sub>:11</sub>
    - `begins_at: String`  <sub>:12</sub>
    - `ends_at: String`  <sub>:13</sub>
    - `fair_type: String`  <sub>:14</sub>
    - `status: String`  <sub>:15</sub>
    - `url: String`  <sub>:16</sub>
- `pub struct CareerEvents`
  <sub>struct · rust/crates/ginkgo_domain/src/features/career.rs:21</sub>
    - `month: String`  <sub>:22</sub>
    - `events: Vec<CareerEvent>`  <sub>:23</sub>
    - `fetched_at: String`  <sub>:24</sub>

## cgyy

- `pub struct Site`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:4</sub>
    - `id: i64`  <sub>:5</sub>
    - `name: String`  <sub>:6</sub>
    - `venue: String`  <sub>:7</sub>
    - `campus: String`  <sub>:8</sub>
    - `seats: Option<i64>`  <sub>:9</sub>
    - `open_start: String`  <sub>:10</sub>
    - `open_end: String`  <sub>:11</sub>
- `pub struct Slot`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:14</sub>
    - `time: String`  <sub>:15</sub>
    - `status: String`  <sub>:16</sub>
- `pub struct Space`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:19</sub>
    - `name: String`  <sub>:20</sub>
    - `slots: Vec<Slot>`  <sub>:21</sub>
- `pub struct Day`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:24</sub>
    - `site_id: i64`  <sub>:25</sub>
    - `date: String`  <sub>:26</sub>
    - `dates: Vec<String>`  <sub>:27</sub>
    - `spaces: Vec<Space>`  <sub>:28</sub>
- `pub struct Order`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:31</sub>
    - `order_status: Option<i64>`  <sub>:33</sub>
    - `check_status: Option<i64>`  <sub>:35</sub>
    - `can_cancel: bool`  <sub>:36</sub>
    - `id: i64`  <sub>:37</sub>
    - `place: String`  <sub>:38</sub>
    - `date: String`  <sub>:39</sub>
    - `time: String`  <sub>:40</sub>
    - `status: String`  <sub>:41</sub>
- `pub struct CgyyLockCode`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy.rs:46</sub>
    - `qr_code: Option<String>`  <sub>:48</sub>
    - `due_date: Option<String>`  <sub>:50</sub>
    - `trade_no: Option<String>`  <sub>:52</sub>
    - `venue_name: Option<String>`  <sub>:54</sub>
    - `site_name: Option<String>`  <sub>:56</sub>
    - `space_name: Option<String>`  <sub>:58</sub>
    - `order_name: Option<String>`  <sub>:60</sub>
    - `reservation_date: Option<String>`  <sub>:62</sub>
    - `reservation_date_detail: Option<String>`  <sub>:64</sub>
    - `reservation_start_date: Option<String>`  <sub>:66</sub>
    - `reservation_end_date: Option<String>`  <sub>:68</sub>
- `pub const CANCEL_CUTOFF_HOURS: i64 = 4;` — Hours before `reservationStartDate` when local cancellation closes.
  <sub>const · rust/crates/ginkgo_domain/src/features/cgyy.rs:72</sub>
- `pub fn can_cancel_order( order_status: Option<i64>, check_status: Option<i64>, reservation_start: Option<&str>, now_beijing: chrono::NaiveDateTime, ) -> bool {…}` — Conservative local cancellation gate: only orders with `orderStatus` in {1, 3},
  <sub>fn · rust/crates/ginkgo_domain/src/features/cgyy.rs:77</sub>

## cgyy_booking

- `pub struct BookingRequest`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:5</sub>
    - `site_id: i64`  <sub>:6</sub>
    - `date: String`  <sub>:7</sub>
    - `space_id: i64`  <sub>:8</sub>
    - `time_ids: Vec<i64>`  <sub>:9</sub>
    - `phone: String`  <sub>:10</sub>
    - `theme: String`  <sub>:11</sub>
    - `purpose_type: i64`  <sub>:12</sub>
    - `joiner_num: i64`  <sub>:13</sub>
    - `activity_content: String`  <sub>:14</sub>
    - `joiners: String`  <sub>:15</sub>
    - `philosophy: bool`  <sub>:16</sub>
    - `off_school: bool`  <sub>:17</sub>
- `pub enum CgyyCommand`
  <sub>enum · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:21</sub>
- `pub struct BookingChoice`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:49</sub>
    - `space_id: i64`  <sub>:50</sub>
    - `space_name: String`  <sub>:51</sub>
    - `time_id: i64`  <sub>:52</sub>
    - `time: String`  <sub>:53</sub>
- `pub struct Purpose`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:56</sub>
    - `id: i64`  <sub>:57</sub>
    - `name: String`  <sub>:58</sub>
- `pub struct BookingOptions`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:61</sub>
    - `choices: Vec<BookingChoice>`  <sub>:62</sub>
    - `purposes: Vec<Purpose>`  <sub>:63</sub>
    - `uses_fallback_purposes: bool`  <sub>:64</sub>
- `pub struct BookingChallenge`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:67</sub>
    - `id: String`  <sub>:68</sub>
    - `background: String`  <sub>:69</sub>
    - `jigsaw: String`  <sub>:70</sub>
- `pub struct BookingReview`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:73</sub>
    - `id: String`  <sub>:74</sub>
    - `orders: Vec<super::cgyy::Order>`  <sub>:75</sub>
- `pub struct CgyyActionResult`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:78</sub>
    - `state: String`  <sub>:79</sub>
    - `message: String`  <sub>:80</sub>
    - `options: Option<BookingOptions>`  <sub>:82</sub>
    - `challenge: Option<BookingChallenge>`  <sub>:84</sub>
    - `review: Option<BookingReview>`  <sub>:86</sub>
- `pub fn message(state: &str, message: &str) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/cgyy_booking.rs:89</sub>

## checkin

- `pub enum CheckInStatus`
  <sub>enum · rust/crates/ginkgo_domain/src/features/checkin.rs:4</sub>
- `pub fn name(self) -> &'static str {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/checkin.rs:12</sub>
- `pub struct CheckInCourse`
  <sub>struct · rust/crates/ginkgo_domain/src/features/checkin.rs:22</sub>
    - `id: String`  <sub>:23</sub>
    - `course_id: Option<String>`  <sub>:24</sub>
    - `course_num: Option<String>`  <sub>:25</sub>
    - `course_name: String`  <sub>:26</sub>
    - `begins_at: String`  <sub>:27</sub>
    - `ends_at: String`  <sub>:28</sub>
    - `status: CheckInStatus`  <sub>:29</sub>
    - `teacher_name: Option<String>`  <sub>:30</sub>
    - `classroom_name: Option<String>`  <sub>:31</sub>
    - `merged_record_count: usize`  <sub>:32</sub>
    - `conflicting: bool`  <sub>:33</sub>
    - `sign_in_allowed: bool`  <sub>:34</sub>
- `pub fn sign_in_window(date: &str, begin: &str, end: &str, now: &str) -> bool {…}` — Product rule: opens ten minutes before class, closes at its end. Parse
  <sub>fn · rust/crates/ginkgo_domain/src/features/checkin.rs:39</sub>

## checkin_qr

- `pub struct CheckInQrTicket`
  <sub>struct · rust/crates/ginkgo_domain/src/features/checkin_qr.rs:6</sub>
    - `course_id: String`  <sub>:7</sub>
    - `fetched_at: String`  <sub>:8</sub>
    - `refresh_seconds: u16`  <sub>:9</sub>
    - `matrix_size: u16`  <sub>:10</sub>
    - `modules: Vec<bool>` — Row-major dark/light modules of length `matrix_size * matrix_size` (excluding quiet zone).  <sub>:12</sub>

## classroom

- `pub struct Room`
  <sub>struct · rust/crates/ginkgo_domain/src/features/classroom.rs:7</sub>
    - `id: String`  <sub>:8</sub>
    - `floorid: String`  <sub>:9</sub>
    - `name: String`  <sub>:10</sub>
    - `kxsds: String`  <sub>:11</sub>
- `pub fn sections(&self) -> Result<Vec<i32>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/classroom.rs:15</sub>
- `pub enum Sort`
  <sub>enum · rust/crates/ginkgo_domain/src/features/classroom.rs:42</sub>
- `pub struct FilterRequest`
  <sub>struct · rust/crates/ginkgo_domain/src/features/classroom.rs:50</sub>
    - `source_rooms: BTreeMap<String, Vec<Room>>`  <sub>:51</sub>
    - `search: String`  <sub>:52</sub>
    - `section: i32`  <sub>:53</sub>
    - `minimum_free_sections: i32`  <sub>:54</sub>
    - `minimum_consecutive_sections: i32`  <sub>:55</sub>
    - `building: Option<String>`  <sub>:56</sub>
    - `sort: Sort`  <sub>:57</sub>
- `pub struct Summary`
  <sub>struct · rust/crates/ginkgo_domain/src/features/classroom.rs:62</sub>
    - `room_count: usize`  <sub>:63</sub>
    - `building_count: usize`  <sub>:64</sub>
    - `free_slot_count: usize`  <sub>:65</sub>
- `pub struct RoomResult`
  <sub>struct · rust/crates/ginkgo_domain/src/features/classroom.rs:69</sub>
    - `room: Room`  <sub>:70</sub>
    - `sections: Vec<i32>`  <sub>:71</sub>
    - `longest_run: usize`  <sub>:72</sub>
- `pub fn section_states(&self) -> Vec<(i32, bool)> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/classroom.rs:76</sub>
- `pub struct FilterResult`
  <sub>struct · rust/crates/ginkgo_domain/src/features/classroom.rs:84</sub>
    - `buildings: BTreeMap<String, Vec<RoomResult>>`  <sub>:85</sub>
    - `summary: Summary`  <sub>:86</sub>
- `pub fn room_ids_by_building(rooms: &BTreeMap<String, Vec<Room>>) -> BTreeMap<String, Vec<String>> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/classroom.rs:89</sub>
- `pub fn normalize(value: &str) -> String {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/classroom.rs:101</sub>
- `pub fn filter(request: FilterRequest) -> Result<FilterResult, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/classroom.rs:140</sub>

## cloud_print

- `pub const CLOUD_PRINT_FILE_LIMIT: usize = 32 * 1024 * 1024;` — Bounded per-file upload cap enforced before building multipart payloads.
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:7</sub>
- `pub enum CloudPrintColor`
  <sub>enum · rust/crates/ginkgo_domain/src/features/cloud_print.rs:11</sub>
- `pub const fn wire_code(self) -> &'static str { match self { Self::BlackWhite => "1", Self::Color => "2", } }`
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:17</sub>
- `pub enum CloudPrintPaper`
  <sub>enum · rust/crates/ginkgo_domain/src/features/cloud_print.rs:27</sub>
- `pub const fn wire_code(self) -> i32 { match self { Self::Auto => -1, Self::A4 => 9, Self::A3 => 8, } }`
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:34</sub>
- `pub enum CloudPrintDuplex`
  <sub>enum · rust/crates/ginkgo_domain/src/features/cloud_print.rs:45</sub>
- `pub const fn wire_code(self) -> &'static str { match self { Self::Simplex => "1", Self::ShortEdge => "2", Self::LongEdge => "3", } }`
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:52</sub>
- `pub struct CloudPrintOptions`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cloud_print.rs:63</sub>
    - `color: CloudPrintColor`  <sub>:64</sub>
    - `paper: CloudPrintPaper`  <sub>:65</sub>
    - `duplex: CloudPrintDuplex`  <sub>:66</sub>
    - `copies: u32`  <sub>:67</sub>
    - `page_from: Option<u32>`  <sub>:68</sub>
    - `page_to: Option<u32>`  <sub>:69</sub>
    - `convert_jpeg_to_pdf: bool`  <sub>:70</sub>
- `pub fn validate(&self) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/cloud_print.rs:88</sub>
- `pub fn validate_for_file(&self, is_image: bool) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/cloud_print.rs:92</sub>
- `pub const fn effective_paper(self, disables_auto_paper: bool) -> CloudPrintPaper { match (self.paper, disables_auto_paper) { (CloudPrintPaper::Auto, true) => CloudPrintPaper::A4, (paper, _) => paper, } }` — Official page script forces A4 when `Auto` (`-1`) is chosen for images or plain text.
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:107</sub>
- `pub const fn effective_page_range(self, is_image: bool) -> (u32, u32) { if is_image { return (0, 0); } match (self.page_from, self.page_to) { (Some(from), Some(to)) => (from, to), _ => (0, 0), } }` — Images ignore custom page range and always send `(0, 0)`.
  <sub>const · rust/crates/ginkgo_domain/src/features/cloud_print.rs:115</sub>
- `pub struct CloudPrintFileKind`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cloud_print.rs:127</sub>
    - `mime: &'static str`  <sub>:128</sub>
    - `is_image: bool`  <sub>:129</sub>
    - `is_jpeg: bool`  <sub>:130</sub>
    - `disables_auto_paper: bool`  <sub>:131</sub>
- `pub fn validate_cloud_print_file(name: &str, size: usize) -> Result<CloudPrintFileKind, AppError> {…}` — Validates a candidate print file name and byte length against the documented
  <sub>fn · rust/crates/ginkgo_domain/src/features/cloud_print.rs:136</sub>
- `pub fn validate_job_id(id: &str) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/cloud_print.rs:216</sub>
- `pub struct CloudPrintJob`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cloud_print.rs:225</sub>
    - `id: String`  <sub>:226</sub>
    - `name: String`  <sub>:227</sub>
    - `date: String`  <sub>:228</sub>
    - `time: String`  <sub>:229</sub>
    - `raw_create_time: String`  <sub>:230</sub>
    - `pages: Option<u32>`  <sub>:231</sub>
    - `copies: u32`  <sub>:232</sub>
- `pub enum CloudPrintStationState`
  <sub>enum · rust/crates/ginkgo_domain/src/features/cloud_print.rs:237</sub>
- `pub struct CloudPrintStation`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cloud_print.rs:246</sub>
    - `name: String`  <sub>:247</sub>
    - `group: Option<String>`  <sub>:248</sub>
    - `state: CloudPrintStationState`  <sub>:249</sub>
    - `papers: Vec<String>`  <sub>:250</sub>
    - `capabilities: Vec<String>`  <sub>:251</sub>
- `pub struct CloudPrintPreview`
  <sub>struct · rust/crates/ginkgo_domain/src/features/cloud_print.rs:255</sub>
    - `png_bytes: Vec<u8>`  <sub>:256</sub>

## evaluation

- `pub enum EvaluationCourseStatus`
  <sub>enum · rust/crates/ginkgo_domain/src/features/evaluation.rs:2</sub>
- `pub struct EvaluationCourseItem`
  <sub>struct · rust/crates/ginkgo_domain/src/features/evaluation.rs:9</sub>
    - `id: String`  <sub>:10</sub>
    - `course_name: String`  <sub>:11</sub>
    - `teacher_name: Option<String>`  <sub>:12</sub>
    - `questionnaire_name: Option<String>`  <sub>:13</sub>
    - `category: Option<String>`  <sub>:14</sub>
    - `status: EvaluationCourseStatus`  <sub>:15</sub>
- `pub struct TeachingEvaluationReport`
  <sub>struct · rust/crates/ginkgo_domain/src/features/evaluation.rs:19</sub>
    - `task_id: Option<String>`  <sub>:20</sub>
    - `task_name: Option<String>`  <sub>:21</sub>
    - `term: Option<String>`  <sub>:22</sub>
    - `courses: Vec<EvaluationCourseItem>`  <sub>:23</sub>

## exercise

- `pub struct ExerciseCounts` — Counts from the selected sports category only. Missing is never zero.
  <sub>struct · rust/crates/ginkgo_domain/src/features/exercise.rs:3</sub>
    - `credited: Option<u32>`  <sub>:4</sub>
    - `submitted: Option<u32>`  <sub>:5</sub>
    - `td: Option<u32>`  <sub>:6</sub>
    - `rewards: Option<u32>`  <sub>:7</sub>
    - `week: Option<u32>`  <sub>:8</sub>
    - `week_limit: Option<u32>`  <sub>:9</sub>
    - `term_target: Option<u32>`  <sub>:10</sub>
- `pub fn total(&self) -> Option<u32> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/exercise.rs:13</sub>
- `pub fn capped_week(&self) -> Option<u32> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/exercise.rs:18</sub>

## finance

- `pub struct FinanceIncomeEntry`
  <sub>struct · rust/crates/ginkgo_domain/src/features/finance.rs:2</sub>
    - `id: String`  <sub>:3</sub>
    - `project: Option<String>`  <sub>:4</sub>
    - `description: Option<String>`  <sub>:5</sub>
    - `gross_minor: Option<i64>`  <sub>:6</sub>
    - `tax_minor: Option<i64>`  <sub>:7</sub>
    - `net_minor: Option<i64>`  <sub>:8</sub>
    - `tax_rate: Option<String>`  <sub>:9</sub>
    - `recorded_date: Option<String>`  <sub>:10</sub>
    - `year: Option<String>`  <sub>:11</sub>
    - `month: Option<String>`  <sub>:12</sub>
- `pub struct FinanceIncomeReport`
  <sub>struct · rust/crates/ginkgo_domain/src/features/finance.rs:16</sub>
    - `entries: Vec<FinanceIncomeEntry>`  <sub>:17</sub>
    - `total: u32`  <sub>:18</sub>
    - `fetched_at: String`  <sub>:19</sub>

## grades

- `pub struct GradeCourse`
  <sub>struct · rust/crates/ginkgo_domain/src/features/grades.rs:6</sub>
    - `id: String`  <sub>:7</sub>
    - `name: String`  <sub>:8</sub>
    - `code: Option<String>`  <sub>:9</sub>
    - `credit: Option<f64>`  <sub>:10</sub>
    - `score: String`  <sub>:11</sub>
    - `score_value: Option<f64>`  <sub>:12</sub>
    - `score_type: Option<String>`  <sub>:13</sub>
    - `course_type: Option<String>`  <sub>:14</sub>
- `pub struct GradeSummary`
  <sub>struct · rust/crates/ginkgo_domain/src/features/grades.rs:19</sub>
    - `course_count: i32`  <sub>:20</sub>
    - `credit_total: f64`  <sub>:21</sub>
    - `weighted_average: Option<f64>`  <sub>:22</sub>
    - `grade_point_average: Option<f64>`  <sub>:23</sub>
- `pub fn term_parts(code: &str) -> Result<(String, String), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/grades.rs:26</sub>
- `pub fn summarize(courses: &[GradeCourse]) -> GradeSummary {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/grades.rs:44</sub>

## graduate

- `pub struct ReadRow`
  <sub>struct · rust/crates/ginkgo_domain/src/features/graduate.rs:4</sub>
    - `title: String`  <sub>:5</sub>
    - `detail: String`  <sub>:6</sub>
    - `is_course: bool` — Explicitly distinguishes a course with an unknown result from report metadata.  <sub>:9</sub>
    - `completed: Option<bool>`  <sub>:11</sub>
    - `credit: Option<f64>`  <sub>:13</sub>
    - `semester: Option<String>`  <sub>:15</sub>
- `pub struct ReadSection`
  <sub>struct · rust/crates/ginkgo_domain/src/features/graduate.rs:21</sub>
    - `title: String`  <sub>:22</sub>
    - `rows: Vec<ReadRow>`  <sub>:23</sub>
    - `progress: Option<CreditProgress>`  <sub>:25</sub>
- `pub struct CreditProgress` — Requirement and officially recognized credits; pending never reduces the gap.
  <sub>struct · rust/crates/ginkgo_domain/src/features/graduate.rs:30</sub>
    - `required: Option<f64>`  <sub>:31</sub>
    - `earned: Option<f64>`  <sub>:32</sub>
    - `pending: Option<f64>`  <sub>:33</sub>
- `pub struct AcademicData`
  <sub>struct · rust/crates/ginkgo_domain/src/features/graduate.rs:37</sub>
    - `sections: Vec<ReadSection>`  <sub>:38</sub>
    - `notice: Option<String>`  <sub>:39</sub>

## homework

- `pub enum HomeworkStatus`
  <sub>enum · rust/crates/ginkgo_domain/src/features/homework.rs:7</sub>
- `pub enum HomeworkDeadlineStatus`
  <sub>enum · rust/crates/ginkgo_domain/src/features/homework.rs:15</sub>
- `pub fn parse_school_deadline(text: &str) -> Option<DateTime<chrono_tz::Tz>> {…}` — Parse a school deadline string into Asia/Shanghai wall instant.
  <sub>fn · rust/crates/ginkgo_domain/src/features/homework.rs:25</sub>
- `pub fn classify_deadline( due_at: Option<&str>, beijing_now: DateTime<chrono_tz::Tz>, ) -> HomeworkDeadlineStatus {…}` — Classify a homework deadline against Beijing wall clock time.
  <sub>fn · rust/crates/ginkgo_domain/src/features/homework.rs:73</sub>
- `pub fn is_homework_overdue(due_at: Option<&str>, beijing_now: DateTime<chrono_tz::Tz>) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/homework.rs:121</sub>
- `pub struct HomeworkItem`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:127</sub>
    - `course_role: Option<String>`  <sub>:129</sub>
    - `id: String`  <sub>:130</sub>
    - `course_id: Option<String>`  <sub>:131</sub>
    - `course_name: String`  <sub>:132</sub>
    - `teacher_name: Option<String>`  <sub>:134</sub>
    - `title: String`  <sub>:135</sub>
    - `published_at: Option<String>`  <sub>:136</sub>
    - `due_at: Option<String>`  <sub>:137</sub>
    - `status: HomeworkStatus`  <sub>:138</sub>
    - `status_detail: Option<String>`  <sub>:139</sub>
    - `score: Option<String>`  <sub>:140</sub>
- `pub struct HomeworkPage`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:145</sub>
    - `page_num: i32`  <sub>:146</sub>
    - `pages: Option<i32>`  <sub>:147</sub>
    - `has_next: Option<bool>`  <sub>:148</sub>
    - `items: Vec<HomeworkItem>`  <sub>:149</sub>
- `pub struct HomeworkData`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:153</sub>
    - `term_code: String`  <sub>:154</sub>
    - `term_name: String`  <sub>:155</sub>
    - `items: Vec<HomeworkItem>`  <sub>:156</sub>
    - `roles_complete: bool`  <sub>:157</sub>
- `pub struct HomeworkDetail`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:162</sub>
    - `source_url: Option<String>` — Validated browser destination supplied by the provider, independent of the UI.  <sub>:165</sub>
    - `content: Option<String>`  <sub>:166</sub>
    - `published_at: Option<String>`  <sub>:167</sub>
    - `due_at: Option<String>`  <sub>:168</sub>
    - `score: Option<String>`  <sub>:169</sub>
    - `status: HomeworkStatus`  <sub>:170</sub>
    - `status_detail: Option<String>`  <sub>:171</sub>
    - `submitted_at: Option<String>`  <sub>:172</sub>
- `pub const HOMEWORK_FILE_LIMIT: usize = 20 * 1024 * 1024;`
  <sub>const · rust/crates/ginkgo_domain/src/features/homework.rs:175</sub>
- `pub struct HomeworkAttachment`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:179</sub>
    - `id: String`  <sub>:180</sub>
    - `name: String`  <sub>:181</sub>
    - `kind: String`  <sub>:182</sub>
- `pub struct HomeworkWorkspace`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:187</sub>
    - `assignment_id: String`  <sub>:188</sub>
    - `allowed_methods: Vec<String>`  <sub>:189</sub>
    - `allowed_extensions: Vec<String>`  <sub>:190</sub>
    - `submission_limit: Option<u32>`  <sub>:191</sub>
    - `submitted_count: Option<u32>`  <sub>:192</sub>
    - `returned: bool`  <sub>:193</sub>
    - `submitted_text: Option<String>`  <sub>:194</sub>
    - `feedback: Option<String>`  <sub>:195</sub>
    - `attachments: Vec<HomeworkAttachment>`  <sub>:196</sub>
    - `can_submit_file: bool`  <sub>:197</sub>
    - `blocked_reason: Option<String>`  <sub>:198</sub>
    - `file_limit_bytes: u64`  <sub>:199</sub>
- `pub struct HomeworkUploadReceipt`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:204</sub>
    - `handle: String`  <sub>:205</sub>
    - `file_name: String`  <sub>:206</sub>
    - `size: u64`  <sub>:207</sub>
- `pub struct HomeworkDownload`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:210</sub>
    - `name: String`  <sub>:211</sub>
    - `bytes: Vec<u8>`  <sub>:212</sub>
- `pub fn validate_homework_file(name: &str, size: usize) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/homework.rs:215</sub>
- `pub enum HomeworkCapabilityState` — Evidence about one homework capability, not a claim of a real submitted write.
  <sub>enum · rust/crates/ginkgo_domain/src/features/homework.rs:232</sub>
- `pub struct HomeworkCapabilityEvidence`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:243</sub>
    - `capability: String`  <sub>:244</sub>
    - `state: HomeworkCapabilityState`  <sub>:245</sub>
    - `reason: String`  <sub>:246</sub>
    - `evidence: String`  <sub>:247</sub>
- `pub struct HomeworkPendingSubmission`
  <sub>struct · rust/crates/ginkgo_domain/src/features/homework.rs:252</sub>
    - `handle: String`  <sub>:253</sub>
    - `assignment_id: String`  <sub>:254</sub>
    - `file_name: String`  <sub>:255</sub>
    - `size: u64`  <sub>:256</sub>

## learning

- `pub struct LearningCourse`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:7</sub>
    - `id: String`  <sub>:8</sub>
    - `name: String`  <sub>:9</sub>
    - `teacher: Option<String>`  <sub>:10</sub>
    - `term: Option<String>`  <sub>:11</sub>
    - `source_url: String`  <sub>:12</sub>
- `pub struct CourseAnnouncement`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:17</sub>
    - `id: String`  <sub>:18</sub>
    - `title: String`  <sub>:19</sub>
    - `published_at: Option<String>`  <sub>:20</sub>
- `pub struct LearningAttachment`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:25</sub>
    - `id: String`  <sub>:26</sub>
    - `name: String`  <sub>:27</sub>
- `pub struct CourseAnnouncementDetail`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:32</sub>
    - `id: String`  <sub>:33</sub>
    - `title: String`  <sub>:34</sub>
    - `content: Option<String>`  <sub>:35</sub>
    - `attachments: Vec<LearningAttachment>`  <sub>:36</sub>
- `pub struct CourseResource`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:41</sub>
    - `id: String`  <sub>:42</sub>
    - `name: String`  <sub>:43</sub>
    - `folder: bool`  <sub>:44</sub>
    - `downloadable: bool`  <sub>:45</sub>
    - `updated_at: Option<String>`  <sub>:46</sub>
    - `extension: Option<String>`  <sub>:47</sub>
- `pub struct CourseResourcePage`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:52</sub>
    - `items: Vec<CourseResource>`  <sub>:53</sub>
    - `page: u32`  <sub>:54</sub>
    - `has_next: bool`  <sub>:55</sub>
- `pub struct CourseAssessment`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:60</sub>
    - `id: String`  <sub>:61</sub>
    - `title: String`  <sub>:62</sub>
    - `starts_at: Option<String>`  <sub>:63</sub>
    - `due_at: Option<String>`  <sub>:64</sub>
    - `score: Option<String>`  <sub>:65</sub>
    - `source_url: String`  <sub>:66</sub>
- `pub struct LearningDownload`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:69</sub>
    - `name: String`  <sub>:70</sub>
    - `bytes: Vec<u8>`  <sub>:71</sub>
- `pub enum LearningColumnKind` — Opaque course-owned context, never a school endpoint or editable type code.
  <sub>enum · rust/crates/ginkgo_domain/src/features/learning.rs:77</sub>
- `pub struct LearningColumn`
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:84</sub>
    - `id: String`  <sub>:85</sub>
    - `name: String`  <sub>:86</sub>
    - `kind: LearningColumnKind`  <sub>:87</sub>
- `pub enum LearningCapabilityState`
  <sub>enum · rust/crates/ginkgo_domain/src/features/learning.rs:92</sub>
- `pub struct LearningCapabilities` — Last actual authorized read result in the current identity/cache epoch.
  <sub>struct · rust/crates/ginkgo_domain/src/features/learning.rs:106</sub>
    - `columns: LearningCapabilityState`  <sub>:107</sub>
    - `announcements: LearningCapabilityState`  <sub>:108</sub>
    - `resources: LearningCapabilityState`  <sub>:109</sub>
    - `assessments: LearningCapabilityState`  <sub>:110</sub>
    - `resource_download: LearningCapabilityState`  <sub>:111</sub>
    - `announcement_download: LearningCapabilityState`  <sub>:112</sub>

## library

- `pub struct LibraryVenue`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:5</sub>
    - `id: String`  <sub>:6</sub>
    - `name: String`  <sub>:7</sub>
    - `free: i32`  <sub>:8</sub>
    - `total: i32`  <sub>:9</sub>
- `pub struct LibraryArea`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:14</sub>
    - `id: String`  <sub>:15</sub>
    - `name: String`  <sub>:16</sub>
    - `free: i32`  <sub>:17</sub>
    - `total: i32`  <sub>:18</sub>
- `pub struct LibrarySlot`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:23</sub>
    - `id: String` — Composite key: day + "/" + upstream segment id.  <sub>:25</sub>
    - `day: String`  <sub>:26</sub>
    - `start: String`  <sub>:27</sub>
    - `end: String`  <sub>:28</sub>
- `pub struct LibrarySeat`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:33</sub>
    - `id: String`  <sub>:34</sub>
    - `name: String`  <sub>:35</sub>
    - `status_name: String`  <sub>:36</sub>
    - `available: bool`  <sub>:37</sub>
- `pub struct LibraryBooking`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:42</sub>
    - `id: String`  <sub>:43</sub>
    - `title: String` — Pre-composed display title (space/area/seat), never a member identity.  <sub>:45</sub>
    - `area_name: String`  <sub>:46</sub>
    - `seat_number: String`  <sub>:47</sub>
    - `seat_id: Option<String>`  <sub>:49</sub>
    - `area_id: Option<String>`  <sub>:51</sub>
    - `day: String`  <sub>:52</sub>
    - `start_time: String`  <sub>:53</sub>
    - `end_time: String`  <sub>:54</sub>
    - `status: String`  <sub>:55</sub>
    - `status_name: String`  <sub>:56</sub>
    - `booking_type: Option<i32>`  <sub>:58</sub>
    - `can_cancel: Option<bool>`  <sub>:60</sub>
    - `flag_in: Option<bool>`  <sub>:62</sub>
    - `flag_out: Option<bool>`  <sub>:64</sub>
    - `flag_leave: Option<bool>`  <sub>:66</sub>
- `pub enum LibraryQrKind`
  <sub>enum · rust/crates/ginkgo_domain/src/features/library.rs:71</sub>
- `pub struct LibraryQrResolution`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:79</sub>
    - `kind: LibraryQrKind`  <sub>:80</sub>
    - `isbn: Option<String>`  <sub>:82</sub>
    - `area_id: Option<String>`  <sub>:84</sub>
    - `area_name: Option<String>`  <sub>:86</sub>
    - `seat_id: Option<String>`  <sub>:88</sub>
    - `seat: Option<LibrarySeat>`  <sub>:90</sub>
    - `slots: Vec<LibrarySlot>`  <sub>:91</sub>
    - `default_slot_id: Option<String>`  <sub>:93</sub>
    - `matched_booking: Option<LibraryBooking>`  <sub>:95</sub>
    - `active_bookings: Vec<LibraryBooking>`  <sub>:96</sub>
    - `message: String`  <sub>:97</sub>
- `pub fn isbn(isbn: String) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:101</sub>
- `pub fn unsupported() -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:117</sub>
- `pub fn parse_isbn13(raw: &str) -> Option<String> {…}` — Validates and normalizes an ISBN-13 string (`978`/`979` + valid EAN-13 check digit).
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:135</sub>
- `pub fn pick_default_slot( slots: &[LibrarySlot], now: chrono::NaiveDateTime, ) -> Option<&LibrarySlot> {…}` — Selects the most relevant default booking slot in Beijing time.
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:170</sub>
- `pub fn match_booking_for_seat( bookings: &[LibraryBooking], area_id: &str, area_name: Option<&str>, seat_id: &str, seat: Option<&LibrarySeat>, now: chrono::NaiveDateTime, ) -> Option<LibraryBooking> {…}` — Matches the user's active booking for a scanned seat strictly by seat ID,
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:217</sub>
- `pub struct LibraryHistoryPage`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library.rs:354</sub>
    - `bookings: Vec<LibraryBooking>`  <sub>:355</sub>
    - `page: i32`  <sub>:356</sub>
    - `page_size: i32`  <sub>:357</sub>
    - `total: Option<i64>`  <sub>:358</sub>
    - `has_next: bool`  <sub>:359</sub>
- `pub fn current_actions(booking: &LibraryBooking) -> Vec<String> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:362</sub>
- `pub fn active_at(&self, now: chrono::NaiveDateTime) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:373</sub>
- `pub fn allows(&self, action: &str, now: chrono::NaiveDateTime) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/library.rs:387</sub>

## library_books

- `pub struct BookHit` — One catalogue search hit. Fields the school reports as strings, arrays or
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_books.rs:9</sub>
    - `bib_id: String`  <sub>:10</sub>
    - `title: String`  <sub>:11</sub>
    - `author: String`  <sub>:12</sub>
    - `publisher: String`  <sub>:13</sub>
    - `year: String`  <sub>:14</sub>
    - `callno: String` — Search returns an array, other sources a string; both join with " · ".  <sub>:16</sub>
    - `isbn: String`  <sub>:17</sub>
    - `items_available: Option<i64>` — Reported copy availability, or `None` when the source stays silent.  <sub>:20</sub>
    - `item_count: Option<i64>` — Reported total copy count, or `None`.  <sub>:23</sub>
- `pub struct BookPage` — One bounded page of hits. `total` keeps the school's own value while
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_books.rs:30</sub>
    - `page: i64`  <sub>:31</sub>
    - `page_size: i64`  <sub>:32</sub>
    - `total: i64`  <sub>:33</sub>
    - `actual_total: i64`  <sub>:34</sub>
    - `items: Vec<BookHit>`  <sub>:35</sub>
    - `has_more: bool` — True when the school reported more matches than this page returned.  <sub>:37</sub>
- `pub struct BookHolding` — One physical copy. Status stays the school's own text; it is never turned
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_books.rs:44</sub>
    - `call_no: String`  <sub>:45</sub>
    - `bar_code: String`  <sub>:46</sub>
    - `library: String`  <sub>:47</sub>
    - `location: String`  <sub>:48</sub>
    - `status: String`  <sub>:49</sub>

## library_loans

- `pub struct LibraryLoan`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_loans.rs:5</sub>
    - `id: String`  <sub>:6</sub>
    - `title: Option<String>`  <sub>:7</sub>
    - `author: Option<String>`  <sub>:8</sub>
    - `call_number: Option<String>`  <sub>:9</sub>
    - `borrowed_at: Option<String>`  <sub>:10</sub>
    - `due_at: Option<String>`  <sub>:11</sub>
- `pub struct LibraryLoanPage`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_loans.rs:15</sub>
    - `items: Vec<LibraryLoan>`  <sub>:16</sub>
    - `page: u32`  <sub>:17</sub>
    - `total: u32`  <sub>:18</sub>
    - `has_more: bool`  <sub>:19</sub>

## library_stats

- `pub struct CountPair`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_stats.rs:4</sub>
    - `available: i32`  <sub>:5</sub>
    - `total: i32`  <sub>:6</sub>
- `pub struct ReadingRoom`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_stats.rs:10</sub>
    - `name: String`  <sub>:11</sub>
    - `people: i32`  <sub>:12</sub>
- `pub struct CampusStats`
  <sub>struct · rust/crates/ginkgo_domain/src/features/library_stats.rs:16</sub>
    - `id: String`  <sub>:17</sub>
    - `name: String`  <sub>:18</sub>
    - `people: i32`  <sub>:19</sub>
    - `reading_rooms: Vec<ReadingRoom>`  <sub>:20</sub>
    - `seats: Option<CountPair>`  <sub>:21</sub>
    - `study_rooms: Option<CountPair>`  <sub>:22</sub>
    - `lockers: Option<CountPair>`  <sub>:23</sub>

## mutation

- `pub enum MutationState`
  <sub>enum · rust/crates/ginkgo_domain/src/features/mutation.rs:6</sub>
- `pub struct MutationOutcome`
  <sub>struct · rust/crates/ginkgo_domain/src/features/mutation.rs:14</sub>
    - `state: MutationState`  <sub>:15</sub>
    - `message: String`  <sub>:16</sub>
- `pub fn new(state: MutationState, message: &str) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/mutation.rs:19</sub>
- `pub fn uncertain() -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/mutation.rs:25</sub>
- `pub fn not_submitted(message: &str) -> Self {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/mutation.rs:31</sub>

## network_account

- `pub struct PortalMetricValue`
  <sub>struct · rust/crates/ginkgo_domain/src/features/network_account.rs:4</sub>
    - `value: String`  <sub>:5</sub>
    - `unit: Option<String>`  <sub>:6</sub>
- `pub struct NetworkTrafficProduct`
  <sub>struct · rust/crates/ginkgo_domain/src/features/network_account.rs:10</sub>
    - `product_name: Option<String>`  <sub>:11</sub>
    - `used_text: String`  <sub>:12</sub>
    - `free_remaining_text: String`  <sub>:13</sub>
    - `paid_remaining_text: String`  <sub>:14</sub>
    - `package_count: u32`  <sub>:15</sub>
- `pub struct NetworkAccountReport`
  <sub>struct · rust/crates/ginkgo_domain/src/features/network_account.rs:19</sub>
    - `net_fee_minor: Option<i64>`  <sub>:20</sub>
    - `net_fee_failure: Option<ErrorCode>`  <sub>:21</sub>
    - `unreturned_books: Option<PortalMetricValue>`  <sub>:22</sub>
    - `unread_mail: Option<PortalMetricValue>`  <sub>:23</sub>
    - `cloud_drive_free: Option<PortalMetricValue>`  <sub>:24</sub>
    - `portal_failure: Option<ErrorCode>`  <sub>:25</sub>
    - `traffic_products: Vec<NetworkTrafficProduct>`  <sub>:26</sub>
    - `traffic_failure: Option<ErrorCode>`  <sub>:27</sub>
    - `fetched_at: String`  <sub>:28</sub>

## notices

- `pub struct Notice`
  <sub>struct · rust/crates/ginkgo_domain/src/features/notices.rs:4</sub>
    - `title: String`  <sub>:5</sub>
    - `summary: String`  <sub>:6</sub>
    - `published_at: String`  <sub>:7</sub>
    - `url: String`  <sub>:8</sub>

## reminders

- `pub struct CourseReminderInput`
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:7</sub>
    - `id: String`  <sub>:8</sub>
    - `week_start: String` — First day of the queried week, not the phone's current week.  <sub>:10</sub>
    - `day: i32`  <sub>:11</sub>
    - `starts_at: String`  <sub>:12</sub>
    - `ends_at: String`  <sub>:13</sub>
- `pub struct TaskReminderInput`
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:17</sub>
    - `id: String`  <sub>:18</sub>
    - `due: String` — Only a validated precise RFC3339 instant is eligible; date-only is not an alarm.  <sub>:20</sub>
    - `completed: bool`  <sub>:21</sub>
- `pub struct LocalReminderPlan`
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:25</sub>
    - `key: String`  <sub>:26</sub>
    - `group: String`  <sub>:27</sub>
    - `at_millis: i64`  <sub>:28</sub>
    - `expires_millis: i64`  <sub>:29</sub>
- `pub struct ReminderPlanningResult`
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:33</sub>
    - `plans: Vec<LocalReminderPlan>`  <sub>:34</sub>
    - `skipped: u32`  <sub>:35</sub>
- `pub fn plan_local_reminders( courses: &[CourseReminderInput], tasks: &[TaskReminderInput], now_millis: i64, ) -> ReminderPlanningResult {…}` — Course: ten minutes before an explicitly timed lesson, expires at lesson start.
  <sub>fn · rust/crates/ginkgo_domain/src/features/reminders.rs:43</sub>
- `pub struct CheckInReminderInput` — A check-in session that may still need a reminder.
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:180</sub>
    - `id: String`  <sub>:181</sub>
    - `date: String` — The queried school day, not the phone's current day.  <sub>:183</sub>
    - `begins_at: String`  <sub>:184</sub>
    - `ends_at: String`  <sub>:185</sub>
    - `not_signed: bool` — True only when the session is exactly "not signed". An unknown status  <sub>:188</sub>
    - `conflicting: bool`  <sub>:189</sub>
    - `sign_in_allowed: Option<bool>` — Explicit false covers merged sessions with conflicting records.  <sub>:191</sub>
    - `merged_record_count: usize`  <sub>:192</sub>
- `pub struct HomeworkReminderInput` — A school assignment that may still need a deadline reminder.
  <sub>struct · rust/crates/ginkgo_domain/src/features/reminders.rs:197</sub>
    - `id: String`  <sub>:198</sub>
    - `due_at: String` — The school deadline string. An unparsable deadline plans nothing.  <sub>:200</sub>
    - `pending: bool`  <sub>:201</sub>
- `pub fn plan_checkin_homework_reminders( checkin: &[CheckInReminderInput], homework: &[HomeworkReminderInput], now_millis: i64, ) -> ReminderPlanningResult {…}` — Plan the check-in and assignment reminders.
  <sub>fn · rust/crates/ginkgo_domain/src/features/reminders.rs:215</sub>

## schedule

- `pub struct Term`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:8</sub>
    - `id: String`  <sub>:9</sub>
    - `name: String`  <sub>:10</sub>
    - `selected: bool`  <sub>:11</sub>
- `pub struct Week`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:16</sub>
    - `number: i32`  <sub>:17</sub>
    - `start_date: NaiveDate`  <sub>:18</sub>
    - `end_date: NaiveDate`  <sub>:19</sub>
    - `current: bool`  <sub>:20</sub>
- `pub struct CourseMeeting`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:25</sub>
    - `id: String`  <sub>:26</sub>
    - `name: String`  <sub>:27</sub>
    - `day: i32`  <sub>:28</sub>
    - `start_section: i32`  <sub>:29</sub>
    - `end_section: i32`  <sub>:30</sub>
    - `start_time: Option<String>`  <sub>:31</sub>
    - `end_time: Option<String>`  <sub>:32</sub>
    - `place: Option<String>`  <sub>:33</sub>
    - `teacher: Option<String>`  <sub>:34</sub>
    - `color: Option<String>`  <sub>:35</sub>
- `pub struct Exam`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:40</sub>
    - `id: String`  <sub>:41</sub>
    - `course_name: String`  <sub>:42</sub>
    - `course_no: Option<String>`  <sub>:43</sub>
    - `exam_time_description: Option<String>`  <sub>:44</sub>
    - `exam_date: Option<String>`  <sub>:45</sub>
    - `start_time: Option<String>`  <sub>:46</sub>
    - `end_time: Option<String>`  <sub>:47</sub>
    - `exam_place: Option<String>`  <sub>:48</sub>
    - `exam_seat_no: Option<String>`  <sub>:49</sub>
    - `week: Option<i32>`  <sub>:50</sub>
    - `exam_status: Option<String>`  <sub>:51</sub>
    - `exam_type: Option<String>`  <sub>:52</sub>
    - `task_id: Option<String>`  <sub>:53</sub>
- `pub struct Course`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:58</sub>
    - `id: String`  <sub>:59</sub>
    - `name: String`  <sub>:60</sub>
    - `day: i32`  <sub>:61</sub>
    - `start_section: i32`  <sub>:62</sub>
    - `end_section: i32`  <sub>:63</sub>
- `pub struct Snapshot`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:67</sub>
    - `term_id: String`  <sub>:69</sub>
    - `week_number: i32`  <sub>:70</sub>
    - `courses: Vec<Course>`  <sub>:71</sub>
    - `term_courses: Option<BTreeMap<String, Vec<Course>>>`  <sub>:72</sub>
- `pub struct MergeRequest`
  <sub>struct · rust/crates/ginkgo_domain/src/features/schedule.rs:75</sub>
    - `previous: Option<Snapshot>`  <sub>:76</sub>
    - `fetched: Snapshot`  <sub>:77</sub>
- `pub fn select_week(&self, week: i32) -> Option<Self> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/schedule.rs:107</sub>
- `pub fn retain_weeks(request: MergeRequest) -> Result<Snapshot, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/schedule.rs:117</sub>

## shuttle

- `pub struct ShuttleRun` — One scheduled departure.
  <sub>struct · rust/crates/ginkgo_domain/src/features/shuttle.rs:8</sub>
    - `index: String` — Published sequence number ("班次").  <sub>:10</sub>
    - `time: String` — Published departure time exactly as printed.  <sub>:12</sub>
    - `capacity: String` — Published seat count ("可乘人数"); empty when the table has none.  <sub>:14</sub>
- `pub struct ShuttleSection` — One direction pair under a validity label such as "星期一至星期五".
  <sub>struct · rust/crates/ginkgo_domain/src/features/shuttle.rs:20</sub>
    - `label: String`  <sub>:21</sub>
    - `left: Vec<ShuttleRun>`  <sub>:22</sub>
    - `right: Vec<ShuttleRun>`  <sub>:23</sub>
- `pub struct ShuttleTable` — One published table: two directions plus their dated sections.
  <sub>struct · rust/crates/ginkgo_domain/src/features/shuttle.rs:29</sub>
    - `left: String`  <sub>:30</sub>
    - `right: String`  <sub>:31</sub>
    - `sections: Vec<ShuttleSection>`  <sub>:32</sub>
- `pub struct ShuttleTimetable`
  <sub>struct · rust/crates/ginkgo_domain/src/features/shuttle.rs:37</sub>
    - `tables: Vec<ShuttleTable>`  <sub>:38</sub>
    - `source: String` — Official page the data was read from, for traceability.  <sub>:40</sub>
    - `live_source: String` — Official dynamic system entrance, separate from the published timetable.  <sub>:42</sub>

## tasks

- `pub enum TaskSource` — Opaque, provider-qualified identity, scoped by the task document's account.
  <sub>enum · rust/crates/ginkgo_domain/src/features/tasks.rs:10</sub>
- `pub fn homework(assignment_id: &str) -> Result<Self, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:15</sub>
- `pub struct Task`
  <sub>struct · rust/crates/ginkgo_domain/src/features/tasks.rs:37</sub>
    - `id: String`  <sub>:38</sub>
    - `title: String`  <sub>:39</sub>
    - `due: String` — Empty means no deadline; a calendar date remains a date, not a precise deadline.  <sub>:42</sub>
    - `completed: bool`  <sub>:43</sub>
    - `source: Option<TaskSource>`  <sub>:45</sub>
- `pub struct Document`
  <sub>struct · rust/crates/ginkgo_domain/src/features/tasks.rs:49</sub>
    - `version: u32`  <sub>:50</sub>
    - `tasks: Vec<Task>`  <sub>:51</sub>
- `pub fn validate(title: &str, due: &str) -> Result<(), AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:53</sub>
- `pub fn compare_due(left: &str, right: &str) -> Ordering {…}` — Compare validated deadlines chronologically, with missing deadlines last.
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:141</sub>
- `pub fn sort_for_display(tasks: &mut [Task]) {…}` — Only sort the returned snapshot. Parse each sort key at most once.
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:146</sub>
- `pub fn parse(value: serde_json::Value) -> Result<Vec<Task>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:150</sub>
- `pub fn parse_bytes(bytes: &[u8]) -> Result<Vec<Task>, AppError> {…}` — Decode persisted bytes directly so duplicate object fields are rejected,
  <sub>fn · rust/crates/ginkgo_domain/src/features/tasks.rs:157</sub>

## today

- `pub struct TodayCourse`
  <sub>struct · rust/crates/ginkgo_domain/src/features/today.rs:5</sub>
    - `name: String`  <sub>:6</sub>
    - `place: Option<String>`  <sub>:7</sub>
    - `time: Option<String>`  <sub>:8</sub>
    - `short_name: Option<String>`  <sub>:9</sub>

## updates

- `pub struct UpdateSummary`
  <sub>struct · rust/crates/ginkgo_domain/src/features/updates.rs:5</sub>
    - `current: String`  <sub>:6</sub>
    - `latest: Option<String>`  <sub>:7</sub>
    - `available: bool`  <sub>:8</sub>
    - `page_url: Option<String>`  <sub>:9</sub>
    - `notes: Option<String>`  <sub>:10</sub>
    - `apk_available: bool`  <sub>:11</sub>
    - `download: Option<UpdateDownload>` — Present only when GitHub supplies a complete asset descriptor.  <sub>:13</sub>
- `pub struct UpdateDownload`
  <sub>struct · rust/crates/ginkgo_domain/src/features/updates.rs:17</sub>
    - `version: String`  <sub>:18</sub>
    - `name: String`  <sub>:19</sub>
    - `url: String`  <sub>:20</sub>
    - `api_url: String`  <sub>:21</sub>
    - `size: u64`  <sub>:22</sub>
    - `sha256: String`  <sub>:23</sub>
    - `signature: Option<String>`  <sub>:25</sub>
- `pub enum UpdateTarget` — Select the artifact for the installed distribution, never from a URL supplied by a feed.
  <sub>enum · rust/crates/ginkgo_domain/src/features/updates.rs:30</sub>
- `pub fn tag_prefix(self) -> &'static str {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/updates.rs:38</sub>
- `pub fn suffix(self) -> &'static str {…}`
  <sub>fn · rust/crates/ginkgo_domain/src/features/updates.rs:45</sub>
- `pub fn resume_offset( size: i64, offset: i64, status: i32, length: i64, range: Option<&str>, ) -> Option<i64> {…}` — Decide where to write a response. A full 200 replaces any partial file.
  <sub>fn · rust/crates/ginkgo_domain/src/features/updates.rs:56</sub>
