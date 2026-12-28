# Dart 应用接口（flutter/lib/application）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
页面依赖的 gateway、契约与局部应用状态。

## 目录

- [application/auth_challenge.dart](#applicationauthchallengedart) (3)
- [application/background_reminders.dart](#applicationbackgroundremindersdart) (2)
- [application/bhpan.dart](#applicationbhpandart) (36)
- [application/busy_gate.dart](#applicationbusygatedart) (1)
- [application/bykc.dart](#applicationbykcdart) (12)
- [application/bykc_rules.dart](#applicationbykcrulesdart) (14)
- [application/campus_activities.dart](#applicationcampusactivitiesdart) (4)
- [application/campus_card.dart](#applicationcampuscarddart) (1)
- [application/career.dart](#applicationcareerdart) (3)
- [application/cgyy_commands.dart](#applicationcgyycommandsdart) (9)
- [application/cgyy_models.dart](#applicationcgyymodelsdart) (14)
- [application/checkin_progress.dart](#applicationcheckinprogressdart) (2)
- [application/checkin_qr.dart](#applicationcheckinqrdart) (6)
- [application/cloud_print.dart](#applicationcloudprintdart) (17)
- [application/collection_window.dart](#applicationcollectionwindowdart) (1)
- [application/custom_schedule.dart](#applicationcustomscheduledart) (3)
- [application/delete_journal.dart](#applicationdeletejournaldart) (3)
- [application/diagnostic_log.dart](#applicationdiagnosticlogdart) (2)
- [application/environment.dart](#applicationenvironmentdart) (1)
- [application/evaluation.dart](#applicationevaluationdart) (5)
- [application/exercise.dart](#applicationexercisedart) (3)
- [application/external_links.dart](#applicationexternallinksdart) (1)
- [application/failure_message.dart](#applicationfailuremessagedart) (2)
- [application/file_actions.dart](#applicationfileactionsdart) (8)
- [application/finance.dart](#applicationfinancedart) (4)
- [application/gateway_verification_failure.dart](#applicationgatewayverificationfailuredart) (1)
- [application/grade_baseline.dart](#applicationgradebaselinedart) (4)
- [application/grade_simulator.dart](#applicationgradesimulatordart) (6)
- [application/graduate.dart](#applicationgraduatedart) (8)
- [application/graduate_credit_map.dart](#applicationgraduatecreditmapdart) (9)
- [application/homework_files.dart](#applicationhomeworkfilesdart) (8)
- [application/learning.dart](#applicationlearningdart) (5)
- [application/learning_context.dart](#applicationlearningcontextdart) (3)
- [application/learning_file_actions.dart](#applicationlearningfileactionsdart) (2)
- [application/learning_models.dart](#applicationlearningmodelsdart) (8)
- [application/learning_ports.dart](#applicationlearningportsdart) (1)
- [application/library_books.dart](#applicationlibrarybooksdart) (3)
- [application/library_holdings.dart](#applicationlibraryholdingsdart) (2)
- [application/library_loans.dart](#applicationlibraryloansdart) (5)
- [application/library_stats.dart](#applicationlibrarystatsdart) (6)
- [application/local_feature_store.dart](#applicationlocalfeaturestoredart) (2)
- [application/local_tasks.dart](#applicationlocaltasksdart) (8)
- [application/maintenance.dart](#applicationmaintenancedart) (7)
- [application/mirror_service.dart](#applicationmirrorservicedart) (17)
- [application/network_account.dart](#applicationnetworkaccountdart) (5)
- [application/notice_feed.dart](#applicationnoticefeeddart) (2)
- [application/notices.dart](#applicationnoticesdart) (4)
- [application/pending_deletes.dart](#applicationpendingdeletesdart) (1)
- [application/platform_actions.dart](#applicationplatformactionsdart) (1)
- [application/qr_scanner.dart](#applicationqrscannerdart) (2)
- [application/query_snapshots.dart](#applicationquerysnapshotsdart) (2)
- [application/read_deadline.dart](#applicationreaddeadlinedart) (1)
- [application/refresh_section.dart](#applicationrefreshsectiondart) (2)
- [application/reminder_planning.dart](#applicationreminderplanningdart) (11)
- [application/reminder_platform.dart](#applicationreminderplatformdart) (2)
- [application/reminder_store.dart](#applicationreminderstoredart) (1)
- [application/safe_change_notifier.dart](#applicationsafechangenotifierdart) (1)
- [application/saved_credential.dart](#applicationsavedcredentialdart) (2)
- [application/schedule_ics.dart](#applicationscheduleicsdart) (6)
- [application/school_rules.dart](#applicationschoolrulesdart) (1)
- [application/school_schedule_clock.dart](#applicationschoolscheduleclockdart) (4)
- [application/school_timestamp.dart](#applicationschooltimestampdart) (1)
- [application/serial_queue.dart](#applicationserialqueuedart) (2)
- [application/service_capabilities.dart](#applicationservicecapabilitiesdart) (1)
- [application/service_health.dart](#applicationservicehealthdart) (4)
- [application/session_memory_cache.dart](#applicationsessionmemorycachedart) (3)
- [application/session_reauth.dart](#applicationsessionreauthdart) (3)
- [application/shuttle.dart](#applicationshuttledart) (7)
- [application/startup_update_controller.dart](#applicationstartupupdatecontrollerdart) (1)
- [application/student_service_links.dart](#applicationstudentservicelinksdart) (1)
- [application/task_storage_scope.dart](#applicationtaskstoragescopedart) (2)
- [application/upload_file.dart](#applicationuploadfiledart) (10)
- [application/widget_payload.dart](#applicationwidgetpayloaddart) (3)

## application/auth_challenge.dart

- `class LoginChallenge` — In-memory authentication UI values; never a URL or a persistence payload.
  <sub>class · application/auth_challenge.dart:4</sub>
- `abstract interface class AuthChallengeGateway`
  <sub>class · application/auth_challenge.dart:17</sub>
    - `Future<LoginChallenge> loginChallenge({ String? expectedId, bool refresh = false, });` — Read the current pending challenge, or explicitly replace its login page.  <sub>:20</sub>
- `abstract interface class GatewayVerificationGateway` — Gateway verification is independent of the main school login form.
  <sub>class · application/auth_challenge.dart:27</sub>
    - `Future<LoginChallenge?> gatewayChallenge({ String? expectedId, bool refresh = false, });`  <sub>:28</sub>
    - `Future<void> answerGatewayChallenge({ required String expectedId, required String answer, });`  <sub>:32</sub>

## application/background_reminders.dart

- `class BackgroundReminderBatch` — A failed group is absent, while a successful empty group removes old plans.
  <sub>class · application/background_reminders.dart:8</sub>
    - `const BackgroundReminderBatch(this.groups, this.plans);`  <sub>:9</sub>
- `BackgroundReminderBatch backgroundReminderBatch({ required String account, required String expectedOwner, required CheckInResponse? checkin, required HomeworkResponse? homework, required ReminderPlanningGateway planner, required int nowMillis, required bool Function(HomeworkItem) personalHomework, }) {…}`
  <sub>function · application/background_reminders.dart:14</sub>

## application/bhpan.dart

- `int bhpanMaxDownloadBytesForPlatform(TargetPlatform platform) => …` — Returns the Phase 1 maximum local download/save size for [platform].
  <sub>function · application/bhpan.dart:20</sub>
- `enum BhpanRootKind`
  <sub>enum · application/bhpan.dart:34</sub>
    - `const BhpanRootKind(this.label);`  <sub>:40</sub>
    - `BhpanScope get scope => …`  <sub>:43</sub>
- `enum BhpanItemKind { folder, file }`
  <sub>enum · application/bhpan.dart:51</sub>
- `enum BhpanScope`
  <sub>enum · application/bhpan.dart:53</sub>
    - `const BhpanScope(this.label);`  <sub>:61</sub>
    - `bool get isPersonalWritable => …`  <sub>:64</sub>
    - `bool get isReadOnlyRecycle => …`  <sub>:65</sub>
    - `BhpanRootKind? get rootKind => …`  <sub>:67</sub>
- `enum BhpanSortField`
  <sub>enum · application/bhpan.dart:76</sub>
    - `const BhpanSortField(this.label);`  <sub>:81</sub>
- `List<BhpanItem> filterBhpanItems(List<BhpanItem> items, String filter) {…}`
  <sub>function · application/bhpan.dart:85</sub>
- `List<BhpanItem> sortBhpanItems( List<BhpanItem> raw, { required BhpanSortField field, required bool ascending, }) {…}` — Sorts BUAA Cloud Drive items with folders always preceding files.
  <sub>function · application/bhpan.dart:94</sub>
- `enum BhpanUploadChannel`
  <sub>enum · application/bhpan.dart:116</sub>
    - `const BhpanUploadChannel(this.label);`  <sub>:121</sub>
- `enum BhpanTransferPhase`
  <sub>enum · application/bhpan.dart:125</sub>
    - `const BhpanTransferPhase(this.label);`  <sub>:135</sub>
    - `bool get isTerminal => …`  <sub>:138</sub>
- `class BhpanQuota`
  <sub>class · application/bhpan.dart:147</sub>
    - `const BhpanQuota({required this.allocatedBytes, required this.usedBytes});`  <sub>:148</sub>
    - `int get remainingBytes => …`  <sub>:153</sub>
    - `double get usageRatio {…}`  <sub>:156</sub>
- `class BhpanItem`
  <sub>class · application/bhpan.dart:162</sub>
    - `const BhpanItem({ required this.id, required this.name, required this.kind, this.sizeBytes, this.modifiedAt, required this.scope, this.parentPath, this.rev, });`  <sub>:163</sub>
    - `bool get isFolder => …`  <sub>:183</sub>
    - `bool get canSendToCloudPrint {…}` — Whether this file satisfies library cloud print extension and 32 MiB limits.  <sub>:186</sub>
    - `String get extensionLower {…}`  <sub>:193</sub>
- `class BhpanDirListing`
  <sub>class · application/bhpan.dart:201</sub>
    - `const BhpanDirListing({ this.items = const [], this.complete = true, this.totalHint, });`  <sub>:202</sub>
- `class BhpanDirSize`
  <sub>class · application/bhpan.dart:213</sub>
    - `const BhpanDirSize({ required this.folders, required this.files, required this.totalBytes, });`  <sub>:214</sub>
- `class BhpanSearchHit`
  <sub>class · application/bhpan.dart:225</sub>
    - `const BhpanSearchHit({ required this.item, required this.parentPath, this.highlightName, });`  <sub>:226</sub>
- `class BhpanSearchResult`
  <sub>class · application/bhpan.dart:237</sub>
    - `const BhpanSearchResult({ this.hits = const [], this.total = 0, this.hasMore = false, });`  <sub>:238</sub>
- `class BhpanReceivedShare`
  <sub>class · application/bhpan.dart:249</sub>
    - `const BhpanReceivedShare({ required this.shareId, required this.title, required this.root, required this.passwordRequired, required this.canDownload, required this.canSave, required this.canUpload, this.expiresAt, });`  <sub>:250</sub>
- `class BhpanParsedShareInput`
  <sub>class · application/bhpan.dart:271</sub>
    - `const BhpanParsedShareInput({required this.shareId, this.extractedPassword});`  <sub>:272</sub>
- `class BhpanBreadcrumb`
  <sub>class · application/bhpan.dart:278</sub>
    - `const BhpanBreadcrumb({ required this.id, required this.name, required this.scope, });`  <sub>:279</sub>
- `class BhpanTransferTask`
  <sub>class · application/bhpan.dart:290</sub>
    - `const BhpanTransferTask({ required this.id, required this.name, required this.isUpload, required this.phase, required this.transferredBytes, required this.totalBytes, this.canCancel = true, this.channel, this.message, });`  <sub>:291</sub>
    - `double get progress {…}`  <sub>:313</sub>
    - `BhpanTransferTask copyWith({ BhpanTransferPhase? phase, int? transferredBytes, int? totalBytes, bool? canCancel, BhpanUploadChannel? channel, String? message, }) => …`  <sub>:318</sub>
- `class BhpanQuotaRead`
  <sub>class · application/bhpan.dart:338</sub>
    - `const BhpanQuotaRead({this.quota, this.failure});`  <sub>:339</sub>
- `class BhpanRootsRead`
  <sub>class · application/bhpan.dart:344</sub>
    - `const BhpanRootsRead({this.roots = const [], this.failure});`  <sub>:345</sub>
- `class BhpanDirRead`
  <sub>class · application/bhpan.dart:350</sub>
    - `const BhpanDirRead({this.listing, this.failure});`  <sub>:351</sub>
- `class BhpanDirSizeRead`
  <sub>class · application/bhpan.dart:356</sub>
    - `const BhpanDirSizeRead({this.size, this.failure});`  <sub>:357</sub>
- `class BhpanSearchRead`
  <sub>class · application/bhpan.dart:362</sub>
    - `const BhpanSearchRead({this.result, this.failure});`  <sub>:363</sub>
- `class BhpanSuggestNameRead`
  <sub>class · application/bhpan.dart:368</sub>
    - `const BhpanSuggestNameRead({this.suggestedName, this.failure});`  <sub>:369</sub>
- `class BhpanShareOpenRead`
  <sub>class · application/bhpan.dart:374</sub>
    - `const BhpanShareOpenRead({ this.share, this.passwordRequired = false, this.failure, this.message, });`  <sub>:375</sub>
- `class BhpanDownloadRead`
  <sub>class · application/bhpan.dart:387</sub>
    - `const BhpanDownloadRead({this.name, this.bytes, this.failure});`  <sub>:388</sub>
- `String? validateBhpanName(String raw) {…}` — Validates a cloud drive file or folder name; returns `null` when valid.
  <sub>function · application/bhpan.dart:395</sub>
- `BhpanParsedShareInput? parseBhpanShareInput( String raw, { required String allowedHost, }) {…}` — Parses a bare share ID, an HTTPS link on [allowedHost], or a full pasted
  <sub>function · application/bhpan.dart:414</sub>
- `BhpanUploadChannel selectBhpanUploadChannel({ required BhpanScope scope, required int bytes, required bool fastMatch, }) {…}` — Chooses the AnyShare upload channel for [scope] and file size in [bytes].
  <sub>function · application/bhpan.dart:469</sub>
- `String formatBhpanBytes(int bytes) {…}`
  <sub>function · application/bhpan.dart:483</sub>
- `String formatBhpanTimestamp(int? epochSeconds) {…}`
  <sub>function · application/bhpan.dart:493</sub>
- `String bhpanFailureMessage(FailureCode code) => …`
  <sub>function · application/bhpan.dart:504</sub>
- `typedef BhpanUploadProgressCallback = void Function(`
  <sub>typedef · application/bhpan.dart:514</sub>
- `abstract interface class BhpanGateway` — Application port for BUAA Cloud Drive (Phase 1 core workbench + search +
  <sub>class · application/bhpan.dart:523</sub>
    - `Future<BhpanQuotaRead> loadBhpanQuota();`  <sub>:528</sub>
    - `Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind);`  <sub>:529</sub>
    - `Future<BhpanDirRead> listBhpanDir( String folderId, { required BhpanScope scope, });`  <sub>:530</sub>
    - `Future<BhpanDirSizeRead> statBhpanDir( String folderId, { required BhpanScope scope, });`  <sub>:534</sub>
    - `Future<BhpanSearchRead> searchBhpanFiles( String query, { String? scopeFolderId, });`  <sub>:538</sub>
    - `Future<BhpanSuggestNameRead> suggestBhpanName(String parentId, String name);`  <sub>:542</sub>
    - `Future<BhpanShareOpenRead> openBhpanShare({ required String shareId, String? password, });`  <sub>:543</sub>
    - `Future<BhpanDownloadRead> downloadBhpanFile( String itemId, { required BhpanScope scope, });`  <sub>:547</sub>
    - `Future<MutationResponse> createBhpanDir({ required String parentId, required String name, });`  <sub>:551</sub>
    - `Future<MutationResponse> renameBhpanItem({ required String itemId, required BhpanItemKind kind, required String newName, });`  <sub>:555</sub>
    - `Future<MutationResponse> moveBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, });`  <sub>:560</sub>
    - `Future<MutationResponse> copyBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, bool fromShare = false, });`  <sub>:565</sub>
    - `Future<MutationResponse> deleteBhpanItem( String itemId, { required BhpanItemKind kind, });`  <sub>:571</sub>
    - `Future<MutationResponse> uploadBhpanFile({ required String parentId, required BhpanScope scope, required String name, required Uint8List bytes, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, });`  <sub>:575</sub>
- `abstract interface class BufferedBhpanGateway` — Optional native path for large uploads. Byte-only gateways remain supported.
  <sub>class · application/bhpan.dart:586</sub>
    - `Future<MutationResponse> uploadBhpanFilePayload({ required String parentId, required BhpanScope scope, required String name, required UploadPayload payload, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, });`  <sub>:588</sub>

## application/busy_gate.dart

- `class BusyGate` — A busy flag that recovers on its own.
  <sub>class · application/busy_gate.dart:15</sub>
    - `bool get busy => …`  <sub>:24</sub>
    - `bool enter() {…}` — Close the gate. Returns false when it was already closed.  <sub>:27</sub>
    - `void leave() {…}` — Reopen the gate. Safe to call when already open.  <sub>:41</sub>
    - `void Function()? onExpired;` — Called when the deadline passed while the work was still in flight.  <sub>:51</sub>
    - `void dispose() {…}`  <sub>:53</sub>

## application/bykc.dart

- `class BykcSemester`
  <sub>class · application/bykc.dart:6</sub>
    - `const BykcSemester({ required this.id, required this.name, this.start, this.end, });`  <sub>:7</sub>
- `class BykcCourseDetails` — Course enrollment details. Absent values stay null; they are never
  <sub>class · application/bykc.dart:20</sub>
    - `const BykcCourseDetails({ this.start, this.end, this.selectStart, this.selectEnd, this.cancelEnd, this.capacity, this.enrolled, this.campuses = const [], this.summary, this.summaryImages = const [], this.selected, this.hasSignConfig, });`  <sub>:21</sub>
- `class BykcCourse`
  <sub>class · application/bykc.dart:57</sub>
    - `const BykcCourse({ required this.id, required this.name, this.teacher, this.position, this.category, this.subcategory, this.details, });`  <sub>:58</sub>
    - `String get categoryLabel {…}` — Subcategory wins when present; an empty chain stays unclassified.  <sub>:74</sub>
- `class BykcCatalog` — Catalog view flattened by core: `terms`, `courses` and the projected
  <sub>class · application/bykc.dart:84</sub>
    - `const BykcCatalog({required this.courses, this.currentTerm});`  <sub>:85</sub>
- `class BykcChosenRecord`
  <sub>class · application/bykc.dart:91</sub>
    - `const BykcChosenRecord({ required this.id, required this.course, this.selectedAt, this.checkin, this.passed, this.score, });`  <sub>:92</sub>
    - `String get attendanceLabel => …`  <sub>:107</sub>
    - `String get resultLabel => …`  <sub>:113</sub>
- `class BykcChosenCourses`
  <sub>class · application/bykc.dart:121</sub>
    - `const BykcChosenCourses({this.term, this.courses});`  <sub>:122</sub>
- `class BykcStatisticsEntry`
  <sub>class · application/bykc.dart:128</sub>
    - `const BykcStatisticsEntry({ required this.category, required this.subcategory, required this.requiredCount, required this.completed, });`  <sub>:129</sub>
    - `bool get complete => …`  <sub>:139</sub>
- `class BykcStatistics`
  <sub>class · application/bykc.dart:142</sub>
    - `const BykcStatistics({required this.entries, this.validCourseCount});`  <sub>:143</sub>
- `sealed class BykcPartRead`
  <sub>class · application/bykc.dart:149</sub>
    - `const BykcPartRead();`  <sub>:150</sub>
- `class BykcCatalogRead extends BykcPartRead`
  <sub>class · application/bykc.dart:154</sub>
    - `const BykcCatalogRead({this.data, this.failure});`  <sub>:155</sub>
- `class BykcChosenRead extends BykcPartRead`
  <sub>class · application/bykc.dart:161</sub>
    - `const BykcChosenRead({this.data, this.failure});`  <sub>:162</sub>
- `class BykcStatisticsRead extends BykcPartRead`
  <sub>class · application/bykc.dart:168</sub>
    - `const BykcStatisticsRead({this.data, this.failure});`  <sub>:169</sub>

## application/bykc_rules.dart

- `enum BykcStatusFilter`
  <sub>enum · application/bykc_rules.dart:9</sub>
    - `const BykcStatusFilter(this.label);`  <sub>:14</sub>
    - `static BykcStatusFilter fromName(String? raw) => …`  <sub>:17</sub>
- `enum BykcSignFilter`
  <sub>enum · application/bykc_rules.dart:23</sub>
    - `const BykcSignFilter(this.label);`  <sub>:27</sub>
    - `static BykcSignFilter fromName(String? raw) => …`  <sub>:30</sub>
- `enum BykcCourseWindow { selectable, upcoming, full, ended, unknown }`
  <sub>enum · application/bykc_rules.dart:36</sub>
- `class BykcFilterState` — Multi-dimensional BYKC catalog filter persisted per account.
  <sub>class · application/bykc_rules.dart:39</sub>
    - `const BykcFilterState({ this.category = '全部', this.campus = '全部', this.status = BykcStatusFilter.all, this.signMode = BykcSignFilter.all, });`  <sub>:40</sub>
    - `bool get isDefault => …`  <sub>:52</sub>
    - `int get activeFilterCount {…}`  <sub>:58</sub>
    - `String get summaryLabel {…}`  <sub>:67</sub>
    - `BykcFilterState copyWith({ String? category, String? campus, BykcStatusFilter? status, BykcSignFilter? signMode, }) => …`  <sub>:78</sub>
    - `Map<String, Object> toJson() => …`  <sub>:90</sub>
    - `String encode() => …`  <sub>:98</sub>
    - `static BykcFilterState decode(String? raw) {…}`  <sub>:100</sub>
- `BykcCourseWindow classifyBykcCourseWindow( BykcCourse course, DateTime nowBeijing, ) {…}` — Classifies a BYKC course relative to [nowBeijing] without fabricating
  <sub>function · application/bykc_rules.dart:121</sub>
- `String normalizeBykcCampusLabel(String raw) {…}` — Normalizes upstream BYKC campus codes (e.g. `ALL` -> `全部校区`) so list
  <sub>function · application/bykc_rules.dart:157</sub>
- `List<String> normalizeBykcCampuses(List<String> raw) {…}` — Deduplicates and normalizes a course's campus list while preserving order.
  <sub>function · application/bykc_rules.dart:164</sub>
- `List<String> extractBykcCampuses(List<BykcCourse> courses) {…}`
  <sub>function · application/bykc_rules.dart:176</sub>
- `List<BykcCourse> filterBykcCourses( List<BykcCourse> courses, { required BykcFilterState filter, required String query, required DateTime nowBeijing, }) {…}`
  <sub>function · application/bykc_rules.dart:185</sub>
- `class BykcConflictItem` — One time-overlap conflict between a BYKC course and a schedule class or
  <sub>class · application/bykc_rules.dart:233</sub>
    - `const BykcConflictItem({ required this.source, required this.title, required this.timeLabel, });`  <sub>:234</sub>
- `List<BykcConflictItem> detectBykcConflicts( BykcCourse target, { ScheduleResponse? schedule, List<BykcChosenRecord>? chosen, }) {…}` — Detects strict half-open `[start, end)` time overlaps between [target] and
  <sub>function · application/bykc_rules.dart:248</sub>
- `DateTime? bykcSelectReminderTime( BykcCourse course, { required DateTime nowBeijing, }) {…}` — Computes the 5-minute-prior registration reminder time for an upcoming BYKC
  <sub>function · application/bykc_rules.dart:326</sub>
- `DateTime? parseBeijingDateTime(String? raw) => …`
  <sub>function · application/bykc_rules.dart:337</sub>
- `DateTime? parseBeijingDate(String? raw) => …`
  <sub>function · application/bykc_rules.dart:339</sub>

## application/campus_activities.dart

- `class CampusActivity`
  <sub>class · application/campus_activities.dart:3</sub>
    - `const CampusActivity({ required this.id, required this.title, required this.category, required this.publishedAt, required this.activityTime, required this.place, required this.url, });`  <sub>:4</sub>
- `class CampusActivities`
  <sub>class · application/campus_activities.dart:17</sub>
    - `const CampusActivities({ required this.page, required this.activities, required this.fetchedAt, });`  <sub>:18</sub>
- `class CampusActivitiesRead`
  <sub>class · application/campus_activities.dart:29</sub>
    - `const CampusActivitiesRead({this.data, this.failure});`  <sub>:30</sub>
- `abstract interface class CampusActivitiesGateway implements MirrorEnvironment` — Public campus activities; no login, no writes and no background polling.
  <sub>class · application/campus_activities.dart:36</sub>
    - `Future<CampusActivitiesRead> campusActivities({int page, bool forceRefresh});`  <sub>:37</sub>

## application/campus_card.dart

- `abstract interface class CampusCardGateway implements MirrorEnvironment`
  <sub>class · application/campus_card.dart:4</sub>
    - `Future<CampusCardBalanceResponse> campusCardBalance();`  <sub>:5</sub>

## application/career.dart

- `class CareerEvent` — Public career activities. School status text is preserved verbatim.
  <sub>class · application/career.dart:4</sub>
    - `const CareerEvent({ required this.id, required this.title, required this.campus, required this.place, required this.beginsAt, required this.endsAt, required this.fairType, required this.status, required this.url, });`  <sub>:5</sub>
- `class CareerEvents`
  <sub>class · application/career.dart:28</sub>
    - `const CareerEvents({ required this.month, required this.events, required this.fetchedAt, });`  <sub>:29</sub>
- `class CareerEventsRead`
  <sub>class · application/career.dart:39</sub>
    - `const CareerEventsRead({this.data, this.failure});`  <sub>:40</sub>

## application/cgyy_commands.dart

- `sealed class CgyyCommand` — Typed commands for the CGYY write boundary. JSON is produced only by the
  <sub>class · application/cgyy_commands.dart:3</sub>
    - `const CgyyCommand();`  <sub>:4</sub>
    - `Map<String, Object?> toPayload();`  <sub>:6</sub>
- `final class CgyyStatusCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:9</sub>
    - `const CgyyStatusCommand();`  <sub>:10</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:13</sub>
- `final class CgyyOptionsCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:16</sub>
    - `const CgyyOptionsCommand({required this.siteId, required this.date});`  <sub>:17</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:23</sub>
- `final class CgyyPrepareCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:30</sub>
    - `const CgyyPrepareCommand(this.draft);`  <sub>:31</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:36</sub>
- `final class CgyySubmitCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:42</sub>
    - `const CgyySubmitCommand({ required this.challengeId, required this.x, required this.width, });`  <sub>:43</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:53</sub>
- `final class CgyyCancelCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:61</sub>
    - `const CgyyCancelCommand(this.orderId);`  <sub>:62</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:67</sub>
- `final class CgyyReviewCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:70</sub>
    - `const CgyyReviewCommand();`  <sub>:71</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:74</sub>
- `final class CgyyAcknowledgeCommand extends CgyyCommand`
  <sub>class · application/cgyy_commands.dart:77</sub>
    - `const CgyyAcknowledgeCommand(this.reviewId);`  <sub>:78</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:83</sub>
- `class CgyyBookingDraft` — The booking form values as one snapshot. Missing values stay empty so the
  <sub>class · application/cgyy_commands.dart:91</sub>
    - `const CgyyBookingDraft({ required this.siteId, required this.siteName, required this.date, required this.spaceId, required this.spaceName, required this.timeIds, required this.times, required this.participantCount, required this.purposeId, required this.purposeName, required this.phone, required this.theme, required this.content, required this.joiners, required this.philosophy, required this.offSchool, });`  <sub>:92</sub>
    - `bool get isComplete => …`  <sub>:119</sub>
    - `String get summary => …`  <sub>:133</sub>
    - `Map<String, Object?> toPayload() => …`  <sub>:148</sub>

## application/cgyy_models.dart

- `class CgyySite`
  <sub>class · application/cgyy_models.dart:6</sub>
    - `const CgyySite({ required this.id, required this.name, this.venue = '', this.campus = '', this.seats, });`  <sub>:7</sub>
- `class CgyySlot`
  <sub>class · application/cgyy_models.dart:20</sub>
    - `const CgyySlot({required this.time, required this.status});`  <sub>:21</sub>
- `class CgyySpace`
  <sub>class · application/cgyy_models.dart:26</sub>
    - `const CgyySpace({required this.name, required this.slots});`  <sub>:27</sub>
- `class CgyyDay`
  <sub>class · application/cgyy_models.dart:33</sub>
    - `const CgyyDay({required this.date, required this.spaces});`  <sub>:34</sub>
- `class CgyyOrder` — Order values preserve absent approval fields as unknown.
  <sub>class · application/cgyy_models.dart:41</sub>
    - `const CgyyOrder({ required this.id, required this.place, required this.date, required this.time, required this.status, this.orderStatus, this.checkStatus, this.canCancel = false, });`  <sub>:42</sub>
- `class CgyyBookingChoice`
  <sub>class · application/cgyy_models.dart:60</sub>
    - `const CgyyBookingChoice({ required this.spaceId, required this.spaceName, required this.timeId, required this.time, });`  <sub>:61</sub>
- `class CgyyPurpose`
  <sub>class · application/cgyy_models.dart:72</sub>
    - `const CgyyPurpose({required this.id, required this.name});`  <sub>:73</sub>
- `class CgyyBookingOptions`
  <sub>class · application/cgyy_models.dart:79</sub>
    - `const CgyyBookingOptions({ required this.choices, required this.purposes, required this.usesFallbackPurposes, });`  <sub>:80</sub>
- `class CgyyChallenge` — Jigsaw challenge images stay raw data URLs; decoding happens in the widget
  <sub>class · application/cgyy_models.dart:93</sub>
    - `const CgyyChallenge({ required this.id, required this.background, required this.jigsaw, });`  <sub>:94</sub>
- `class CgyyReviewSnapshot`
  <sub>class · application/cgyy_models.dart:103</sub>
    - `const CgyyReviewSnapshot({required this.id, required this.orders});`  <sub>:104</sub>
- `class CgyyActionResult` — One write-flow result envelope. An unrecognized state stays `unknown`
  <sub>class · application/cgyy_models.dart:112</sub>
    - `static const knownStates = {…}`  <sub>:136</sub>
    - `bool get isKnown => …`  <sub>:154</sub>
    - `bool get requiresReview => …`  <sub>:155</sub>
    - `bool get isChallenge => …`  <sub>:156</sub>
    - `bool get isReady => …`  <sub>:157</sub>
    - `bool get isReviewRequired => …`  <sub>:158</sub>
- `class CgyyWriteStatus` — The guard status of the last local write; anything but ready/uncertain
  <sub>class · application/cgyy_models.dart:163</sub>
- `class CgyyLockCode`
  <sub>class · application/cgyy_models.dart:178</sub>
    - `const CgyyLockCode({ this.qrCode, this.dueDate, this.tradeNo, this.venueName, this.siteName, this.spaceName, this.orderName, this.reservationDate, this.reservationDateDetail, this.reservationStartDate, this.reservationEndDate, });`  <sub>:179</sub>
    - `bool get hasPassword => …`  <sub>:200</sub>
    - `bool get hasUpcomingReservation => …`  <sub>:202</sub>
- `class CgyyLoadRead` — One CGYY read: exactly one shape is non-null, mirroring the Rust union.
  <sub>class · application/cgyy_models.dart:210</sub>
    - `const CgyyLoadRead({ this.sites, this.day, this.orders, this.order, this.lockCode, this.failure, });`  <sub>:211</sub>

## application/checkin_progress.dart

- `class CheckinProgressTelemetry` — Optional iClass progress telemetry attached to a check-in read. Local hint
  <sub>class · application/checkin_progress.dart:5</sub>
    - `const CheckinProgressTelemetry({ required this.phase, required this.elapsedSeconds, });`  <sub>:6</sub>
- `class CheckinProgressRead`
  <sub>class · application/checkin_progress.dart:15</sub>
    - `const CheckinProgressRead({this.data, this.failure});`  <sub>:16</sub>

## application/checkin_qr.dart

- `enum CheckinQrSaveStatus { savedToGallery, savedToFile, cancelled, stale }`
  <sub>enum · application/checkin_qr.dart:8</sub>
- `enum CheckinScannerHost { ibuaa, wecom, none }`
  <sub>enum · application/checkin_qr.dart:10</sub>
- `enum CheckinQuickNotificationStatus { shown, permissionDenied, unavailable }`
  <sub>enum · application/checkin_qr.dart:12</sub>
- `extension CheckinScannerHostLabel on CheckinScannerHost`
  <sub>extension · application/checkin_qr.dart:14</sub>
    - `String get displayName => …`  <sub>:15</sub>
- `typedef CheckinQrSaver = Future<CheckinQrSaveStatus> Function(` — Saves a freshly rendered check-in QR PNG so the user can select it from
  <sub>typedef · application/checkin_qr.dart:24</sub>
- `abstract interface class CheckinQrQuickHelper` — Optional Android single-phone check-in QR acceleration port:
  <sub>class · application/checkin_qr.dart:32</sub>
    - `Future<CheckinScannerHost> probeScannerApp();`  <sub>:33</sub>
    - `Future<CheckinScannerHost> launchScannerApp();`  <sub>:35</sub>
    - `Future<CheckinQuickNotificationStatus> showQuickNotification({ String? statusText, });`  <sub>:37</sub>
    - `Future<void> dismissQuickNotification();`  <sub>:41</sub>
    - `void setRefreshFromNotificationHandler(Future<void> Function()? handler);`  <sub>:43</sub>

## application/cloud_print.dart

- `enum CloudPrintColor`
  <sub>enum · application/cloud_print.dart:66</sub>
    - `const CloudPrintColor(this.label);`  <sub>:70</sub>
- `enum CloudPrintPaper`
  <sub>enum · application/cloud_print.dart:74</sub>
    - `const CloudPrintPaper(this.label);`  <sub>:79</sub>
- `enum CloudPrintDuplex`
  <sub>enum · application/cloud_print.dart:83</sub>
    - `const CloudPrintDuplex(this.label);`  <sub>:88</sub>
- `enum CloudPrintStationState`
  <sub>enum · application/cloud_print.dart:92</sub>
    - `const CloudPrintStationState(this.label);`  <sub>:98</sub>
- `class CloudPrintOptions`
  <sub>class · application/cloud_print.dart:102</sub>
    - `const CloudPrintOptions({ this.color = CloudPrintColor.blackWhite, this.paper = CloudPrintPaper.auto, this.duplex = CloudPrintDuplex.simplex, this.copies = 1, this.pageFrom, this.pageTo, this.convertJpegToPdf = true, });`  <sub>:103</sub>
    - `CloudPrintPaper effectivePaper({required bool disablesAutoPaper}) {…}`  <sub>:121</sub>
    - `String? validationError({bool ignorePageRange = false}) {…}` — Returns `null` when valid, otherwise a user-facing validation hint.  <sub>:129</sub>
    - `String summaryLine({ required bool allDisablesAutoPaper, bool anyDisablesAutoPaper = false, required bool isImage, }) {…}`  <sub>:144</sub>
    - `CloudPrintOptions copyWith({ CloudPrintColor? color, CloudPrintPaper? paper, CloudPrintDuplex? duplex, int? copies, int? pageFrom, int? pageTo, bool clearPageRange = false, bool? convertJpegToPdf, }) => …`  <sub>:161</sub>
- `class CloudPrintFileValidation`
  <sub>class · application/cloud_print.dart:181</sub>
    - `const CloudPrintFileValidation({ required this.supported, required this.isImage, required this.isJpeg, required this.isTxt, required this.disablesAutoPaper, this.error, });`  <sub>:182</sub>
- `CloudPrintFileValidation validateCloudPrintCandidate(String name, int size) {…}`
  <sub>function · application/cloud_print.dart:199</sub>
- `String formatCloudPrintBytes(int bytes) {…}`
  <sub>function · application/cloud_print.dart:260</sub>
- `class CloudPrintSelectedFile` — Picker reference and selection metadata, scoped to the open page.
  <sub>class · application/cloud_print.dart:269</sub>
    - `const CloudPrintSelectedFile({ required this.id, required this.name, required this.source, required this.size, required this.validation, this.modified, });`  <sub>:270</sub>
- `class CloudPrintUploadRecord`
  <sub>class · application/cloud_print.dart:287</sub>
    - `const CloudPrintUploadRecord({ required this.fileName, required this.state, required this.message, });`  <sub>:288</sub>
    - `bool get isAccepted => …`  <sub>:298</sub>
    - `bool get isRejected => …`  <sub>:299</sub>
    - `bool get isUncertain => …`  <sub>:300</sub>
- `class CloudPrintJob`
  <sub>class · application/cloud_print.dart:303</sub>
    - `const CloudPrintJob({ required this.id, required this.name, required this.date, required this.time, required this.rawCreateTime, this.pages, required this.copies, });`  <sub>:304</sub>
    - `bool get isRawImage {…}`  <sub>:322</sub>
- `class CloudPrintJobsRead`
  <sub>class · application/cloud_print.dart:330</sub>
    - `const CloudPrintJobsRead({ this.jobs = const [], this.failure, this.failureDetail, });`  <sub>:331</sub>
- `class CloudPrintPreviewRead`
  <sub>class · application/cloud_print.dart:342</sub>
    - `const CloudPrintPreviewRead({ this.pngBytes, this.failure, this.failureDetail, });`  <sub>:343</sub>
    - `bool get isImagePreviewUnsupported => …`  <sub>:353</sub>
- `class CloudPrintStation`
  <sub>class · application/cloud_print.dart:358</sub>
    - `const CloudPrintStation({ required this.name, this.group, required this.state, required this.papers, required this.capabilities, });`  <sub>:359</sub>
- `class CloudPrintStationsRead`
  <sub>class · application/cloud_print.dart:374</sub>
    - `const CloudPrintStationsRead({ this.stations = const [], this.failure, this.failureDetail, });`  <sub>:375</sub>
- `abstract interface class CloudPrintGateway` — Application port for library cloud print (upload queue, page preview,
  <sub>class · application/cloud_print.dart:388</sub>
    - `Future<CloudPrintJobsRead> loadCloudPrintJobs();`  <sub>:389</sub>
    - `Future<CloudPrintPreviewRead> loadCloudPrintPreview({ required String jobId, required String rawCreateTime, required int page, });`  <sub>:390</sub>
    - `Future<CloudPrintStationsRead> loadCloudPrintStations();`  <sub>:395</sub>
    - `Future<MutationResponse> uploadCloudPrintFile({ required String name, required Uint8List bytes, required CloudPrintOptions options, });`  <sub>:396</sub>
    - `Future<MutationResponse> deleteCloudPrintJob(String jobId);`  <sub>:401</sub>
- `abstract interface class BufferedCloudPrintGateway` — Optional native path for large uploads. Byte-only gateways remain supported.
  <sub>class · application/cloud_print.dart:405</sub>
    - `Future<MutationResponse> uploadCloudPrintFilePayload({ required String name, required UploadPayload payload, required CloudPrintOptions options, });`  <sub>:407</sub>

## application/collection_window.dart

- `class CollectionWindow` — Bounded presentation of an already-loaded result, independent of transport.
  <sub>class · application/collection_window.dart:3</sub>
    - `int page = 0;`  <sub>:7</sub>
    - `int get count => …`  <sub>:8</sub>
    - `int get pageCount => …`  <sub>:9</sub>
    - `int get start => …`  <sub>:10</sub>
    - `int get end => …`  <sub>:11</sub>
    - `void reconcile(Iterable<String> keys, {bool reset = false}) {…}`  <sub>:13</sub>
    - `void select(int value) => …`  <sub>:24</sub>

## application/custom_schedule.dart

- `bool isCustomScheduleCourse(ScheduleCourse course) => …`
  <sub>function · application/custom_schedule.dart:8</sub>
- `class CustomScheduleCourse` — A local, user-authored custom course stored separately from official school
  <sub>class · application/custom_schedule.dart:13</sub>
    - `const CustomScheduleCourse({ required this.id, required this.name, required this.day, required this.startSection, required this.endSection, required this.startWeek, required this.endWeek, this.place, this.teacher, this.termId, });`  <sub>:14</sub>
    - `bool appliesToWeek(int week) => …`  <sub>:39</sub>
    - `ScheduleCourse toScheduleCourse() => …`  <sub>:41</sub>
    - `Map<String, Object?> toJson() => …`  <sub>:51</sub>
    - `static String? normalizeTerm(String? value) {…}`  <sub>:65</sub>
    - `static CustomScheduleCourse? fromJson(Object? raw) {…}`  <sub>:70</sub>
    - `static String encodeList(List<CustomScheduleCourse> items) => …`  <sub>:122</sub>
    - `static List<CustomScheduleCourse> decodeList(String? raw) => …`  <sub>:127</sub>
    - `static List<CustomScheduleCourse>? tryDecodeList(String? raw) {…}` — A corrupt or newer file must not be overwritten by the next edit.  <sub>:131</sub>
- `List<ScheduleCourse> mergeWithCustomCourses( List<ScheduleCourse> official, List<CustomScheduleCourse> custom, int weekNumber, { String? termId, }) {…}` — Merges official school courses with active local custom courses for
  <sub>function · application/custom_schedule.dart:156</sub>

## application/delete_journal.dart

- `enum DeleteModule { bhpan, cloudPrint }` — A reservation is created before a school write. Its presence, even when
  <sub>enum · application/delete_journal.dart:3</sub>
- `abstract interface class DeleteJournal`
  <sub>class · application/delete_journal.dart:5</sub>
    - `String keyFor(String id);`  <sub>:7</sub>
    - `Future<Set<String>> recover();`  <sub>:8</sub>
    - `Future<bool> reserve(String key);`  <sub>:9</sub>
    - `Future<void> release(String key);`  <sub>:10</sub>
- `abstract interface class DeleteJournalSource` — Only account-bound production adapters provide durable recovery.
  <sub>class · application/delete_journal.dart:14</sub>
    - `DeleteJournal? deleteJournal(DeleteModule module);`  <sub>:15</sub>

## application/diagnostic_log.dart

- `class DiagnosticEntry` — Allowlisted diagnostics only: no exception text, URLs, account or payloads.
  <sub>class · application/diagnostic_log.dart:7</sub>
    - `const DiagnosticEntry(this.code, this.at);`  <sub>:8</sub>
    - `String get hint => …`  <sub>:11</sub>
    - `String get summary => …`  <sub>:22</sub>
- `class DiagnosticLog extends SafeChangeNotifier`
  <sub>class · application/diagnostic_log.dart:25</sub>
    - `static final shared = DiagnosticLog();`  <sub>:26</sub>
    - `final List<DiagnosticEntry> entries = [];`  <sub>:27</sub>
    - `void record(FailureCode? failure, {bool showHint = true}) {…}`  <sub>:29</sub>
    - `void dismiss() {…}`  <sub>:51</sub>

## application/environment.dart

- `abstract interface class MirrorEnvironment` — Which backing environment a gateway is running against.
  <sub>class · application/environment.dart:5</sub>

## application/evaluation.dart

- `enum EvaluationCourseStatus { pending, completed, unknown }`
  <sub>enum · application/evaluation.dart:3</sub>
- `class EvaluationCourseItem`
  <sub>class · application/evaluation.dart:5</sub>
    - `const EvaluationCourseItem({ required this.id, required this.courseName, this.teacherName, this.questionnaireName, this.category, required this.status, });`  <sub>:6</sub>
- `class TeachingEvaluationReport`
  <sub>class · application/evaluation.dart:23</sub>
    - `const TeachingEvaluationReport({ this.taskId, this.taskName, this.term, required this.courses, required this.fetchedAt, this.fromCache = false, this.stale = false, });`  <sub>:24</sub>
    - `int get completedCount => …`  <sub>:42</sub>
    - `int get pendingCount => …`  <sub>:46</sub>
    - `int get unknownCount => …`  <sub>:49</sub>
- `class TeachingEvaluationRead`
  <sub>class · application/evaluation.dart:53</sub>
    - `const TeachingEvaluationRead({this.data, this.failure});`  <sub>:54</sub>
- `abstract interface class TeachingEvaluationGateway`
  <sub>class · application/evaluation.dart:60</sub>
    - `Future<TeachingEvaluationRead> loadTeachingEvaluation({ bool forceRefresh = false, });`  <sub>:61</sub>

## application/exercise.dart

- `class ExerciseCounts` — Only school-provided counts and domain projections, scoped to this page.
  <sub>class · application/exercise.dart:4</sub>
    - `const ExerciseCounts({ this.credited, this.submitted, this.td, this.rewards, this.total, this.week, this.weekLimit, this.target, });`  <sub>:5</sub>
- `class ExerciseRead`
  <sub>class · application/exercise.dart:18</sub>
    - `const ExerciseRead({this.data, this.failure});`  <sub>:19</sub>
- `abstract interface class ExerciseGateway`
  <sub>class · application/exercise.dart:24</sub>
    - `Future<ExerciseRead> exerciseCounts();`  <sub>:25</sub>

## application/external_links.dart

- `typedef ExternalLinkLauncher = Future<bool> Function(Uri url);` — Opens a validated URL using the host platform.
  <sub>typedef · application/external_links.dart:2</sub>

## application/failure_message.dart

- `String failureMessage(FailureCode? code, {String? detail}) {…}` — Maps typed Rust domain failure codes to human-readable Chinese error messages.
  <sub>function · application/failure_message.dart:5</sub>
- `String failureAdvice({required bool hasStaleValue, FailureCode? failure}) {…}` — The advice line shown under a failed read.
  <sub>function · application/failure_message.dart:39</sub>

## application/file_actions.dart

- `typedef HomeworkFilePicker = Future<XFile?> Function();` — Local file actions the presentation layer needs. The composition root binds
  <sub>typedef · application/file_actions.dart:11</sub>
- `typedef CloudPrintFilesPicker = Future<List<XFile>> Function();` — Picks one or more local files to enqueue for library cloud print.
  <sub>typedef · application/file_actions.dart:14</sub>
- `typedef HomeworkFileSave = Future<FileSaveResult> Function(` — Saves the file the user chose. The commit is the authorization point: a
  <sub>typedef · application/file_actions.dart:18</sub>
- `enum FileSaveStatus { saved, cancelled, stale }`
  <sub>enum · application/file_actions.dart:24</sub>
- `enum FileOpenStatus { opened, unsupported, unavailable, stale }`
  <sub>enum · application/file_actions.dart:26</sub>
- `class FileSaveResult` — Contains a local capability only, never a school URL, credential or raw URI.
  <sub>class · application/file_actions.dart:29</sub>
    - `final Future<FileOpenStatus> Function()? _opener;`  <sub>:41</sub>
    - `bool get canOpen => …`  <sub>:42</sub>
    - `Future<FileOpenStatus> open() async => …`  <sub>:43</sub>
- `enum GalleryImageSaveStatus { savedToGallery, savedToFile, cancelled, stale }`
  <sub>enum · application/file_actions.dart:47</sub>
- `typedef GalleryImageSaver = Future<GalleryImageSaveStatus> Function(` — Domain-neutral saver for user-initiated PNG exports (e.g. BYKC course
  <sub>typedef · application/file_actions.dart:52</sub>

## application/finance.dart

- `class FinanceIncomeEntry` — Whitelisted student finance income entry. Never retains ID-card or bank numbers.
  <sub>class · application/finance.dart:4</sub>
    - `const FinanceIncomeEntry({ required this.id, this.project, this.description, this.grossMinor, this.taxMinor, this.netMinor, this.taxRate, this.recordedDate, this.year, this.month, });`  <sub>:5</sub>
- `class FinanceIncomeReport`
  <sub>class · application/finance.dart:30</sub>
    - `const FinanceIncomeReport({ required this.entries, required this.total, required this.fetchedAt, });`  <sub>:31</sub>
- `class FinanceIncomeRead`
  <sub>class · application/finance.dart:42</sub>
    - `const FinanceIncomeRead({this.data, this.failure});`  <sub>:43</sub>
- `abstract interface class FinanceIncomeGateway`
  <sub>class · application/finance.dart:49</sub>
    - `Future<FinanceIncomeRead> loadFinanceIncomes();`  <sub>:50</sub>

## application/gateway_verification_failure.dart

- `class GatewayVerificationException implements Exception` — Typed failure preserves school rejection, expiry and transport distinctions.
  <sub>class · application/gateway_verification_failure.dart:4</sub>
    - `const GatewayVerificationException(this.failure);`  <sub>:5</sub>

## application/grade_baseline.dart

- `class GradeBaseline` — Account-isolated digest-only baseline map across up to [_maxTrackedTerms]
  <sub>class · application/grade_baseline.dart:14</sub>
    - `const GradeBaseline({ required this.terms, required this.updatedAt, });`  <sub>:15</sub>
    - `Map<String, String>? entriesFor(String termId) => …`  <sub>:23</sub>
    - `String encode() => …`  <sub>:25</sub>
    - `static GradeBaseline? decode(String? raw) {…}`  <sub>:31</sub>
- `class GradeNewNotice` — Privacy-safe count-only banner payload for newly detected grades.
  <sub>class · application/grade_baseline.dart:82</sub>
    - `const GradeNewNotice({ required this.termId, required this.newCount, required this.updatedCount, required this.detectedAt, });`  <sub>:83</sub>
    - `int get totalChanges => …`  <sub>:95</sub>
    - `String encode() => …`  <sub>:97</sub>
    - `static GradeNewNotice? decode(String? raw) {…}`  <sub>:105</sub>
- `class GradeDiffOutcome`
  <sub>class · application/grade_baseline.dart:132</sub>
    - `const GradeDiffOutcome({ required this.baseline, required this.isFirstBaseline, required this.newlyPublished, required this.scoreUpdated, });`  <sub>:133</sub>
    - `bool get hasChanges => …`  <sub>:145</sub>
- `GradeDiffOutcome? diffGradeResponse( GradeBaseline? previous, GradeResponse current, { required String timestamp, }) {…}` — Compares a freshly loaded [GradeResponse] against [previous] for the same
  <sub>function · application/grade_baseline.dart:151</sub>

## application/grade_simulator.dart

- `class GradeRulePreset` — Declarative, code-free local filter rule for selective weighted average and
  <sub>class · application/grade_simulator.dart:10</sub>
    - `const GradeRulePreset({ required this.name, this.includeCourseTypes = const [], this.excludeCourseTypes = const [], this.excludeNameKeywords = const [], this.minCredit, });`  <sub>:11</sub>
    - `static const List<GradeRulePreset> builtIn = [ GradeRulePreset(name: '全部有效成绩'), GradeRulePreset( name: '仅必修与核心课', includeCourseTypes: ['必修', '核心'], ), GradeRulePreset( name: '排除选修与体育', excludeCourseTypes: ['选修', '公选'], excludeNameKeywords: ['体育'], ), ];`  <sub>:25</sub>
    - `Map<String, Object?> toJson() => …`  <sub>:38</sub>
    - `String encodeJson() => …`  <sub>:47</sub>
    - `static GradeRulePreset? parseJson(String raw) {…}`  <sub>:49</sub>
    - `static List<GradeRulePreset> decodeList(String? raw) {…}`  <sub>:87</sub>
    - `static String encodeList(List<GradeRulePreset> presets) => …`  <sub>:105</sub>
- `String? gradeNumericIneligibilityReason(GradeCourse course) {…}` — Checks whether a course has both a valid numeric score and positive credit.
  <sub>function · application/grade_simulator.dart:110</sub>
- `class GradeSimulationResult` — Local-only calculation result for a user-chosen subset of courses.
  <sub>class · application/grade_simulator.dart:171</sub>
    - `const GradeSimulationResult({ required this.includedCount, required this.excludedCount, required this.nonNumericCount, required this.totalCredits, required this.weightedAverage, required this.buaaGpa, });`  <sub>:172</sub>
- `double buaaCourseGpa(double score) {…}` — Standard BUAA 4.0 GPA curve for numeric percentage scores.
  <sub>function · application/grade_simulator.dart:190</sub>
- `GradeSimulationResult simulateSelectedGrades( List<GradeCourse> courses, Set<String> selectedIds, ) {…}`
  <sub>function · application/grade_simulator.dart:197</sub>
- `String formatGradeSimulationSummary( GradeSimulationResult result, { required String termName, required String presetName, }) {…}`
  <sub>function · application/grade_simulator.dart:235</sub>

## application/graduate.dart

- `class GraduateRow` — Presentation values projected by Rust; no upstream fields or status inference.
  <sub>class · application/graduate.dart:4</sub>
    - `const GraduateRow({ required this.title, required this.detail, required this.isCourse, this.completed, this.credit, this.semester, });`  <sub>:5</sub>
- `class GraduateProgress` — Credit requirement projection (camelCase). Absent values stay null;
  <sub>class · application/graduate.dart:23</sub>
    - `const GraduateProgress({this.requiredCredits, this.earned, this.pending});`  <sub>:24</sub>
    - `double? get earnedRatio {…}` — Recognized share of the requirement. Null while either side is unknown:  <sub>:30</sub>
    - `double get pendingRatio {…}` — Pending share of the requirement. Pending credits are never counted as  <sub>:39</sub>
    - `num? get remaining {…}` — Credits still missing; null while either side is unknown.  <sub>:47</sub>
- `class GraduateSection`
  <sub>class · application/graduate.dart:55</sub>
    - `const GraduateSection({ required this.title, required this.rows, this.progress, });`  <sub>:56</sub>
- `class GraduateCourseEntry`
  <sub>class · application/graduate.dart:67</sub>
    - `const GraduateCourseEntry(this.section, this.row);`  <sub>:68</sub>
- `enum GraduateCourseFilter`
  <sub>enum · application/graduate.dart:73</sub>
    - `const GraduateCourseFilter(this.label);`  <sub>:79</sub>
    - `bool accepts(GraduateRow row) => …`  <sub>:82</sub>
- `enum GraduateView { credits, courses, profile }` — The three lenses on the graduate page.
  <sub>enum · application/graduate.dart:91</sub>
- `class GraduateReport` — Full report envelope: sections plus the school's own notice line.
  <sub>class · application/graduate.dart:94</sub>
    - `const GraduateReport({required this.sections, this.notice});`  <sub>:95</sub>
- `class GraduateRead`
  <sub>class · application/graduate.dart:101</sub>
    - `const GraduateRead({this.data, this.failure});`  <sub>:102</sub>

## application/graduate_credit_map.dart

- `abstract interface class GraduateCreditMapGateway`
  <sub>class · application/graduate_credit_map.dart:6</sub>
    - `Future<GraduateCreditMapRead> graduateCreditMap({bool forceRefresh = false});`  <sub>:7</sub>
- `class GraduateCreditMapRead`
  <sub>class · application/graduate_credit_map.dart:10</sub>
    - `const GraduateCreditMapRead({this.data, this.issue, this.stale = false});`  <sub>:11</sub>
- `enum GraduateCreditIssueKind`
  <sub>enum · application/graduate_credit_map.dart:17</sub>
- `class GraduateCreditReadIssue` — Classification must be backed by the actual read result, never by missing
  <sub>class · application/graduate_credit_map.dart:29</sub>
    - `const GraduateCreditReadIssue(this.kind);`  <sub>:30</sub>
    - `static GraduateCreditReadIssue? fromFailure(FailureCode? code) => …`  <sub>:33</sub>
    - `String get message => …`  <sub>:58</sub>
- `enum GraduateCreditState { unknown, noMinimum, incomplete, requirementMet }`
  <sub>enum · application/graduate_credit_map.dart:69</sub>
- `class GraduateCreditMetrics`
  <sub>class · application/graduate_credit_map.dart:71</sub>
    - `const GraduateCreditMetrics({ required this.state, this.requiredCredits, this.earned, this.pending, this.remaining, this.ratio, });`  <sub>:72</sub>
    - `String get stateLabel => …`  <sub>:83</sub>
- `class GraduateCreditRow`
  <sub>class · application/graduate_credit_map.dart:91</sub>
    - `const GraduateCreditRow({ required this.title, required this.detail, required this.isCourse, this.completed, this.credit, this.semester, });`  <sub>:92</sub>
- `class GraduateCreditNode`
  <sub>class · application/graduate_credit_map.dart:107</sub>
- `class GraduateCreditMap`
  <sub>class · application/graduate_credit_map.dart:120</sub>
    - `bool get isEmpty => …`  <sub>:129</sub>

## application/homework_files.dart

- `abstract interface class HomeworkFilesGateway` — Business-only capability, independent from school endpoints and AcademicGateway.
  <sub>class · application/homework_files.dart:7</sub>
    - `Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId);`  <sub>:8</sub>
    - `Future<List<HomeworkPendingSubmission>> pendingHomeworkSubmissions({ String? assignmentId, });`  <sub>:9</sub>
    - `Future<List<HomeworkCapabilityEvidence>> homeworkCapabilities( String assignmentId, );`  <sub>:12</sub>
    - `Future<HomeworkFileReceipt> uploadHomeworkFile( String assignmentId, String name, Uint8List bytes, );`  <sub>:15</sub>
    - `Future<MutationResponse> submitHomeworkFile(String handle);`  <sub>:20</sub>
    - `Future<MutationResponse> reconcileHomeworkFile(String handle);`  <sub>:21</sub>
    - `Future<HomeworkFileDownload> downloadHomeworkFile( String assignmentId, String attachmentId, );`  <sub>:22</sub>
- `class HomeworkPendingSubmission` — Only opaque ownership-bound recovery metadata, never file bytes or names.
  <sub>class · application/homework_files.dart:29</sub>
    - `const HomeworkPendingSubmission( this.handle, this.assignmentId, { this.fileName, this.size, });`  <sub>:30</sub>
- `class HomeworkCapabilityEvidence`
  <sub>class · application/homework_files.dart:48</sub>
    - `const HomeworkCapabilityEvidence({ required this.capability, required this.state, required this.reason, required this.evidence, });`  <sub>:49</sub>
- `class HomeworkFileAttachment`
  <sub>class · application/homework_files.dart:65</sub>
    - `const HomeworkFileAttachment(this.id, this.name, this.kind);`  <sub>:66</sub>
- `class HomeworkFileWorkspace`
  <sub>class · application/homework_files.dart:70</sub>
    - `const HomeworkFileWorkspace({ required this.assignmentId, required this.methods, required this.extensions, required this.attachments, required this.canSubmit, required this.limitBytes, this.limit, this.count, this.blockedReason, this.returned = false, this.text, this.feedback, });`  <sub>:71</sub>
- `class HomeworkFileReceipt`
  <sub>class · application/homework_files.dart:121</sub>
    - `const HomeworkFileReceipt(this.handle, this.name, this.size);`  <sub>:122</sub>
- `class HomeworkFileDownload`
  <sub>class · application/homework_files.dart:127</sub>
    - `const HomeworkFileDownload(this.name, this.bytes);`  <sub>:128</sub>
- `abstract interface class BufferedHomeworkFilesGateway` — Optional native path for large uploads. Byte-only gateways remain supported.
  <sub>class · application/homework_files.dart:134</sub>
    - `Future<HomeworkFileReceipt> uploadHomeworkFilePayload( String assignmentId, String name, UploadPayload payload, );`  <sub>:136</sub>

## application/learning.dart

- `abstract interface class LearningCourseGateway` — Separate, read-only capabilities: implementing one never grants writes.
  <sub>class · application/learning.dart:5</sub>
    - `Future<LearningRead<List<LearningCourse>>> learningCourses({ bool forceRefresh = false, });`  <sub>:6</sub>
- `abstract interface class CourseAnnouncementGateway`
  <sub>class · application/learning.dart:11</sub>
    - `Future<LearningRead<List<CourseAnnouncement>>> courseAnnouncements( String course, { bool forceRefresh = false, });`  <sub>:12</sub>
    - `Future<CourseAnnouncementDetail> courseAnnouncementDetail( String course, String id, );`  <sub>:16</sub>
    - `Future<LearningDownload> courseAnnouncementAttachment( String course, String id, String file, );`  <sub>:20</sub>
- `abstract interface class CourseResourceGateway`
  <sub>class · application/learning.dart:27</sub>
    - `Future<LearningRead<CourseResourcePage>> courseResources( String course, { String? folder, int page = 1, bool forceRefresh = false, });`  <sub>:28</sub>
    - `Future<LearningDownload> courseResourceDownload( String course, String id, { String? folder, int page = 1, });`  <sub>:34</sub>
- `abstract interface class CourseAssessmentGateway`
  <sub>class · application/learning.dart:42</sub>
    - `Future<LearningRead<List<CourseAssessment>>> courseAssessments( String course, { bool forceRefresh = false, });`  <sub>:43</sub>
- `class LearningRead<T>` — An old successful value and a refresh failure must travel together.
  <sub>class · application/learning.dart:50</sub>
    - `const LearningRead(this.data, {this.stale = false, this.failure});`  <sub>:51</sub>

## application/learning_context.dart

- `abstract interface class CourseLearningContextGateway` — Explicit, server-validated navigation contexts. No school URLs or tokens.
  <sub>class · application/learning_context.dart:5</sub>
    - `Future<LearningRead<List<LearningColumn>>> learningColumns( String course, { bool forceRefresh = false, });`  <sub>:6</sub>
    - `Future<LearningCapabilities> learningCapabilities(String course);`  <sub>:10</sub>
    - `Future<LearningRead<List<CourseAnnouncement>>> courseAnnouncementsIn( String course, String column, { bool forceRefresh = false, });`  <sub>:11</sub>
    - `Future<CourseAnnouncementDetail> courseAnnouncementDetailIn( String course, String column, String id, );`  <sub>:16</sub>
    - `Future<LearningDownload> courseAnnouncementAttachmentIn( String course, String column, String id, String file, );`  <sub>:21</sub>
    - `Future<LearningRead<List<CourseAssessment>>> courseAssessmentsIn( String course, String column, { bool forceRefresh = false, });`  <sub>:27</sub>
    - `Future<LearningRead<CourseResourcePage>> courseResourcesAt( String course, { List<String> path = const [], int page = 1, bool forceRefresh = false, });`  <sub>:32</sub>
    - `Future<LearningDownload> courseResourceDownloadAt( String course, String id, { List<String> path = const [], int page = 1, });`  <sub>:38</sub>
- `class LearningColumn`
  <sub>class · application/learning_context.dart:46</sub>
    - `const LearningColumn({ required this.id, required this.name, required this.kind, });`  <sub>:47</sub>
- `class LearningCapabilities` — Observations of this session, never an instruction to probe an endpoint.
  <sub>class · application/learning_context.dart:56</sub>
    - `const LearningCapabilities({ this.columns = 'unknown', this.announcements = 'unknown', this.resources = 'unknown', this.assessments = 'unknown', this.resourceDownload = 'unknown', this.announcementDownload = 'unknown', });`  <sub>:57</sub>

## application/learning_file_actions.dart

- `typedef LearningFileSaver = Future<LearningSavedFile?> Function(` — User-initiated local save; implementors must recheck current after selection
  <sub>typedef · application/learning_file_actions.dart:5</sub>
- `class LearningSavedFile`
  <sub>class · application/learning_file_actions.dart:10</sub>
    - `const LearningSavedFile({required this.open});`  <sub>:11</sub>
    - `final Future<void> Function() open;`  <sub>:12</sub>

## application/learning_models.dart

- `class LearningCourse` — Business values only. School fields and authentication stay in Rust.
  <sub>class · application/learning_models.dart:4</sub>
    - `const LearningCourse({ required this.id, required this.name, required this.sourceUrl, this.teacher, this.term, });`  <sub>:5</sub>
- `class CourseAnnouncement`
  <sub>class · application/learning_models.dart:16</sub>
    - `const CourseAnnouncement(this.id, this.title, this.publishedAt);`  <sub>:17</sub>
- `class LearningAttachment`
  <sub>class · application/learning_models.dart:22</sub>
    - `const LearningAttachment(this.id, this.name);`  <sub>:23</sub>
- `class CourseAnnouncementDetail`
  <sub>class · application/learning_models.dart:27</sub>
- `class CourseResource`
  <sub>class · application/learning_models.dart:39</sub>
    - `const CourseResource({ required this.id, required this.name, required this.folder, required this.downloadable, this.updatedAt, this.extension, });`  <sub>:40</sub>
- `class CourseResourcePage`
  <sub>class · application/learning_models.dart:53</sub>
- `class CourseAssessment`
  <sub>class · application/learning_models.dart:61</sub>
    - `const CourseAssessment({ required this.id, required this.title, required this.sourceUrl, this.startsAt, this.dueAt, this.score, });`  <sub>:62</sub>
- `class LearningDownload`
  <sub>class · application/learning_models.dart:74</sub>

## application/learning_ports.dart

- `class LearningPorts` — The learning ports a service offers, resolved once.
  <sub>class · application/learning_ports.dart:11</sub>
    - `const LearningPorts({ this.context, this.announcements, this.resources, this.assessments, this.courses, });`  <sub>:12</sub>

## application/library_books.dart

- `class BookHit`
  <sub>class · application/library_books.dart:5</sub>
    - `const BookHit({ required this.bibId, required this.title, required this.author, required this.publisher, required this.year, required this.callno, required this.isbn, this.itemsAvailable, this.itemCount, });`  <sub>:6</sub>
    - `String get displayTitle => …`  <sub>:23</sub>
    - `String get factLine => …`  <sub>:25</sub>
- `class BookPage`
  <sub>class · application/library_books.dart:29</sub>
    - `const BookPage({ required this.page, required this.pageSize, required this.total, required this.items, required this.hasMore, this.actualTotal, });`  <sub>:30</sub>
- `class BookPageRead`
  <sub>class · application/library_books.dart:45</sub>
    - `const BookPageRead({this.data, this.failure});`  <sub>:46</sub>

## application/library_holdings.dart

- `class BookHolding` — One physical copy. Status stays the school's own text; it is never turned
  <sub>class · application/library_holdings.dart:5</sub>
    - `const BookHolding({ required this.callNo, required this.barCode, required this.library, required this.location, required this.status, });`  <sub>:6</sub>
    - `String get place => …`  <sub>:16</sub>
- `class BookHoldingsRead`
  <sub>class · application/library_holdings.dart:20</sub>
    - `const BookHoldingsRead({this.data, this.failure});`  <sub>:21</sub>

## application/library_loans.dart

- `class LibraryLoan` — Private on-demand reads. Implementations must not persist reader records.
  <sub>class · application/library_loans.dart:4</sub>
    - `const LibraryLoan({ required this.id, this.title, this.author, this.callNumber, this.borrowedAt, this.dueAt, });`  <sub>:5</sub>
- `class LibraryLoanPage`
  <sub>class · application/library_loans.dart:17</sub>
    - `const LibraryLoanPage({ required this.items, required this.page, required this.total, required this.hasMore, });`  <sub>:18</sub>
- `class LibraryLoansRead`
  <sub>class · application/library_loans.dart:29</sub>
    - `const LibraryLoansRead({this.data, this.failure});`  <sub>:30</sub>
- `abstract interface class LibraryLoansOfficialGateway`
  <sub>class · application/library_loans.dart:35</sub>
    - `String libraryLoansPortalUrl();`  <sub>:36</sub>
- `abstract interface class LibraryLoansGateway`
  <sub>class · application/library_loans.dart:39</sub>
    - `Future<LibraryLoansRead> libraryLoans({int page = 1});`  <sub>:40</sub>

## application/library_stats.dart

- `class CountPair`
  <sub>class · application/library_stats.dart:5</sub>
    - `const CountPair({required this.available, required this.total});`  <sub>:6</sub>
- `class ReadingRoom`
  <sub>class · application/library_stats.dart:10</sub>
    - `const ReadingRoom({required this.name, required this.people});`  <sub>:11</sub>
- `class LibraryCampusStats`
  <sub>class · application/library_stats.dart:16</sub>
    - `const LibraryCampusStats({ required this.id, required this.name, required this.people, required this.readingRooms, this.seats, this.studyRooms, this.lockers, });`  <sub>:17</sub>
- `class LibraryStatsSnapshot`
  <sub>class · application/library_stats.dart:35</sub>
    - `const LibraryStatsSnapshot({ required this.campuses, required this.fetchedAt, required this.fromCache, });`  <sub>:36</sub>
- `class LibraryStatsRead`
  <sub>class · application/library_stats.dart:49</sub>
    - `const LibraryStatsRead({this.data, this.failure});`  <sub>:50</sub>
- `abstract interface class LibraryStatsGateway implements MirrorEnvironment` — Minimal anonymous statistics port used by maintenance connectivity checks.
  <sub>class · application/library_stats.dart:56</sub>
    - `Future<LibraryStatsRead> libraryStats({bool forceRefresh = false});`  <sub>:57</sub>

## application/local_feature_store.dart

- `abstract interface class LocalFeatureStore` — Account-isolated local JSON storage port for client-only preferences,
  <sub>class · application/local_feature_store.dart:4</sub>
    - `Future<String?> read(String account, String namespace);`  <sub>:5</sub>
    - `Future<void> write(String account, String namespace, String content);`  <sub>:7</sub>
    - `Future<void> delete(String account, String namespace);`  <sub>:9</sub>
- `class MemoryLocalFeatureStore implements LocalFeatureStore` — Pure in-memory [LocalFeatureStore] for tests and offline demo sessions.
  <sub>class · application/local_feature_store.dart:13</sub>
    - `Future<String?> read(String account, String namespace) async => …`  <sub>:19</sub>
    - `Future<void> write(String account, String namespace, String content) async {…}`  <sub>:23</sub>
    - `Future<void> delete(String account, String namespace) async {…}`  <sub>:28</sub>

## application/local_tasks.dart

- `class LocalTaskRecord` — Device-local personal task. Completion never changes a school assignment.
  <sub>class · application/local_tasks.dart:6</sub>
    - `const LocalTaskRecord({ required this.id, required this.title, required this.due, required this.completed, this.sourceAssignmentId, });`  <sub>:7</sub>
- `bool isLocalTaskDue(String value) {…}`
  <sub>function · application/local_tasks.dart:24</sub>
- `String localTaskDueFromHomework(String? value) {…}` — School wall-clock timestamps have no offset; explicitly use Beijing time.
  <sub>function · application/local_tasks.dart:39</sub>
- `String localTaskDueInput(String due) {…}` — Editable Beijing wall time. The editor keeps the original string when
  <sub>function · application/local_tasks.dart:53</sub>
- `String localTaskDueLabel(String due) {…}`
  <sub>function · application/local_tasks.dart:62</sub>
- `class LocalTasksRead`
  <sub>class · application/local_tasks.dart:69</sub>
    - `const LocalTasksRead({this.data, this.failure});`  <sub>:70</sub>
- `abstract interface class LocalTaskGateway implements MirrorEnvironment`
  <sub>class · application/local_tasks.dart:75</sub>
    - `Future<LocalTasksRead> editTasks({ required String root, required String action, String? id, String? title, String? due, bool? completed, });`  <sub>:76</sub>
- `Future<List<LocalTaskRecord>> editLocalTasks( LocalTaskGateway service, { required String root, required String action, String? id, String? title, String? due, bool? completed, }) async {…}` — The only JSON decoding path shared by Today, Tasks and homework linking.
  <sub>function · application/local_tasks.dart:87</sub>

## application/maintenance.dart

- `class InstalledVersion` — The update and self-check capability the settings pages use.
  <sub>class · application/maintenance.dart:7</sub>
    - `const InstalledVersion(this.version, this.build);`  <sub>:8</sub>
    - `String get label => …`  <sub>:10</sub>
- `enum UpdateTarget`
  <sub>enum · application/maintenance.dart:13</sub>
    - `const UpdateTarget(this.label, this.suffix);`  <sub>:19</sub>
    - `String get extension => …`  <sub>:21</sub>
    - `String get prefix => …`  <sub>:22</sub>
- `abstract interface class UpdatePolicy`
  <sub>class · application/maintenance.dart:25</sub>
    - `Future<bool> verify(UpdateArtifact asset);`  <sub>:26</sub>
    - `Future<int?> resume( int size, int offset, int status, int length, String? range, );`  <sub>:27</sub>
- `class UpdateArtifact`
  <sub>class · application/maintenance.dart:36</sub>
    - `const UpdateArtifact({ required this.version, required this.name, required this.policy, required this.signature, this.target = UpdateTarget.android, required this.url, required this.apiUrl, required this.size, required this.sha256, });`  <sub>:37</sub>
    - `String get signedMessage => …`  <sub>:53</sub>
    - `bool get isValid => …`  <sub>:54</sub>
- `class UpdateResult`
  <sub>class · application/maintenance.dart:68</sub>
    - `const UpdateResult({ required this.latest, this.target = UpdateTarget.android, this.signatureRejected = false, required this.available, required this.packageAvailable, this.pageUrl, this.notes, this.download, });`  <sub>:69</sub>
    - `String get headline => …`  <sub>:83</sub>
- `abstract interface class StartupUpdateSchedule`
  <sub>class · application/maintenance.dart:92</sub>
    - `Future<bool> due(String version);`  <sub>:93</sub>
    - `Future<void> record(String version);`  <sub>:94</sub>
- `abstract interface class MaintenanceService`
  <sub>class · application/maintenance.dart:97</sub>
    - `Future<bool> checkPublicService(LibraryStatsGateway service);` — Network check is deliberately separate from the local checks. A cached  <sub>:103</sub>
    - `Future<InstalledVersion> version();`  <sub>:104</sub>
    - `Future<UpdateResult> checkUpdate(String current);`  <sub>:105</sub>
    - `Future<bool> openReleases(String? page);`  <sub>:106</sub>
    - `Future<bool> checkBridge();`  <sub>:107</sub>
    - `Future<bool> checkStorage();`  <sub>:108</sub>
    - `Future<bool> checkVault();`  <sub>:109</sub>

## application/mirror_service.dart

- `abstract interface class MirrorService` — Page-facing capabilities. Tests and alternative adapters need no native runtime.
  <sub>class · application/mirror_service.dart:25</sub>
- `abstract interface class VerifiedRouteGateway`
  <sub>class · application/mirror_service.dart:36</sub>
    - `Future<RouteChoice?> lastVerifiedRoute();`  <sub>:37</sub>
    - `Future<FailureCode?> switchVerifiedRoute(RouteChoice route);`  <sub>:38</sub>
- `abstract interface class CareerEventsGateway implements MirrorEnvironment` — Public career-calendar reads; no login and no background refresh.
  <sub>class · application/mirror_service.dart:42</sub>
    - `Future<CareerEventsRead> careerEvents({ required String month, bool forceRefresh = false, });`  <sub>:43</sub>
- `abstract interface class SessionGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:49</sub>
    - `Future<SessionResponse> restoreSession();`  <sub>:50</sub>
    - `Future<SessionResponse> login({ required String account, required String password, String? captcha, required bool remember, });`  <sub>:52</sub>
    - `Future<SessionResponse> signOut();`  <sub>:59</sub>
    - `Future<SessionResponse> setRoute(RouteChoice route);`  <sub>:61</sub>
    - `Future<bool> clearCache();`  <sub>:63</sub>
    - `Future<bool> verifyBridgeContract();`  <sub>:65</sub>
- `abstract interface class AcademicGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:68</sub>
    - `Future<QueryDates> dates(String instant);`  <sub>:69</sub>
    - `Future<ClassroomResponse> classrooms(DemoScope scope, ClassroomQuery query);`  <sub>:71</sub>
    - `Future<RuleExamples> rules();`  <sub>:73</sub>
    - `Future<ScheduleResponse> schedule({ String? termId, int? week, bool forceRefresh = false, });`  <sub>:75</sub>
    - `Future<GradeTermsResponse> gradeTerms();`  <sub>:81</sub>
    - `Future<GradeResponse> grades({String? termCode, bool forceRefresh = false});`  <sub>:83</sub>
    - `Future<TodayResponse> today({bool forceRefresh = false});`  <sub>:85</sub>
    - `Future<HomeworkResponse> homework({bool forceRefresh = false});`  <sub>:87</sub>
    - `Future<HomeworkDetailResponse> homeworkDetail( String assignmentId, { bool forceRefresh = false, });`  <sub>:89</sub>
- `abstract interface class CheckInGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:95</sub>
    - `Future<CheckInResponse> checkin({bool forceRefresh = false});`  <sub>:96</sub>
    - `Future<CheckInResponse> checkinOnDate( String date, { bool forceRefresh = false, });`  <sub>:98</sub>
    - `Future<CheckInQrResponse> prepareCheckinQr( String courseId, { bool revalidateCourse = true, int offsetMs = 0, });`  <sub>:103</sub>
    - `Future<CheckinProgressRead> checkinProgress();`  <sub>:109</sub>
- `abstract interface class LibrarySeatingGateway implements LibraryStatsGateway`
  <sub>class · application/mirror_service.dart:112</sub>
    - `Future<MutationResponse> reserveLibrarySeat({ required String areaId, required String seatId, required LibrarySlot slot, });`  <sub>:113</sub>
    - `Future<MutationResponse> performLibraryAction( String bookingId, String action, );`  <sub>:119</sub>
    - `Future<LibraryVenuesResponse> libraryVenues({bool forceRefresh = false});`  <sub>:124</sub>
    - `Future<LibraryAreasResponse> libraryAreas(String libraryId);`  <sub>:126</sub>
    - `Future<LibrarySlotsResponse> librarySlots(String areaId);`  <sub>:128</sub>
    - `Future<LibrarySeatsResponse> librarySeats({ required String areaId, required LibrarySlot slot, });`  <sub>:130</sub>
    - `Future<LibraryBookingsResponse> libraryBookings({bool forceRefresh = false});`  <sub>:135</sub>
    - `Future<LibraryHistoryResponse> libraryHistory( int page, { bool forceRefresh = false, });`  <sub>:137</sub>
    - `Future<LibraryQrResolutionResponse> resolveLibraryQr(String raw);`  <sub>:142</sub>
- `abstract interface class LibraryCatalogGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:145</sub>
    - `Future<BookPageRead> libraryBooks({ required String query, required int page, String sort, bool descending, });` — Public OPAC search. Anonymous and read-only; never personal records.  <sub>:148</sub>
    - `Future<BookHoldingsRead> libraryHoldings(String bibId);` — Public holdings for one bib id; the school's nested JSON stays in Rust.  <sub>:156</sub>
- `abstract interface class LibraryGateway`
  <sub>class · application/mirror_service.dart:159</sub>
- `abstract interface class BykcGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:162</sub>
    - `Future<BykcPartRead> bykcPart(BykcPart part, {bool forceRefresh = false});`  <sub>:163</sub>
- `abstract interface class GraduateGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:166</sub>
    - `Future<GraduateRead> graduatePart({ required bool report, required bool forceRefresh, });`  <sub>:167</sub>
- `abstract interface class AcademicPortalGateway`
  <sub>class · application/mirror_service.dart:173</sub>
- `abstract interface class NoticeGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:176</sub>
    - `Future<NoticesRead> notices({bool forceRefresh = false});`  <sub>:177</sub>
- `abstract interface class CgyyGateway implements MirrorEnvironment`
  <sub>class · application/mirror_service.dart:180</sub>
    - `Future<CgyyLoadRead> cgyy({ required String kind, required int siteId, required String date, required bool forceRefresh, });`  <sub>:181</sub>
- `abstract interface class CampusGateway`
  <sub>class · application/mirror_service.dart:189</sub>
- `abstract interface class CgyyBookingGateway` — Separate capability: read-only adapters never gain writes implicitly.
  <sub>class · application/mirror_service.dart:193</sub>
    - `Future<CgyyActionResult> executeCgyy(CgyyCommand command);`  <sub>:194</sub>
- `enum BykcPart { catalog, chosen, statistics }`
  <sub>enum · application/mirror_service.dart:197</sub>

## application/network_account.dart

- `class PortalMetric`
  <sub>class · application/network_account.dart:3</sub>
    - `const PortalMetric({required this.value, this.unit});`  <sub>:4</sub>
    - `String get displayText => …`  <sub>:9</sub>
- `class NetworkTrafficProduct`
  <sub>class · application/network_account.dart:13</sub>
    - `const NetworkTrafficProduct({ this.productName, required this.usedText, required this.freeRemainingText, required this.paidRemainingText, required this.packageCount, });`  <sub>:14</sub>
- `class NetworkAccountReport`
  <sub>class · application/network_account.dart:29</sub>
    - `const NetworkAccountReport({ this.netFeeMinor, this.netFeeFailure, this.unreturnedBooks, this.unreadMail, this.cloudDriveFree, this.portalFailure, required this.trafficProducts, this.trafficFailure, required this.fetchedAt, });`  <sub>:30</sub>
- `class NetworkAccountRead`
  <sub>class · application/network_account.dart:53</sub>
    - `const NetworkAccountRead({this.data, this.failure});`  <sub>:54</sub>
- `abstract interface class NetworkAccountGateway`
  <sub>class · application/network_account.dart:60</sub>
    - `Future<NetworkAccountRead> loadNetworkAccount();`  <sub>:61</sub>

## application/notice_feed.dart

- `extension NoticeHighlight on Notice`
  <sub>extension · application/notice_feed.dart:13</sub>
    - `bool get highlighted => …`  <sub>:14</sub>
- `class NoticeFeed extends SafeChangeNotifier` — One independently retryable snapshot per source. A slow board never
  <sub>class · application/notice_feed.dart:19</sub>
    - `final sections = <NoticeBoard, RefreshSection<List<Notice>>> {…}`  <sub>:29</sub>
    - `bool get busy => …`  <sub>:30</sub>
    - `bool get hasSnapshot => …`  <sub>:31</sub>
    - `List<NoticeBoard> get failed => …`  <sub>:32</sub>
    - `List<Notice> get items {…}`  <sub>:34</sub>
    - `Future<void> load({bool force = false, Iterable<NoticeBoard>? only}) async {…}`  <sub>:45</sub>
    - `void dispose() {…}`  <sub>:82</sub>

## application/notices.dart

- `class Notice` — One public notice from a school bulletin board. The publish date is never a
  <sub>class · application/notices.dart:5</sub>
    - `const Notice({ this.board = NoticeBoard.news, required this.title, required this.summary, required this.publishedAt, required this.url, });`  <sub>:6</sub>
- `class NoticesRead`
  <sub>class · application/notices.dart:18</sub>
    - `const NoticesRead({this.data, this.failure});`  <sub>:19</sub>
- `enum NoticeBoard`
  <sub>enum · application/notices.dart:24</sub>
    - `const NoticeBoard(this.label);`  <sub>:31</sub>
- `abstract interface class DepartmentNoticesGateway`
  <sub>class · application/notices.dart:35</sub>
    - `Future<NoticesRead> departmentNotices( NoticeBoard board, { bool forceRefresh = false, });`  <sub>:36</sub>

## application/pending_deletes.dart

- `class PendingDeletes` — Scope reservations to the account and module, including across service
  <sub>class · application/pending_deletes.dart:7</sub>
    - `static PendingDeletes forGateway(Object? gateway, DeleteModule module) {…}`  <sub>:13</sub>
    - `int get revision => …`  <sub>:38</sub>
    - `bool blocked(String id) {…}`  <sub>:40</sub>
    - `Future<void> confirmVisible( Iterable<String> ids, { required int startedAt, required bool Function() isCurrent, }) => …`  <sub>:69</sub>
    - `Future<MutationResponse> submit( String id, Future<MutationResponse> Function() action, { required bool Function() isCurrent, }) async {…}`  <sub>:91</sub>

## application/platform_actions.dart

- `class PlatformActions` — The platform actions the presentation layer needs.
  <sub>class · application/platform_actions.dart:14</sub>
    - `const PlatformActions({ this.learningFileSaver, this.homeworkFilePicker, this.cloudPrintFilesPicker, this.multiFilesPicker, this.homeworkFileSave, this.bhpanFileSave, this.checkinQrSaver, this.galleryImageSaver, this.checkinQrHelper, this.maintenance, this.networkStatus, this.openWifiSettings, this.localFeatureStore, this.qrScanner, });`  <sub>:15</sub>
    - `final Future<String> Function()? networkStatus;` — Checks Android network capability (e.g. `captivePortal`, `offline`, `validated`).  <sub>:64</sub>
    - `final Future<bool> Function()? openWifiSettings;` — Opens system Wi-Fi settings so the user can complete campus portal login.  <sub>:67</sub>

## application/qr_scanner.dart

- `enum QrScanMode { library, isbn }` — Camera barcode/QR scanning mode requested by a feature page.
  <sub>enum · application/qr_scanner.dart:4</sub>
- `typedef QrScanner = Future<String?> Function(` — Platform-bound QR/barcode prompt port; null on platforms without camera UI.
  <sub>typedef · application/qr_scanner.dart:7</sub>

## application/query_snapshots.dart

- `class LearningSnapshotStatus`
  <sub>class · application/query_snapshots.dart:1</sub>
    - `const LearningSnapshotStatus({ required this.supported, this.enabled = false, this.message, });`  <sub>:2</sub>
- `abstract interface class LearningSnapshotGateway`
  <sub>class · application/query_snapshots.dart:11</sub>
    - `Future<LearningSnapshotStatus> learningSnapshotStatus();`  <sub>:12</sub>
    - `Future<LearningSnapshotStatus> setLearningSnapshotsEnabled(bool enabled);` — User must explicitly confirm saving private learning metadata first.  <sub>:15</sub>

## application/read_deadline.dart

- `class ReadDeadline<T>` — Bounds a presentation read without cancelling or replaying its native call.
  <sub>class · application/read_deadline.dart:6</sub>
    - `Future<T> get result => …`  <sub>:27</sub>
    - `void discard() => …` — Releases an obsolete caller. The underlying native read still runs.  <sub>:36</sub>
    - `void stopTimer() => …` — Keep waiting for an already submitted write's ordered readback after its  <sub>:40</sub>

## application/refresh_section.dart

- `class SectionResult<T>` — A presentation result, including a usable stale value when refresh failed.
  <sub>class · application/refresh_section.dart:9</sub>
    - `const SectionResult({this.value, this.error, this.failure});`  <sub>:10</sub>
- `class RefreshSection<T> extends SafeChangeNotifier` — Independent section refreshes preserve content and join overlapping reads.
  <sub>class · application/refresh_section.dart:22</sub>
    - `bool loading = false;`  <sub>:38</sub>
    - `void invalidate() {…}` — Drops every in-flight read at its next await: call when the account or  <sub>:47</sub>
    - `Future<void> refresh( Future<SectionResult<T>> Function() read, { required String fallbackError, bool force = false, }) {…}` — A plain refresh joins the in-flight read. A forced refresh is never  <sub>:57</sub>
    - `void dispose() {…}`  <sub>:154</sub>

## application/reminder_planning.dart

- `class ReminderPlan` — One scheduled reminder. The domain decides when a reminder is due; this
  <sub>class · application/reminder_planning.dart:6</sub>
    - `const ReminderPlan({ required this.key, required this.group, required this.at, required this.expires, });`  <sub>:7</sub>
- `abstract interface class ReminderPlanningGateway` — Typed, local-only business capability. No school payload or platform API.
  <sub>class · application/reminder_planning.dart:18</sub>
    - `Future<ExtendedReminderPlans> planReminders({ required List<CourseReminderSeed> courses, required List<TaskReminderSeed> tasks, required int nowMillis, });`  <sub>:19</sub>
    - `ExtendedReminderPlans planCheckinHomeworkReminders({ required List<CheckInReminderSeed> checkin, required List<HomeworkReminderSeed> homework, required int nowMillis, });` — Plans the check-in and assignment reminders. The rule lives in the  <sub>:28</sub>
- `class CourseReminderSeed`
  <sub>class · application/reminder_planning.dart:35</sub>
    - `const CourseReminderSeed({ required this.id, required this.weekStart, required this.day, required this.startsAt, required this.endsAt, });`  <sub>:36</sub>
- `class TaskReminderSeed`
  <sub>class · application/reminder_planning.dart:47</sub>
    - `const TaskReminderSeed({ required this.id, required this.due, required this.completed, });`  <sub>:48</sub>
- `class ExtendedReminderPlans`
  <sub>class · application/reminder_planning.dart:57</sub>
- `List<CourseReminderSeed> courseReminderSeeds(ScheduleResponse data) {…}`
  <sub>function · application/reminder_planning.dart:68</sub>
- `List<TaskReminderSeed> taskReminderSeeds(Iterable<LocalTaskRecord> data) => …`
  <sub>function · application/reminder_planning.dart:84</sub>
- `List<CheckInReminderSeed> checkinReminderSeeds( String date, Iterable<CheckInCourse> courses, ) => …` — The check-in sessions of one queried day. The domain decides which of them
  <sub>function · application/reminder_planning.dart:91</sub>
- `List<HomeworkReminderSeed> homeworkReminderSeeds( Iterable<HomeworkItem> items, ) => …` — The assignments whose deadline may still be pending.
  <sub>function · application/reminder_planning.dart:109</sub>
- `class CheckInReminderSeed` — A check-in session that may still need a reminder.
  <sub>class · application/reminder_planning.dart:121</sub>
    - `const CheckInReminderSeed({ required this.id, required this.date, required this.beginsAt, required this.endsAt, required this.notSigned, required this.conflicting, required this.mergedRecordCount, this.signInAllowed, });`  <sub>:122</sub>
- `class HomeworkReminderSeed` — A school assignment that may still need a deadline reminder.
  <sub>class · application/reminder_planning.dart:146</sub>
    - `const HomeworkReminderSeed({ required this.id, required this.dueAt, required this.pending, });`  <sub>:147</sub>

## application/reminder_platform.dart

- `abstract interface class ReminderPlatform` — System notification scheduling, independent of the platform channel.
  <sub>class · application/reminder_platform.dart:2</sub>
    - `Future<void> replace(List<Map<String, Object>> plans);`  <sub>:3</sub>
- `abstract interface class ScopedReminderPlatform` — Atomically binds background discovery and partial plan updates to an owner.
  <sub>class · application/reminder_platform.dart:7</sub>
    - `Future<void> synchronize({ required String owner, required bool checkin, required bool homework, required Set<String> groups, required List<Map<String, Object>> plans, });`  <sub>:8</sub>
    - `Future<void> clearOwner(String owner);`  <sub>:15</sub>

## application/reminder_store.dart

- `abstract interface class ReminderStore` — Account-scoped persistence for reminder preferences and read receipts.
  <sub>class · application/reminder_store.dart:4</sub>
    - `Future<String?> read();`  <sub>:5</sub>
    - `Future<void> write(String data);`  <sub>:6</sub>

## application/safe_change_notifier.dart

- `abstract class SafeChangeNotifier extends ChangeNotifier` — A [ChangeNotifier] that tracks disposal so late async callbacks and
  <sub>class · application/safe_change_notifier.dart:5</sub>
    - `bool get isDisposed => …` — Whether [dispose] has already been called on this notifier.  <sub>:9</sub>
    - `void notifyListeners() {…}` — Notifies listeners only when this notifier has not been disposed.  <sub>:14</sub>
    - `void dispose() {…}`  <sub>:22</sub>

## application/saved_credential.dart

- `class SavedCredential` — Remembered account and password read back from the platform secure vault.
  <sub>class · application/saved_credential.dart:5</sub>
    - `const SavedCredential({required this.account, required this.password});`  <sub>:6</sub>
- `abstract interface class SavedCredentialGateway`
  <sub>class · application/saved_credential.dart:12</sub>
    - `Future<SavedCredential?> savedCredential();`  <sub>:13</sub>

## application/schedule_ics.dart

- `Uint8List buildScheduleIcsBytes( ScheduleResponse data, { Set<String>? includedCourseIds, List<ScheduleCourse>? overrideCourses, }) => …` — Exports the currently loaded week schedule (or a user-chosen subset) as a
  <sub>function · application/schedule_ics.dart:9</sub>
- `String scheduleIcsFileName(ScheduleResponse data) {…}`
  <sub>function · application/schedule_ics.dart:23</sub>
- `String buildScheduleIcs( ScheduleResponse data, { Set<String>? includedCourseIds, List<ScheduleCourse>? overrideCourses, }) {…}`
  <sub>function · application/schedule_ics.dart:29</sub>
- `Uint8List buildWakeUpScheduleBytes( ScheduleResponse data, { Set<String>? includedCourseIds, List<ScheduleCourse>? overrideCourses, }) => …` — Exports the loaded week (or selected subset) in WakeUp `.wakeup_schedule`
  <sub>function · application/schedule_ics.dart:84</sub>
- `String scheduleWakeUpFileName(ScheduleResponse data) {…}`
  <sub>function · application/schedule_ics.dart:98</sub>
- `String buildWakeUpScheduleJson( ScheduleResponse data, { Set<String>? includedCourseIds, List<ScheduleCourse>? overrideCourses, }) {…}`
  <sub>function · application/schedule_ics.dart:104</sub>

## application/school_rules.dart

- `abstract interface class SchoolRules` — The school rules the presentation layer needs. The domain owns them; a page
  <sub>class · application/school_rules.dart:8</sub>
    - `HomeworkDeadlineStatus homeworkDeadline(String? dueAt, DateTime now);` — Classify a school deadline against the Beijing wall clock.  <sub>:10</sub>
    - `bool checkinWindowOpen( String date, String beginsAt, String endsAt, DateTime now, );` — Whether a check-in session accepts a sign-in at `now`.  <sub>:13</sub>

## application/school_schedule_clock.dart

- `String formatClockHm((int, int) clock) => …`
  <sub>function · application/school_schedule_clock.dart:44</sub>
- `DateTime? parseIsoDateUtc(String? raw) {…}`
  <sub>function · application/school_schedule_clock.dart:54</sub>
- `String formatIsoDateUtc(DateTime date) => …`
  <sub>function · application/school_schedule_clock.dart:65</sub>
- `DateTime? parseBeijingDateTimeUtc(String? raw) {…}`
  <sub>function · application/school_schedule_clock.dart:70</sub>

## application/school_timestamp.dart

- `DateTime? parseSchoolTimestamp(String? value) {…}` — School wall-clock value for local validation and presentation.
  <sub>function · application/school_timestamp.dart:9</sub>

## application/serial_queue.dart

- `class SerialTaskQueue` — Serializes async operations so each step waits for the previous one to
  <sub>class · application/serial_queue.dart:5</sub>
- `class KeyedSerialTaskQueue` — Manages per-key [SerialTaskQueue] chains and evicts keys once their queue
  <sub>class · application/serial_queue.dart:28</sub>
    - `int get activeKeyCount => …` — Number of keys currently with pending or in-flight work.  <sub>:54</sub>

## application/service_capabilities.dart

- `class ServiceCapabilities` — Optional capabilities of the injected service, resolved once.
  <sub>class · application/service_capabilities.dart:24</sub>
    - `const ServiceCapabilities({ this.academic, this.gatewayVerification, this.verifiedRoute, this.savedCredential, this.careerEvents, this.campusActivities, this.courseAnnouncement, this.courseAssessment, this.courseLearningContext, this.courseResource, this.cgyyBooking, this.graduateCreditMap, this.learningCourse, this.learningSnapshots, this.libraryLoans, this.libraryLoansOfficial, this.cloudPrint, this.bhpan, this.campusCard, this.exercise, this.departmentNotices, this.financeIncome, this.networkAccount, this.teachingEvaluation, this.reminderPlanning, this.studentServiceLinks, });`  <sub>:25</sub>
    - `static ServiceCapabilities resolve(Object service) => …` — The composition root resolves every optional capability once per service  <sub>:91</sub>
    - `bool operator ==(Object other) => …`  <sub>:122</sub>
    - `int get hashCode => …`  <sub>:153</sub>

## application/service_health.dart

- `enum ServiceEndpointId`
  <sub>enum · application/service_health.dart:6</sub>
    - `const ServiceEndpointId(this.title, this.system, {this.isPublic = false});`  <sub>:32</sub>
- `enum EndpointHealthState`
  <sub>enum · application/service_health.dart:39</sub>
- `class EndpointHealthSnapshot`
  <sub>class · application/service_health.dart:49</sub>
    - `const EndpointHealthSnapshot({ required this.endpoint, this.state = EndpointHealthState.idle, this.latencyMs, this.failure, this.updatedAt, this.inFlight = 0, });`  <sub>:50</sub>
    - `bool get isHealthy => …`  <sub>:66</sub>
    - `bool get hasIssue => …`  <sub>:70</sub>
- `class ServiceHealthTracker extends SafeChangeNotifier` — Passive, privacy-preserving in-memory telemetry of upstream endpoint status.
  <sub>class · application/service_health.dart:80</sub>
    - `static final shared = ServiceHealthTracker();`  <sub>:84</sub>
    - `final DateTime Function() _clock;`  <sub>:86</sub>
    - `EndpointHealthSnapshot snapshotOf(ServiceEndpointId id) => …`  <sub>:93</sub>
    - `List<EndpointHealthSnapshot> get snapshots => …`  <sub>:96</sub>
    - `List<EndpointHealthSnapshot> get loadingSnapshots => …`  <sub>:100</sub>
    - `int get loadingCount => …`  <sub>:106</sub>
    - `int get healthyCount => …`  <sub>:108</sub>
    - `int get degradedCount => …`  <sub>:110</sub>
    - `bool get hasSessionExpired => …`  <sub>:112</sub>
    - `int get observedCount => …`  <sub>:115</sub>
    - `DateTime? get lastUpdatedAt {…}`  <sub>:119</sub>
    - `void clear() {…}`  <sub>:153</sub>

## application/session_memory_cache.dart

- `abstract interface class DiscardableCacheOwner` — Only reclaim projections that can be reconstructed without losing a draft.
  <sub>class · application/session_memory_cache.dart:11</sub>
    - `Future<void> releaseCachedData();`  <sub>:12</sub>
- `final class CgyyDraftSnapshot` — Memory-only CGYY booking form draft bound to one gateway session.
  <sub>class · application/session_memory_cache.dart:26</sub>
    - `const CgyyDraftSnapshot({ required this.phone, required this.theme, required this.count, required this.content, required this.joiners, });`  <sub>:27</sub>
- `final class SessionMemoryCache` — Process-local, memory-only session cache for secondary account views
  <sub>class · application/session_memory_cache.dart:48</sub>
    - `static final shared = SessionMemoryCache._();`  <sub>:51</sub>
    - `int get generation => …`  <sub>:55</sub>
    - `static const Duration ttl = Duration(minutes: 5);`  <sub>:57</sub>
    - `CampusCardBalanceResponse? readCampusCard(Object gateway) => …`  <sub>:65</sub>
    - `void writeCampusCard(Object gateway, CampusCardBalanceResponse value) {…}`  <sub>:68</sub>
    - `NetworkAccountReport? readNetworkAccount(Object gateway) => …`  <sub>:72</sub>
    - `void writeNetworkAccount(Object gateway, NetworkAccountReport value) {…}`  <sub>:75</sub>
    - `FinanceIncomeReport? readFinance(Object gateway) => …`  <sub>:79</sub>
    - `void writeFinance(Object gateway, FinanceIncomeReport value) {…}`  <sub>:81</sub>
    - `LibraryLoanPage? readLibraryLoans(Object gateway, int page) {…}`  <sub>:85</sub>
    - `void writeLibraryLoans(Object gateway, int page, LibraryLoanPage value) {…}`  <sub>:91</sub>
    - `void clearLibraryLoans(Object gateway) {…}`  <sub>:96</sub>
    - `CgyyDraftSnapshot? readCgyyDraft(Object gateway, String key) => …`  <sub>:100</sub>
    - `void writeCgyyDraft(Object gateway, String key, CgyyDraftSnapshot draft) {…}`  <sub>:103</sub>
    - `void clearCgyyDraft(Object gateway, String key) {…}`  <sub>:108</sub>
    - `void releaseSnapshots() {…}`  <sub>:112</sub>
    - `void clearAll() {…}`  <sub>:119</sub>

## application/session_reauth.dart

- `typedef SessionReauthCallback = Future<void> Function(`
  <sub>typedef · application/session_reauth.dart:5</sub>
- `enum WorkspaceOfflineState { online, syncing, offline }` — Non-blocking status of background session restoration when the workspace
  <sub>enum · application/session_reauth.dart:13</sub>
- `class SessionReauthScope extends InheritedWidget` — Provides a non-destructive return to the login screen when an upstream
  <sub>class · application/session_reauth.dart:18</sub>
    - `const SessionReauthScope({ super.key, required this.onReauthenticate, this.offlineState = WorkspaceOfflineState.online, this.offlineMessage, this.offlineReauthNeeded = false, this.onRetryRestore, required super.child, });`  <sub>:19</sub>
    - `final Future<void> Function()? onRetryRestore;`  <sub>:33</sub>
    - `String get restoreLabel => …`  <sub>:35</sub>
    - `static SessionReauthCallback? of(BuildContext context) => …`  <sub>:37</sub>
    - `static SessionReauthCallback? read(BuildContext context) => …` — Non-subscribing lookup safe inside event callbacks and async handlers.  <sub>:42</sub>
    - `static SessionReauthScope? scopeOf(BuildContext context) => …`  <sub>:46</sub>
    - `bool updateShouldNotify(SessionReauthScope oldWidget) => …`  <sub>:50</sub>

## application/shuttle.dart

- `class ShuttleRun` — One scheduled departure as printed by the school.
  <sub>class · application/shuttle.dart:12</sub>
    - `const ShuttleRun({ required this.index, required this.time, required this.capacity, });`  <sub>:13</sub>
    - `int? get minuteOfDay {…}` — Minutes past midnight, or null when the printed time is not `H:mm`.  <sub>:24</sub>
- `class ShuttleSection` — One direction pair under a validity label such as "星期一至星期五".
  <sub>class · application/shuttle.dart:35</sub>
    - `const ShuttleSection({ required this.label, required this.left, required this.right, });`  <sub>:36</sub>
    - `bool appliesToday(int weekday) {…}` — Published validity labels name weekdays rather than dates. Only labels  <sub>:48</sub>
- `class ShuttleTable` — One published table: two directions plus their dated sections.
  <sub>class · application/shuttle.dart:90</sub>
    - `const ShuttleTable({ required this.left, required this.right, required this.sections, });`  <sub>:91</sub>
- `class ShuttleTimetable`
  <sub>class · application/shuttle.dart:101</sub>
    - `const ShuttleTimetable({ required this.tables, required this.source, required this.liveSource, });`  <sub>:102</sub>
    - `List<ShuttleDeparture> todayRuns(DateTime clock) {…}` — Flattens every published run that applies today. Duplicate rows across  <sub>:114</sub>
- `class ShuttleDeparture` — A today-applicable departure with its direction resolved from the table.
  <sub>class · application/shuttle.dart:151</sub>
    - `const ShuttleDeparture({ required this.direction, required this.time, required this.minutes, required this.capacity, });`  <sub>:152</sub>
- `class ShuttleTimetableRead`
  <sub>class · application/shuttle.dart:165</sub>
    - `const ShuttleTimetableRead({this.data, this.failure});`  <sub>:166</sub>
- `abstract interface class ShuttleGateway implements MirrorEnvironment`
  <sub>class · application/shuttle.dart:171</sub>
    - `Future<ShuttleTimetableRead> shuttleTimetable();` — Published shuttle timetable (official page). No live seats, no ticketing.  <sub>:173</sub>

## application/startup_update_controller.dart

- `class StartupUpdateController extends SafeChangeNotifier` — One best-effort check per root lifetime. No timers, downloads or installation.
  <sub>class · application/startup_update_controller.dart:9</sub>
    - `bool get visible => …`  <sub>:22</sub>
    - `Future<void> checkOnce() async {…}`  <sub>:24</sub>
    - `void dismiss() {…}`  <sub>:76</sub>

## application/student_service_links.dart

- `abstract interface class StudentServiceLinksGateway` — Public official destinations only; does not read or transmit account data.
  <sub>class · application/student_service_links.dart:2</sub>
    - `String? studentServiceUrl(String id);`  <sub>:3</sub>

## application/task_storage_scope.dart

- `typedef TaskStorageRoot = Future<String> Function();` — Resolves the local task directory without exposing a platform plugin to pages.
  <sub>typedef · application/task_storage_scope.dart:4</sub>
- `class TaskStorageScope extends InheritedWidget`
  <sub>class · application/task_storage_scope.dart:6</sub>
    - `const TaskStorageScope({ super.key, required this.resolve, required super.child, });`  <sub>:7</sub>
    - `static TaskStorageRoot read(BuildContext context) {…}`  <sub>:15</sub>
    - `bool updateShouldNotify(TaskStorageScope oldWidget) => …`  <sub>:22</sub>

## application/upload_file.dart

- `final class InMemoryUpload extends XFile` — Only for bytes already owned by a completed drive download. The caller
  <sub>class · application/upload_file.dart:7</sub>
- `Future<DateTime?> uploadModificationTime(XFile file) async {…}` — Snapshot only the local metadata needed to check a later user confirmation.
  <sub>function · application/upload_file.dart:14</sub>
- `abstract interface class UploadSink` — A single-use buffer. Its storage remains on the native side of the bridge.
  <sub>class · application/upload_file.dart:25</sub>
    - `Future<void> append(int offset, Uint8List chunk);`  <sub>:26</sub>
    - `void dispose();`  <sub>:27</sub>
- `abstract interface class UploadBufferFactory`
  <sub>class · application/upload_file.dart:30</sub>
    - `Future<UploadSink> startUpload(int size);`  <sub>:31</sub>
- `sealed class UploadPayload`
  <sub>class · application/upload_file.dart:34</sub>
    - `const UploadPayload(this.length);`  <sub>:35</sub>
    - `void dispose();`  <sub>:37</sub>
- `final class MemoryPayload extends UploadPayload`
  <sub>class · application/upload_file.dart:40</sub>
    - `void dispose() {…}`  <sub>:44</sub>
- `final class BufferedPayload extends UploadPayload`
  <sub>class · application/upload_file.dart:47</sub>
    - `const BufferedPayload(super.length, this.sink);`  <sub>:48</sub>
    - `void dispose() => …`  <sub>:51</sub>
- `Future<Uint8List> readConfirmedUpload( XFile file, { required int size, required int limit, DateTime? modified, required bool Function() isCurrent, }) async {…}` — Keep byte-only callers (including synthetic gateways) on the bounded reader.
  <sub>function · application/upload_file.dart:55</sub>
- `Future<UploadPayload> prepareUpload( XFile file, { required int size, required int limit, DateTime? modified, required bool Function() isCurrent, UploadBufferFactory? factory, }) async {…}` — Read one provider stream in order. Await each bridge transfer before reusing
  <sub>function · application/upload_file.dart:74</sub>
- `final class UploadBufferLease` — Shares a local payload budget across the foreground upload flows. Small
  <sub>class · application/upload_file.dart:157</sub>
    - `static const busyMessage = '其他文件正在上传，请等待完成后再试';`  <sub>:160</sub>
    - `static UploadBufferLease? tryAcquire(int size) {…}`  <sub>:164</sub>
    - `void release() {…}` — Release only when the gateway has finished using the buffer.  <sub>:172</sub>

## application/widget_payload.dart

- `String? buildTodayWidgetPayloadJson(TodayResponse value) {…}` — Builds a v2 multi-day widget payload JSON string from a single-day
  <sub>function · application/widget_payload.dart:9</sub>
- `String? buildScheduleWeekWidgetPayloadJson(ScheduleResponse data) {…}` — Builds a v2 multi-day widget payload JSON string covering all 7 days of the
  <sub>function · application/widget_payload.dart:33</sub>
- `String formatWidgetCourseTime(ScheduleCourse course) {…}`
  <sub>function · application/widget_payload.dart:72</sub>
