# Dart 基础设施（flutter/lib/infrastructure）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
native/demo 适配器、运行时与持久化实现。

## 目录

- [infrastructure/atomic_file.dart](#infrastructureatomicfiledart) (2)
- [infrastructure/background_reminders.dart](#infrastructurebackgroundremindersdart) (1)
- [infrastructure/bykc_decode.dart](#infrastructurebykcdecodedart) (3)
- [infrastructure/cgyy_decode.dart](#infrastructurecgyydecodedart) (2)
- [infrastructure/checkin_qr_saver.dart](#infrastructurecheckinqrsaverdart) (3)
- [infrastructure/course_visibility_file_store.dart](#infrastructurecoursevisibilityfilestoredart) (1)
- [infrastructure/demo_bhpan.dart](#infrastructuredemobhpandart) (2)
- [infrastructure/demo_bhpan_seed.dart](#infrastructuredemobhpanseeddart) (3)
- [infrastructure/demo_cloud_print.dart](#infrastructuredemocloudprintdart) (1)
- [infrastructure/demo_evaluation.dart](#infrastructuredemoevaluationdart) (1)
- [infrastructure/demo_finance.dart](#infrastructuredemofinancedart) (1)
- [infrastructure/demo_graduate_credit_map.dart](#infrastructuredemograduatecreditmapdart) (1)
- [infrastructure/demo_homework_files.dart](#infrastructuredemohomeworkfilesdart) (1)
- [infrastructure/demo_learning.dart](#infrastructuredemolearningdart) (1)
- [infrastructure/demo_library_loans.dart](#infrastructuredemolibraryloansdart) (1)
- [infrastructure/demo_mirror_service.dart](#infrastructuredemomirrorservicedart) (1)
- [infrastructure/demo_network_account.dart](#infrastructuredemonetworkaccountdart) (1)
- [infrastructure/display_preferences_file_store.dart](#infrastructuredisplaypreferencesfilestoredart) (1)
- [infrastructure/file_delete_journal.dart](#infrastructurefiledeletejournaldart) (1)
- [infrastructure/graduate_credit_map_payload.dart](#infrastructuregraduatecreditmappayloaddart) (1)
- [infrastructure/graduate_decode.dart](#infrastructuregraduatedecodedart) (1)
- [infrastructure/homework_file_io.dart](#infrastructurehomeworkfileiodart) (9)
- [infrastructure/learning_file_actions.dart](#infrastructurelearningfileactionsdart) (1)
- [infrastructure/learning_snapshot_store.dart](#infrastructurelearningsnapshotstoredart) (4)
- [infrastructure/library_books_decode.dart](#infrastructurelibrarybooksdecodedart) (1)
- [infrastructure/library_holdings_decode.dart](#infrastructurelibraryholdingsdecodedart) (1)
- [infrastructure/library_stats_decode.dart](#infrastructurelibrarystatsdecodedart) (1)
- [infrastructure/local_feature_file_store.dart](#infrastructurelocalfeaturefilestoredart) (1)
- [infrastructure/local_tasks_decode.dart](#infrastructurelocaltasksdecodedart) (1)
- [infrastructure/maintenance_service.dart](#infrastructuremaintenanceservicedart) (2)
- [infrastructure/mirror_runtime.dart](#infrastructuremirrorruntimedart) (1)
- [infrastructure/native_academic.dart](#infrastructurenativeacademicdart) (1)
- [infrastructure/native_auth_challenge.dart](#infrastructurenativeauthchallengedart) (3)
- [infrastructure/native_bhpan.dart](#infrastructurenativebhpandart) (9)
- [infrastructure/native_campus_activities.dart](#infrastructurenativecampusactivitiesdart) (2)
- [infrastructure/native_campus_info.dart](#infrastructurenativecampusinfodart) (1)
- [infrastructure/native_career.dart](#infrastructurenativecareerdart) (2)
- [infrastructure/native_cgyy_bykc.dart](#infrastructurenativecgyybykcdart) (1)
- [infrastructure/native_cloud_print.dart](#infrastructurenativecloudprintdart) (4)
- [infrastructure/native_command.dart](#infrastructurenativecommanddart) (1)
- [infrastructure/native_evaluation.dart](#infrastructurenativeevaluationdart) (2)
- [infrastructure/native_exercise.dart](#infrastructurenativeexercisedart) (1)
- [infrastructure/native_finance.dart](#infrastructurenativefinancedart) (2)
- [infrastructure/native_graduate.dart](#infrastructurenativegraduatedart) (1)
- [infrastructure/native_homework_files.dart](#infrastructurenativehomeworkfilesdart) (1)
- [infrastructure/native_learning.dart](#infrastructurenativelearningdart) (3)
- [infrastructure/native_library.dart](#infrastructurenativelibrarydart) (1)
- [infrastructure/native_library_loans.dart](#infrastructurenativelibraryloansdart) (2)
- [infrastructure/native_mirror_service.dart](#infrastructurenativemirrorservicedart) (1)
- [infrastructure/native_navigation_links.dart](#infrastructurenativenavigationlinksdart) (1)
- [infrastructure/native_network_account.dart](#infrastructurenativenetworkaccountdart) (2)
- [infrastructure/native_reminder_planning.dart](#infrastructurenativereminderplanningdart) (1)
- [infrastructure/native_reminder_platform.dart](#infrastructurenativereminderplatformdart) (1)
- [infrastructure/native_saved_credential.dart](#infrastructurenativesavedcredentialdart) (1)
- [infrastructure/native_school_rules.dart](#infrastructurenativeschoolrulesdart) (1)
- [infrastructure/native_upload_buffer.dart](#infrastructurenativeuploadbufferdart) (2)
- [infrastructure/notices_decode.dart](#infrastructurenoticesdecodedart) (1)
- [infrastructure/offline_cache_store.dart](#infrastructureofflinecachestoredart) (2)
- [infrastructure/offline_snapshot_batch.dart](#infrastructureofflinesnapshotbatchdart) (1)
- [infrastructure/reminder_store.dart](#infrastructurereminderstoredart) (1)
- [infrastructure/serial_reminder_platform.dart](#infrastructureserialreminderplatformdart) (1)
- [infrastructure/shuttle_decode.dart](#infrastructureshuttledecodedart) (1)
- [infrastructure/support_directory.dart](#infrastructuresupportdirectorydart) (1)
- [infrastructure/task_storage.dart](#infrastructuretaskstoragedart) (1)
- [infrastructure/widget_sync.dart](#infrastructurewidgetsyncdart) (3)

## infrastructure/atomic_file.dart

- `bool isFileNotFoundError(FileSystemException error) {…}` — Returns whether [error] represents a missing file or parent directory on
  <sub>function · infrastructure/atomic_file.dart:8</sub>
- `Future<void> writeFileAtomically(File target, String content) async {…}` — Atomically writes [content] to [target] using a unique same-directory temp
  <sub>function · infrastructure/atomic_file.dart:17</sub>

## infrastructure/background_reminders.dart

- `Future<void> runBackgroundReminders() async {…}` — A headless isolate owned by Android JobScheduler, not a second UI session.
  <sub>function · infrastructure/background_reminders.dart:17</sub>

## infrastructure/bykc_decode.dart

- `BykcCatalogRead decodeBykcCatalog(live.BykcCatalogResponse response) {…}`
  <sub>function · infrastructure/bykc_decode.dart:33</sub>
- `BykcChosenRead decodeBykcChosen(live.BykcChosenResponse response) {…}`
  <sub>function · infrastructure/bykc_decode.dart:51</sub>
- `BykcStatisticsRead decodeBykcStatistics(live.BykcStatisticsResponse response) {…}`
  <sub>function · infrastructure/bykc_decode.dart:79</sub>

## infrastructure/cgyy_decode.dart

- `CgyyLoadRead decodeCgyyLoad(live.CgyyLoadResponse response) {…}` — Projects the five-shape read. Exactly one shape field is non-null.
  <sub>function · infrastructure/cgyy_decode.dart:56</sub>
- `CgyyActionResult decodeCgyyAction(live.CgyyActionResultResponse response) {…}` — Projects the write result. Options/challenge/review stay optional exactly
  <sub>function · infrastructure/cgyy_decode.dart:69</sub>

## infrastructure/checkin_qr_saver.dart

- `Future<CheckinQrSaveStatus> saveCheckinQrPng( Uint8List pngBytes, { required bool Function() isCurrent, }) async {…}`
  <sub>function · infrastructure/checkin_qr_saver.dart:13</sub>
- `Future<GalleryImageSaveStatus> saveGalleryImagePng( Uint8List pngBytes, { required String fileName, required bool Function() isCurrent, }) async {…}`
  <sub>function · infrastructure/checkin_qr_saver.dart:36</sub>
- `class AndroidCheckinQrQuickHelper implements CheckinQrQuickHelper`
  <sub>class · infrastructure/checkin_qr_saver.dart:66</sub>
    - `static final AndroidCheckinQrQuickHelper shared = AndroidCheckinQrQuickHelper._();`  <sub>:69</sub>
    - `Future<void> Function()? _refreshHandler;`  <sub>:72</sub>
    - `Future<CheckinScannerHost> probeScannerApp() async {…}`  <sub>:92</sub>
    - `Future<CheckinScannerHost> launchScannerApp() async {…}`  <sub>:105</sub>
    - `Future<CheckinQuickNotificationStatus> showQuickNotification({ String? statusText, }) async {…}`  <sub>:118</sub>
    - `Future<void> dismissQuickNotification() async {…}`  <sub>:139</sub>
    - `void setRefreshFromNotificationHandler(Future<void> Function()? handler) {…}`  <sub>:147</sub>

## infrastructure/course_visibility_file_store.dart

- `class CourseVisibilityFileStore` — Keeps the existing account-scoped digest list and atomic replacement format.
  <sub>class · infrastructure/course_visibility_file_store.dart:11</sub>
    - `final Future<Directory> Function() _supportDirectory;`  <sub>:18</sub>
    - `Future<Set<String>> read() async {…}`  <sub>:28</sub>
    - `Future<void> write(Set<String> value) async {…}`  <sub>:41</sub>
    - `CourseVisibility createController() => …`  <sub>:45</sub>

## infrastructure/demo_bhpan.dart

- `class DemoBhpanStore` — Stateful in-memory synthetic BUAA Cloud Drive tree for Demo mode and UI
  <sub>class · infrastructure/demo_bhpan.dart:9</sub>
    - `String suggestUniqueName(String parentId, String baseName) {…}`  <sub>:56</sub>
    - `BhpanQuota quota() => …`  <sub>:69</sub>
    - `List<BhpanItem> roots(BhpanRootKind kind) => …`  <sub>:74</sub>
    - `BhpanDirRead listDir(String folderId) {…}`  <sub>:79</sub>
    - `BhpanDirSizeRead statDir(String folderId) {…}`  <sub>:98</sub>
    - `BhpanSearchRead search(String query, {String? scopeFolderId}) {…}`  <sub>:137</sub>
    - `BhpanShareOpenRead openShare({required String shareId, String? password}) {…}`  <sub>:169</sub>
    - `BhpanDownloadRead download(String itemId, {required BhpanScope scope}) {…}`  <sub>:211</sub>
    - `MutationResponse createDir(String parentId, String name) {…}`  <sub>:228</sub>
    - `MutationResponse renameItem(String itemId, String newName) {…}`  <sub>:256</sub>
    - `MutationResponse moveItem(String itemId, String destParentId) {…}`  <sub>:278</sub>
    - `MutationResponse copyItem( String itemId, String destParentId, { bool fromShare = false, }) {…}`  <sub>:305</sub>
    - `MutationResponse deleteItem(String itemId) {…}`  <sub>:362</sub>
    - `Future<MutationResponse> uploadFile({ required String parentId, required BhpanScope scope, required String name, required Uint8List bytes, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, }) async {…}`  <sub>:396</sub>
- `mixin DemoBhpan implements BhpanGateway`
  <sub>mixin · infrastructure/demo_bhpan.dart:488</sub>
    - `bool get isSyntheticDemo => …`  <sub>:493</sub>
    - `bool get supportsUploadCancellation => …`  <sub>:495</sub>
    - `String get shareHost => …`  <sub>:497</sub>
    - `Future<BhpanQuotaRead> loadBhpanQuota() async => …`  <sub>:499</sub>
    - `Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind) async => …`  <sub>:502</sub>
    - `Future<BhpanDirRead> listBhpanDir( String folderId, { required BhpanScope scope, }) async => …`  <sub>:505</sub>
    - `Future<BhpanDirSizeRead> statBhpanDir( String folderId, { required BhpanScope scope, }) async => …`  <sub>:510</sub>
    - `Future<BhpanSearchRead> searchBhpanFiles( String query, { String? scopeFolderId, }) async => …`  <sub>:515</sub>
    - `Future<BhpanSuggestNameRead> suggestBhpanName( String parentId, String name, ) async => …`  <sub>:520</sub>
    - `Future<BhpanShareOpenRead> openBhpanShare({ required String shareId, String? password, }) async => …`  <sub>:527</sub>
    - `Future<BhpanDownloadRead> downloadBhpanFile( String itemId, { required BhpanScope scope, }) async => …`  <sub>:532</sub>
    - `Future<MutationResponse> createBhpanDir({ required String parentId, required String name, }) async => …`  <sub>:537</sub>
    - `Future<MutationResponse> renameBhpanItem({ required String itemId, required BhpanItemKind kind, required String newName, }) async => …`  <sub>:542</sub>
    - `Future<MutationResponse> moveBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, }) async => …`  <sub>:548</sub>
    - `Future<MutationResponse> copyBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, bool fromShare = false, }) async => …`  <sub>:554</sub>
    - `Future<MutationResponse> deleteBhpanItem( String itemId, { required BhpanItemKind kind, }) async => …`  <sub>:562</sub>
    - `Future<MutationResponse> uploadBhpanFile({ required String parentId, required BhpanScope scope, required String name, required Uint8List bytes, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, }) => …`  <sub>:567</sub>

## infrastructure/demo_bhpan_seed.dart

- `class DemoBhpanNode`
  <sub>class · infrastructure/demo_bhpan_seed.dart:6</sub>
    - `BhpanItem toItem({String? parentPath}) => …`  <sub>:27</sub>
- `class DemoBhpanShareDef`
  <sub>class · infrastructure/demo_bhpan_seed.dart:39</sub>
    - `const DemoBhpanShareDef({ required this.shareId, required this.title, required this.rootId, this.password, required this.canDownload, required this.canSave, required this.canUpload, this.expiresAt, });`  <sub>:40</sub>
- `void seedDemoBhpanTree( Map<String, DemoBhpanNode> nodes, Map<String, DemoBhpanShareDef> shares, ) {…}` — Populates a realistic synthetic BUAA Cloud Drive tree (zero real data).
  <sub>function · infrastructure/demo_bhpan_seed.dart:69</sub>

## infrastructure/demo_cloud_print.dart

- `mixin DemoCloudPrint implements CloudPrintGateway`
  <sub>mixin · infrastructure/demo_cloud_print.dart:12</sub>
    - `Future<CloudPrintJobsRead> loadCloudPrintJobs() async => …`  <sub>:14</sub>
    - `Future<CloudPrintPreviewRead> loadCloudPrintPreview({ required String jobId, required String rawCreateTime, required int page, }) async => …`  <sub>:39</sub>
    - `Future<CloudPrintStationsRead> loadCloudPrintStations() async => …`  <sub>:46</sub>
    - `Future<MutationResponse> uploadCloudPrintFile({ required String name, required Uint8List bytes, required CloudPrintOptions options, }) async => …`  <sub>:74</sub>
    - `Future<MutationResponse> deleteCloudPrintJob(String jobId) async => …`  <sub>:84</sub>

## infrastructure/demo_evaluation.dart

- `mixin DemoEvaluation implements TeachingEvaluationGateway`
  <sub>mixin · infrastructure/demo_evaluation.dart:3</sub>
    - `Future<TeachingEvaluationRead> loadTeachingEvaluation({ bool forceRefresh = false, }) async => …`  <sub>:5</sub>

## infrastructure/demo_finance.dart

- `mixin DemoFinance implements FinanceIncomeGateway`
  <sub>mixin · infrastructure/demo_finance.dart:3</sub>
    - `Future<FinanceIncomeRead> loadFinanceIncomes() async => …`  <sub>:5</sub>

## infrastructure/demo_graduate_credit_map.dart

- `mixin DemoGraduateCreditMap implements GraduateCreditMapGateway` — Synthetic presentation fixture. Values are explicit, never calculated from
  <sub>mixin · infrastructure/demo_graduate_credit_map.dart:5</sub>
    - `Future<GraduateCreditMapRead> graduateCreditMap({ bool forceRefresh = false, }) async => …`  <sub>:7</sub>

## infrastructure/demo_homework_files.dart

- `class DemoHomeworkFiles implements HomeworkFilesGateway` — Synthetic capability, never reaches a real account or SPOC.
  <sub>class · infrastructure/demo_homework_files.dart:7</sub>
    - `Future<List<HomeworkPendingSubmission>> pendingHomeworkSubmissions({ String? assignmentId, }) async => …`  <sub>:13</sub>
    - `Future<List<HomeworkCapabilityEvidence>> homeworkCapabilities( String assignmentId, ) async => …`  <sub>:17</sub>
    - `Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId) async => …`  <sub>:34</sub>
    - `Future<HomeworkFileReceipt> uploadHomeworkFile( String assignmentId, String name, Uint8List bytes, ) async {…}`  <sub>:54</sub>
    - `Future<MutationResponse> submitHomeworkFile(String handle) async {…}`  <sub>:69</sub>
    - `Future<MutationResponse> reconcileHomeworkFile(String handle) async => …`  <sub>:81</sub>
    - `Future<HomeworkFileDownload> downloadHomeworkFile( String assignmentId, String attachmentId, ) async {…}`  <sub>:87</sub>

## infrastructure/demo_learning.dart

- `mixin DemoLearning` — Synthetic data only: no school requests, account, cache, or native runtime.
  <sub>mixin · infrastructure/demo_learning.dart:9</sub>

## infrastructure/demo_library_loans.dart

- `mixin DemoLibraryLoans implements LibraryLoansGateway`
  <sub>mixin · infrastructure/demo_library_loans.dart:3</sub>
    - `Future<LibraryLoansRead> libraryLoans({int page = 1}) async => …`  <sub>:5</sub>

## infrastructure/demo_mirror_service.dart

- `final class DemoMirrorService`
  <sub>class · infrastructure/demo_mirror_service.dart:48</sub>

## infrastructure/demo_network_account.dart

- `mixin DemoNetworkAccount implements NetworkAccountGateway`
  <sub>mixin · infrastructure/demo_network_account.dart:3</sub>
    - `Future<NetworkAccountRead> loadNetworkAccount() async => …`  <sub>:5</sub>

## infrastructure/display_preferences_file_store.dart

- `class DisplayPreferencesFileStore` — Persists the app-wide display and session-flow preferences.
  <sub>class · infrastructure/display_preferences_file_store.dart:10</sub>
    - `final Future<Directory> Function() _supportDirectory;`  <sub>:14</sub>
    - `Future<void> write(Map<String, Object> value) async {…}`  <sub>:23</sub>
    - `Future<Map<String, Object?>?> read() async {…}`  <sub>:27</sub>

## infrastructure/file_delete_journal.dart

- `final class FileDeleteJournal implements DeleteJournal` — Each outstanding operation owns one empty, exclusively created file.
  <sub>class · infrastructure/file_delete_journal.dart:9</sub>
    - `final Future<Directory> Function() supportDirectory;`  <sub>:21</sub>
    - `String keyFor(String id) => …`  <sub>:25</sub>
    - `Future<Set<String>> recover() async {…}`  <sub>:39</sub>
    - `Future<bool> reserve(String key) async {…}`  <sub>:54</sub>
    - `Future<void> release(String key) async {…}`  <sub>:66</sub>

## infrastructure/graduate_credit_map_payload.dart

- `GraduateCreditMapRead decodeGraduateCreditMapRead( live.GraduateCreditMapResponse response, ) {…}` — Projects the typed core result. Rust owns the arithmetic.
  <sub>function · infrastructure/graduate_credit_map_payload.dart:6</sub>

## infrastructure/graduate_decode.dart

- `GraduateRead decodeGraduate(live.GraduateResponse response) {…}`
  <sub>function · infrastructure/graduate_decode.dart:5</sub>

## infrastructure/homework_file_io.dart

- `Future<XFile?> pickHomeworkFile() => …`
  <sub>function · infrastructure/homework_file_io.dart:10</sub>
- `Future<List<XFile>> pickMultipleFiles() => …`
  <sub>function · infrastructure/homework_file_io.dart:12</sub>
- `Future<List<XFile>> pickCloudPrintFiles() {…}`
  <sub>function · infrastructure/homework_file_io.dart:14</sub>
- `Future<FileSaveResult> saveAndOpenSchoolFile( HomeworkFileDownload file, { required bool Function() isCurrent, bool openAfterSave = false, }) => …`
  <sub>function · infrastructure/homework_file_io.dart:43</sub>
- `Future<FileSaveResult> saveBhpanFile( HomeworkFileDownload file, { required bool Function() isCurrent, bool openAfterSave = false, }) => …`
  <sub>function · infrastructure/homework_file_io.dart:53</sub>
- `class SchoolFileSaveService` — Selection and byte commit are separate so a dismissed page/account never
  <sub>class · infrastructure/homework_file_io.dart:64</sub>
    - `const SchoolFileSaveService({this.maxBytes = 20 * 1024 * 1024})`  <sub>:65</sub>
    - `Future<FileSaveResult> save( HomeworkFileDownload file, { required bool Function() isCurrent, bool openAfterSave = false, }) async {…}`  <sub>:75</sub>
- `typedef SchoolFileDestinationPicker = Future<SchoolFileDestination?> Function(`
  <sub>typedef · infrastructure/homework_file_io.dart:126</sub>
- `class SchoolFileDestination` — Opaque local selection capability. Production never accepts a caller URI.
  <sub>class · infrastructure/homework_file_io.dart:132</sub>
    - `const SchoolFileDestination({ required this.commit, required this.discard, this.open, });`  <sub>:133</sub>
    - `final Future<void> Function(Uint8List bytes) commit;`  <sub>:138</sub>
    - `final Future<void> Function() discard;`  <sub>:139</sub>
    - `final Future<FileOpenStatus> Function()? open;`  <sub>:140</sub>
- `String safeSchoolFileName(String raw) {…}`
  <sub>function · infrastructure/homework_file_io.dart:143</sub>

## infrastructure/learning_file_actions.dart

- `Future<LearningSavedFile?> saveLearningFile( LearningDownload file, bool Function() isCurrent, ) async {…}` — Learning and homework share only the local byte-save capability, not URLs
  <sub>function · infrastructure/learning_file_actions.dart:10</sub>

## infrastructure/learning_snapshot_store.dart

- `abstract interface class LearningSnapshotStore` — The only disk adapter is Android Keystore AES-GCM. No plaintext fallback.
  <sub>class · infrastructure/learning_snapshot_store.dart:15</sub>
    - `Future<bool> enabled();`  <sub>:17</sub>
    - `Future<void> enable();`  <sub>:18</sub>
    - `Future<Uint8List?> load();`  <sub>:19</sub>
    - `Future<void> save(Uint8List bytes);`  <sub>:20</sub>
    - `Future<void> clear();`  <sub>:21</sub>
- `class AndroidLearningSnapshotStore implements LearningSnapshotStore`
  <sub>class · infrastructure/learning_snapshot_store.dart:24</sub>
    - `static const channel = MethodChannel('cn.edu.buaa.ginkgo/learning-snapshots');`  <sub>:25</sub>
    - `bool get supported => …`  <sub>:28</sub>
    - `Future<bool> enabled() async => …`  <sub>:30</sub>
    - `Future<void> enable() => …`  <sub>:33</sub>
    - `Future<Uint8List?> load() => …`  <sub>:35</sub>
    - `Future<void> save(Uint8List bytes) => …`  <sub>:37</sub>
    - `Future<void> clear() => …`  <sub>:40</sub>
- `class LearningSnapshotCoordinator` — Serializes disk read/commit with clear and account changes. Native commands
  <sub>class · infrastructure/learning_snapshot_store.dart:45</sub>
    - `final Future<Uint8List> Function(String account) export;`  <sub>:52</sub>
    - `final Future<void> Function(String account, Uint8List bytes) restore;`  <sub>:53</sub>
    - `Future<LearningSnapshotStatus> status() => …`  <sub>:60</sub>
    - `Future<LearningSnapshotStatus> setEnabled( String account, bool enabled, ) => …`  <sub>:74</sub>
    - `Future<void> clear() => …`  <sub>:108</sub>
- `mixin NativeLearningSnapshots implements LearningSnapshotGateway`
  <sub>mixin · infrastructure/learning_snapshot_store.dart:178</sub>
    - `Future<LearningSnapshotStatus> learningSnapshotStatus() => …`  <sub>:181</sub>
    - `Future<LearningSnapshotStatus> setLearningSnapshotsEnabled(bool enabled) => …`  <sub>:184</sub>

## infrastructure/library_books_decode.dart

- `BookPageRead decodeBookPage(live.BookPageResponse response) {…}`
  <sub>function · infrastructure/library_books_decode.dart:5</sub>

## infrastructure/library_holdings_decode.dart

- `BookHoldingsRead decodeBookHoldings(live.BookHoldingsResponse response) {…}`
  <sub>function · infrastructure/library_holdings_decode.dart:5</sub>

## infrastructure/library_stats_decode.dart

- `LibraryStatsRead decodeLibraryStats(live.LibraryStatsResponse response) {…}`
  <sub>function · infrastructure/library_stats_decode.dart:5</sub>

## infrastructure/local_feature_file_store.dart

- `class LocalFeatureFileStore implements LocalFeatureStore` — File-backed [LocalFeatureStore] using atomic temp-file replacement and
  <sub>class · infrastructure/local_feature_file_store.dart:16</sub>
    - `static final LocalFeatureFileStore shared = LocalFeatureFileStore();`  <sub>:19</sub>
    - `static int get activeQueueCount => …`  <sub>:27</sub>
    - `Future<String?> read(String account, String namespace) {…}`  <sub>:61</sub>
    - `Future<void> write(String account, String namespace, String content) {…}`  <sub>:82</sub>
    - `Future<void> clearGradeIndicators(String account) async {…}` — Queue both deletions independently, behind any in-progress writes.  <sub>:91</sub>
    - `Future<void> delete(String account, String namespace) {…}`  <sub>:99</sub>

## infrastructure/local_tasks_decode.dart

- `LocalTasksRead decodeLocalTasks(live.LocalTasksResponse response) {…}` — Local records are validated by the Rust store on write, so the projection
  <sub>function · infrastructure/local_tasks_decode.dart:7</sub>

## infrastructure/maintenance_service.dart

- `class NativeUpdatePolicy implements UpdatePolicy`
  <sub>class · infrastructure/maintenance_service.dart:20</sub>
    - `const NativeUpdatePolicy();`  <sub>:21</sub>
    - `Future<bool> verify(UpdateArtifact asset) async => …`  <sub>:23</sub>
    - `Future<int?> resume( int size, int offset, int status, int length, String? range, ) => …`  <sub>:31</sub>
- `class NativeMaintenanceService`
  <sub>class · infrastructure/maintenance_service.dart:46</sub>
    - `Future<bool> due(String version) async {…}`  <sub>:52</sub>
    - `Future<void> record(String version) async {…}`  <sub>:68</sub>
    - `const NativeMaintenanceService();`  <sub>:79</sub>
    - `static const repository = 'https://github.com/JUANWANG-BUAA/ginkgo';`  <sub>:80</sub>
    - `bool get supportsUpdates => …`  <sub>:82</sub>
    - `Future<InstalledVersion> version() async {…}`  <sub>:99</sub>
    - `Future<UpdateResult> checkUpdate(String current) async {…}`  <sub>:110</sub>
    - `Future<bool> openReleases(String? page) async {…}`  <sub>:151</sub>
    - `Future<bool> checkBridge() async {…}`  <sub>:169</sub>
    - `Future<bool> checkStorage() async {…}`  <sub>:175</sub>
    - `Future<bool> checkPublicService(LibraryStatsGateway service) async {…}`  <sub>:195</sub>
    - `Future<bool> checkVault() => …`  <sub>:204</sub>

## infrastructure/mirror_runtime.dart

- `Future<void> initializeMirrorRuntime() => …` — Load FFI without eagerly constructing the network session.
  <sub>function · infrastructure/mirror_runtime.dart:4</sub>

## infrastructure/native_academic.dart

- `mixin NativeAcademic` — Academic reads & check-in telemetry: schedule, grades, today, check-in, and rules.
  <sub>mixin · infrastructure/native_academic.dart:15</sub>
    - `Future<QueryDates> dates(String instant) => …`  <sub>:19</sub>
    - `Future<RuleExamples> rules() => …`  <sub>:22</sub>
    - `Future<ScheduleResponse> schedule({ String? termId, int? week, bool forceRefresh = false, }) => …`  <sub>:25</sub>
    - `Future<GradeTermsResponse> gradeTerms() => …`  <sub>:67</sub>
    - `Future<GradeResponse> grades({String? termCode, bool forceRefresh = false}) => …`  <sub>:70</sub>
    - `Future<TodayResponse> today({bool forceRefresh = false}) => …`  <sub>:80</sub>
    - `Future<CheckInResponse> checkin({bool forceRefresh = false}) => …`  <sub>:105</sub>
    - `Future<CheckInResponse> checkinOnDate( String date, { bool forceRefresh = false, }) => …`  <sub>:121</sub>
    - `Future<CheckinProgressRead> checkinProgress() async {…}`  <sub>:134</sub>
    - `Future<CheckInQrResponse> prepareCheckinQr( String courseId, { bool revalidateCourse = true, int offsetMs = 0, }) => …`  <sub>:148</sub>

## infrastructure/native_auth_challenge.dart

- `class NativeAuthChallengeGateway implements AuthChallengeGateway`
  <sub>class · infrastructure/native_auth_challenge.dart:10</sub>
    - `const NativeAuthChallengeGateway();`  <sub>:11</sub>
    - `Future<LoginChallenge> loginChallenge({ String? expectedId, bool refresh = false, }) async {…}`  <sub>:14</sub>
- `LoginChallenge decodeLoginChallenge(live.LoginChallengeResponse response) {…}`
  <sub>function · infrastructure/native_auth_challenge.dart:25</sub>
- `mixin NativeGatewayVerification implements GatewayVerificationGateway`
  <sub>mixin · infrastructure/native_auth_challenge.dart:70</sub>
    - `Future<LoginChallenge?> gatewayChallenge({ String? expectedId, bool refresh = false, }) async {…}`  <sub>:79</sub>
    - `Future<void> answerGatewayChallenge({ required String expectedId, required String answer, }) async {…}`  <sub>:98</sub>

## infrastructure/native_bhpan.dart

- `BhpanQuotaRead decodeBhpanQuota(live.BhpanQuotaResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:56</sub>
- `BhpanRootsRead decodeBhpanRoots(live.BhpanRootsResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:67</sub>
- `BhpanDirRead decodeBhpanDir(live.BhpanDirResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:73</sub>
- `BhpanDirSizeRead decodeBhpanDirSize(live.BhpanDirSizeResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:84</sub>
- `BhpanSearchRead decodeBhpanSearch(live.BhpanSearchResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:96</sub>
- `BhpanSuggestNameRead decodeBhpanSuggestName( live.BhpanSuggestNameResponse response, ) => …`
  <sub>function · infrastructure/native_bhpan.dart:116</sub>
- `BhpanShareOpenRead decodeBhpanShareOpen(live.BhpanShareOpenResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:123</sub>
- `BhpanDownloadRead decodeBhpanDownload(live.BhpanDownloadResponse response) => …`
  <sub>function · infrastructure/native_bhpan.dart:142</sub>
- `mixin NativeBhpan implements BufferedBhpanGateway`
  <sub>mixin · infrastructure/native_bhpan.dart:151</sub>
    - `String? studentServiceUrl(String id);`  <sub>:153</sub>
    - `bool get isSyntheticDemo => …`  <sub>:156</sub>
    - `bool get supportsUploadCancellation => …`  <sub>:159</sub>
    - `String get shareHost {…}`  <sub>:162</sub>
    - `Future<BhpanQuotaRead> loadBhpanQuota() async {…}`  <sub>:172</sub>
    - `Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind) async {…}`  <sub>:189</sub>
    - `Future<BhpanDirRead> listBhpanDir( String folderId, { required BhpanScope scope, }) async {…}`  <sub>:209</sub>
    - `Future<BhpanDirSizeRead> statBhpanDir( String folderId, { required BhpanScope scope, }) async {…}`  <sub>:233</sub>
    - `Future<BhpanSearchRead> searchBhpanFiles( String query, { String? scopeFolderId, }) async {…}`  <sub>:257</sub>
    - `Future<BhpanSuggestNameRead> suggestBhpanName( String parentId, String name, ) async {…}`  <sub>:281</sub>
    - `Future<BhpanShareOpenRead> openBhpanShare({ required String shareId, String? password, }) async {…}`  <sub>:305</sub>
    - `Future<BhpanDownloadRead> downloadBhpanFile( String itemId, { required BhpanScope scope, }) async {…}`  <sub>:330</sub>
    - `Future<MutationResponse> createBhpanDir({ required String parentId, required String name, }) async {…}`  <sub>:354</sub>
    - `Future<MutationResponse> renameBhpanItem({ required String itemId, required BhpanItemKind kind, required String newName, }) async {…}`  <sub>:382</sub>
    - `Future<MutationResponse> moveBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, }) async {…}`  <sub>:412</sub>
    - `Future<MutationResponse> copyBhpanItem({ required String itemId, required BhpanItemKind kind, required String destParentId, bool fromShare = false, }) async {…}`  <sub>:442</sub>
    - `Future<MutationResponse> deleteBhpanItem( String itemId, { required BhpanItemKind kind, }) async {…}`  <sub>:474</sub>
    - `Future<MutationResponse> uploadBhpanFile({ required String parentId, required BhpanScope scope, required String name, required Uint8List bytes, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, }) => …`  <sub>:502</sub>
    - `Future<MutationResponse> uploadBhpanFilePayload({ required String parentId, required BhpanScope scope, required String name, required UploadPayload payload, BhpanUploadProgressCallback? onProgress, bool Function()? isCancelled, }) async {…}`  <sub>:519</sub>

## infrastructure/native_campus_activities.dart

- `CampusActivitiesRead decodeCampusActivities( live.CampusActivitiesResponse response, ) {…}`
  <sub>function · infrastructure/native_campus_activities.dart:8</sub>
- `mixin NativeCampusActivities implements CampusActivitiesGateway`
  <sub>mixin · infrastructure/native_campus_activities.dart:39</sub>
    - `Future<CampusActivitiesRead> campusActivities({ int page = 1, bool forceRefresh = false, }) => …`  <sub>:41</sub>

## infrastructure/native_campus_info.dart

- `mixin NativeCampusInfo implements DepartmentNoticesGateway` — Campus card, public notices, shuttle timetable, empty classrooms, and local tasks.
  <sub>mixin · infrastructure/native_campus_info.dart:17</sub>
    - `Future<NoticesRead> departmentNotices( NoticeBoard board, { bool forceRefresh = false, }) => …`  <sub>:19</sub>
    - `String? studentServiceUrl(String id) => …`  <sub>:36</sub>
    - `Future<live.CampusCardBalanceResponse> campusCardBalance() => …`  <sub>:38</sub>
    - `Future<NoticesRead> notices({bool forceRefresh = false}) => …`  <sub>:45</sub>
    - `Future<ShuttleTimetableRead> shuttleTimetable() => …`  <sub>:62</sub>
    - `Future<ClassroomResponse> classrooms(DemoScope scope, ClassroomQuery query) => …`  <sub>:72</sub>
    - `Future<LocalTasksRead> editTasks({ required String root, required String action, String? id, String? title, String? due, bool? completed, }) async => …`  <sub>:90</sub>

## infrastructure/native_career.dart

- `CareerEventsRead decodeCareerEvents(live.CareerEventsResponse response) {…}`
  <sub>function · infrastructure/native_career.dart:9</sub>
- `mixin NativeCareer implements CareerEventsGateway`
  <sub>mixin · infrastructure/native_career.dart:40</sub>
    - `Future<CareerEventsRead> careerEvents({ required String month, bool forceRefresh = false, }) => …`  <sub>:42</sub>

## infrastructure/native_cgyy_bykc.dart

- `mixin NativeCgyyBykc` — BYKC course reads and CGYY seminar-room reads & confirmed bookings.
  <sub>mixin · infrastructure/native_cgyy_bykc.dart:17</sub>
    - `Future<BykcPartRead> bykcPart(BykcPart part, {bool forceRefresh = false}) => …`  <sub>:20</sub>
    - `Future<CgyyLoadRead> cgyy({ required String kind, required int siteId, required String date, required bool forceRefresh, }) => …`  <sub>:50</sub>
    - `Future<CgyyActionResult> executeCgyy(CgyyCommand command) async {…}`  <sub>:77</sub>

## infrastructure/native_cloud_print.dart

- `CloudPrintJobsRead decodeCloudPrintJobs(live.CloudPrintJobsResponse response) => …`
  <sub>function · infrastructure/native_cloud_print.dart:44</sub>
- `CloudPrintPreviewRead decodeCloudPrintPreview( live.CloudPrintPreviewResponse response, ) => …`
  <sub>function · infrastructure/native_cloud_print.dart:63</sub>
- `CloudPrintStationsRead decodeCloudPrintStations( live.CloudPrintStationsResponse response, ) => …`
  <sub>function · infrastructure/native_cloud_print.dart:71</sub>
- `mixin NativeCloudPrint implements BufferedCloudPrintGateway`
  <sub>mixin · infrastructure/native_cloud_print.dart:89</sub>
    - `Future<CloudPrintJobsRead> loadCloudPrintJobs() async {…}`  <sub>:93</sub>
    - `Future<CloudPrintPreviewRead> loadCloudPrintPreview({ required String jobId, required String rawCreateTime, required int page, }) async {…}`  <sub>:110</sub>
    - `Future<CloudPrintStationsRead> loadCloudPrintStations() async {…}`  <sub>:136</sub>
    - `Future<MutationResponse> uploadCloudPrintFile({ required String name, required Uint8List bytes, required CloudPrintOptions options, }) => …`  <sub>:153</sub>
    - `Future<MutationResponse> uploadCloudPrintFilePayload({ required String name, required UploadPayload payload, required CloudPrintOptions options, }) async {…}`  <sub>:164</sub>
    - `Future<MutationResponse> deleteCloudPrintJob(String jobId) async {…}`  <sub>:202</sub>

## infrastructure/native_command.dart

- `void clearInFlightNativeReads() => …`
  <sub>function · infrastructure/native_command.dart:61</sub>

## infrastructure/native_evaluation.dart

- `TeachingEvaluationRead decodeTeachingEvaluation( live.TeachingEvaluationResponse response, ) {…}`
  <sub>function · infrastructure/native_evaluation.dart:15</sub>
- `mixin NativeEvaluation implements TeachingEvaluationGateway`
  <sub>mixin · infrastructure/native_evaluation.dart:49</sub>
    - `Future<TeachingEvaluationRead> loadTeachingEvaluation({ bool forceRefresh = false, }) async {…}`  <sub>:53</sub>

## infrastructure/native_exercise.dart

- `mixin NativeExercise implements ExerciseGateway`
  <sub>mixin · infrastructure/native_exercise.dart:6</sub>
    - `Future<ExerciseRead> exerciseCounts() async {…}`  <sub>:9</sub>

## infrastructure/native_finance.dart

- `FinanceIncomeRead decodeFinanceIncomes(live.FinanceIncomeResponse response) {…}`
  <sub>function · infrastructure/native_finance.dart:7</sub>
- `mixin NativeFinance implements FinanceIncomeGateway`
  <sub>mixin · infrastructure/native_finance.dart:39</sub>
    - `Future<FinanceIncomeRead> loadFinanceIncomes() async {…}`  <sub>:43</sub>

## infrastructure/native_graduate.dart

- `mixin NativeGraduate` — Graduate academic portal reads (training report, courses, profile, credit map).
  <sub>mixin · infrastructure/native_graduate.dart:10</sub>
    - `Future<GraduateRead> graduatePart({ required bool report, required bool forceRefresh, }) => …`  <sub>:13</sub>
    - `Future<GraduateCreditMapRead> graduateCreditMap({ bool forceRefresh = false, }) async {…}`  <sub>:27</sub>

## infrastructure/native_homework_files.dart

- `mixin NativeHomeworkFiles implements BufferedHomeworkFilesGateway`
  <sub>mixin · infrastructure/native_homework_files.dart:17</sub>
    - `bool get offlineFastPath => …`  <sub>:19</sub>
    - `Future<HomeworkResponse> homework({bool forceRefresh = false}) => …`  <sub>:21</sub>
    - `Future<live.HomeworkDetailResponse> homeworkDetail( String assignmentId, { bool forceRefresh = false, }) => …`  <sub>:47</sub>
    - `Future<List<HomeworkPendingSubmission>> pendingHomeworkSubmissions({ String? assignmentId, }) async {…}`  <sub>:80</sub>
    - `Future<List<HomeworkCapabilityEvidence>> homeworkCapabilities( String assignmentId, ) async {…}`  <sub>:106</sub>
    - `Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId) async {…}`  <sub>:141</sub>
    - `Future<HomeworkFileReceipt> uploadHomeworkFile( String assignmentId, String name, Uint8List bytes, ) => …`  <sub>:171</sub>
    - `Future<HomeworkFileReceipt> uploadHomeworkFilePayload( String assignmentId, String name, UploadPayload payload, ) async {…}`  <sub>:178</sub>
    - `Future<MutationResponse> submitHomeworkFile(String handle) async {…}`  <sub>:211</sub>
    - `Future<MutationResponse> reconcileHomeworkFile(String handle) => …`  <sub>:223</sub>
    - `Future<HomeworkFileDownload> downloadHomeworkFile( String assignmentId, String attachmentId, ) async {…}`  <sub>:232</sub>

## infrastructure/native_learning.dart

- `CourseAnnouncementDetail decodeAnnouncementDetail( live.CourseAnnouncementDetailResponse r, ) {…}`
  <sub>function · infrastructure/native_learning.dart:42</sub>
- `LearningCapabilities decodeLearningCapabilities( live.LearningCapabilitiesResponse r, ) {…}`
  <sub>function · infrastructure/native_learning.dart:112</sub>
- `mixin NativeLearning`
  <sub>mixin · infrastructure/native_learning.dart:138</sub>

## infrastructure/native_library.dart

- `mixin NativeLibrary` — Library catalog, holdings, real-time occupancy, and seat-booking reads.
  <sub>mixin · infrastructure/native_library.dart:15</sub>
    - `Future<LibraryStatsRead> libraryStats({bool forceRefresh = false}) => …`  <sub>:16</sub>
    - `Future<BookPageRead> libraryBooks({ required String query, required int page, String sort = 'relevance', bool descending = true, }) => …`  <sub>:28</sub>
    - `Future<BookHoldingsRead> libraryHoldings(String bibId) async => …`  <sub>:49</sub>
    - `Future<LibraryVenuesResponse> libraryVenues({bool forceRefresh = false}) => …`  <sub>:54</sub>
    - `Future<LibraryAreasResponse> libraryAreas(String libraryId) => …`  <sub>:65</sub>
    - `Future<LibrarySlotsResponse> librarySlots(String areaId) => …`  <sub>:68</sub>
    - `Future<LibrarySeatsResponse> librarySeats({ required String areaId, required LibrarySlot slot, }) => …`  <sub>:71</sub>
    - `Future<LibraryBookingsResponse> libraryBookings({ bool forceRefresh = false, }) => …`  <sub>:84</sub>
    - `Future<live.LibraryHistoryResponse> libraryHistory( int page, { bool forceRefresh = false, }) => …`  <sub>:96</sub>
    - `Future<live.LibraryQrResolutionResponse> resolveLibraryQr(String raw) => …`  <sub>:103</sub>
    - `Future<live.MutationResponse> reserveLibrarySeat({ required String areaId, required String seatId, required LibrarySlot slot, }) => …`  <sub>:106</sub>
    - `Future<live.MutationResponse> performLibraryAction( String bookingId, String action, ) => …`  <sub>:114</sub>

## infrastructure/native_library_loans.dart

- `LibraryLoansRead decodeLibraryLoans(live.LibraryLoansResponse response) {…}` — Decode the business projection, never the school OPAC envelope.
  <sub>function · infrastructure/native_library_loans.dart:9</sub>
- `mixin NativeLibraryLoans`
  <sub>mixin · infrastructure/native_library_loans.dart:38</sub>
    - `String libraryLoansPortalUrl() => …`  <sub>:41</sub>
    - `Future<LibraryLoansRead> libraryLoans({int page = 1}) async {…}`  <sub>:44</sub>

## infrastructure/native_mirror_service.dart

- `final class NativeMirrorService` — Live FRB adapter assembled from focused per-domain native mixins.
  <sub>class · infrastructure/native_mirror_service.dart:42</sub>

## infrastructure/native_navigation_links.dart

- `class NativeNavigationLinks` — Bridges Android App Shortcuts, home-screen widget taps, and notification
  <sub>class · infrastructure/native_navigation_links.dart:8</sub>
    - `static final shared = NativeNavigationLinks._();`  <sub>:20</sub>
    - `Stream<String> get destinations => …`  <sub>:24</sub>
    - `Future<String?> takeInitialDestination() async {…}`  <sub>:26</sub>

## infrastructure/native_network_account.dart

- `NetworkAccountRead decodeNetworkAccount(live.NetworkAccountResponse response) {…}`
  <sub>function · infrastructure/native_network_account.dart:10</sub>
- `mixin NativeNetworkAccount implements NetworkAccountGateway`
  <sub>mixin · infrastructure/native_network_account.dart:43</sub>
    - `Future<NetworkAccountRead> loadNetworkAccount() async {…}`  <sub>:47</sub>

## infrastructure/native_reminder_planning.dart

- `mixin NativeReminderPlanning implements ReminderPlanningGateway` — Pure Rust command; does not initialize the network runtime.
  <sub>mixin · infrastructure/native_reminder_planning.dart:6</sub>
    - `Future<ExtendedReminderPlans> planReminders({ required List<CourseReminderSeed> courses, required List<TaskReminderSeed> tasks, required int nowMillis, }) async {…}`  <sub>:8</sub>
    - `ExtendedReminderPlans planCheckinHomeworkReminders({ required List<CheckInReminderSeed> checkin, required List<HomeworkReminderSeed> homework, required int nowMillis, }) {…}`  <sub>:56</sub>

## infrastructure/native_reminder_platform.dart

- `class NativeReminderPlatform`
  <sub>class · infrastructure/native_reminder_platform.dart:6</sub>
    - `const NativeReminderPlatform();`  <sub>:8</sub>
    - `static const channel = MethodChannel('cn.edu.buaa.ginkgo/reminders');`  <sub>:10</sub>
    - `Future<void> replace(List<Map<String, Object>> plans) async {…}`  <sub>:13</sub>
    - `Future<void> synchronize({ required String owner, required bool checkin, required bool homework, required Set<String> groups, required List<Map<String, Object>> plans, }) async {…}`  <sub>:21</sub>
    - `Future<void> clearOwner(String owner) async {…}`  <sub>:39</sub>

## infrastructure/native_saved_credential.dart

- `mixin NativeSavedCredential implements SavedCredentialGateway`
  <sub>mixin · infrastructure/native_saved_credential.dart:5</sub>
    - `Future<SavedCredential?> savedCredential() async {…}`  <sub>:7</sub>

## infrastructure/native_school_rules.dart

- `class NativeSchoolRules implements SchoolRules` — The domain rules through the bridge. Pure commands, no session or network.
  <sub>class · infrastructure/native_school_rules.dart:10</sub>
    - `const NativeSchoolRules();`  <sub>:11</sub>
    - `HomeworkDeadlineStatus homeworkDeadline(String? dueAt, DateTime now) => …`  <sub>:14</sub>
    - `bool checkinWindowOpen( String date, String beginsAt, String endsAt, DateTime now, ) => …`  <sub>:21</sub>

## infrastructure/native_upload_buffer.dart

- `mixin NativeUploadBuffers implements UploadBufferFactory`
  <sub>mixin · infrastructure/native_upload_buffer.dart:6</sub>
    - `Future<UploadSink> startUpload(int size) async {…}`  <sub>:10</sub>
- `final class NativeUploadSink implements UploadSink`
  <sub>class · infrastructure/native_upload_buffer.dart:19</sub>
    - `Future<void> append(int offset, Uint8List chunk) async {…}`  <sub>:24</sub>
    - `void dispose() => …`  <sub>:35</sub>

## infrastructure/notices_decode.dart

- `NoticesRead decodeNotices(live.NoticesResponse response) {…}` — Native and demo both cross the bridge as the same typed DTO, so they share
  <sub>function · infrastructure/notices_decode.dart:7</sub>

## infrastructure/offline_cache_store.dart

- `class OfflineSessionHint` — Lightweight pointer to the last signed-in account for 0ms offline-first
  <sub>class · infrastructure/offline_cache_store.dart:15</sub>
    - `const OfflineSessionHint({required this.account, this.name, this.route});`  <sub>:16</sub>
    - `SessionResponse toPlaceholderSession() => …`  <sub>:22</sub>
- `class OfflineCacheStore` — Account-isolated read-only disk cache for core daily snapshots (schedule,
  <sub>class · infrastructure/offline_cache_store.dart:34</sub>
    - `static final shared = OfflineCacheStore();`  <sub>:38</sub>
    - `final Future<Directory> Function() _supportDirectory;`  <sub>:42</sub>
    - `Future<OfflineSessionHint?> readSessionHint() => …`  <sub>:193</sub>
    - `Future<void> saveSessionHint(OfflineSessionHint hint) => …`  <sub>:217</sub>
    - `Future<void> clearSessionHint() => …`  <sub>:229</sub>
    - `Future<void> releaseCachedData() => …` — Clear only decoded data, in commit order. A write already in progress  <sub>:238</sub>
    - `Future<void> clearAccount(String? account) => …`  <sub>:243</sub>
    - `Future<void> saveToday(String account, TodayResponse value) {…}`  <sub>:260</sub>
    - `Future<TodayResponse?> readToday( String account, { FailureCode? attachFailure, }) => …`  <sub>:267</sub>
    - `Future<void> saveSchedule( String account, ScheduleResponse value, { String? requestedTermId, int? requestedWeek, }) {…}`  <sub>:275</sub>
    - `Future<ScheduleResponse?> readSchedule( String account, { String? termId, int? week, FailureCode? attachFailure, }) => …`  <sub>:333</sub>
    - `Future<void> saveHomework(String account, HomeworkResponse value) {…}`  <sub>:367</sub>
    - `Future<HomeworkResponse?> readHomework( String account, { FailureCode? attachFailure, }) => …`  <sub>:376</sub>

## infrastructure/offline_snapshot_batch.dart

- `class OfflineSnapshotBatch` — Adjacent edits on one account, committed as a single atomic snapshot.
  <sub>class · infrastructure/offline_snapshot_batch.dart:2</sub>
    - `final List<void Function(Map<String, Object?>)> updates;`  <sub>:6</sub>
    - `Map<String, Object?>? merge(Map<String, Object?>? previous) {…}`  <sub>:9</sub>

## infrastructure/reminder_store.dart

- `class FileReminderStore implements ReminderStore` — Stores the existing account-digest-named reminder document atomically.
  <sub>class · infrastructure/reminder_store.dart:12</sub>
    - `final Future<Directory> Function() _directory;`  <sub>:20</sub>
    - `Future<String?> read() => …`  <sub>:31</sub>
    - `Future<void> write(String data) => …`  <sub>:37</sub>

## infrastructure/serial_reminder_platform.dart

- `class SerialReminderPlatform` — Orders replacements across controller generations sharing one scheduler.
  <sub>class · infrastructure/serial_reminder_platform.dart:5</sub>
    - `Future<void> replace(List<Map<String, Object>> plans) {…}`  <sub>:19</sub>
    - `Future<void> synchronize({ required String owner, required bool checkin, required bool homework, required Set<String> groups, required List<Map<String, Object>> plans, }) {…}`  <sub>:25</sub>
    - `Future<void> clearOwner(String owner) {…}`  <sub>:49</sub>

## infrastructure/shuttle_decode.dart

- `ShuttleTimetableRead decodeShuttleTimetable( live.ShuttleTimetableResponse response, ) {…}`
  <sub>function · infrastructure/shuttle_decode.dart:5</sub>

## infrastructure/support_directory.dart

- `Future<Directory> resolveSupportDirectory() => …` — The display settings and offline hint start together. Share the platform
  <sub>function · infrastructure/support_directory.dart:10</sub>

## infrastructure/task_storage.dart

- `Future<String> localTasksStorageRoot() async => …` — Platform-specific location for the Rust local task store.
  <sub>function · infrastructure/task_storage.dart:4</sub>

## infrastructure/widget_sync.dart

- `Future<void> syncTodayScheduleWidget(TodayResponse value) async {…}` — Pushes the active account's today courses to the Android home-screen widget.
  <sub>function · infrastructure/widget_sync.dart:13</sub>
- `Future<void> syncScheduleWeekWidget(ScheduleResponse data) async {…}` — Pushes the loaded week's per-day courses so the Android widget can roll over
  <sub>function · infrastructure/widget_sync.dart:24</sub>
- `Future<void> clearScheduleWidget() async {…}`
  <sub>function · infrastructure/widget_sync.dart:33</sub>
