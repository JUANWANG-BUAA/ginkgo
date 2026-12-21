# Flutter 功能域：bhpan

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/bhpan/` 的页面、域内组件与模型。

## 目录

- [features/bhpan/bhpan_controller.dart](#featuresbhpanbhpancontrollerdart) (2)
- [features/bhpan/bhpan_detail_sheet.dart](#featuresbhpanbhpandetailsheetdart) (1)
- [features/bhpan/bhpan_files_section.dart](#featuresbhpanbhpanfilessectiondart) (1)
- [features/bhpan/bhpan_page.dart](#featuresbhpanbhpanpagedart) (1)
- [features/bhpan/bhpan_page_actions.dart](#featuresbhpanbhpanpageactionsdart) (1)
- [features/bhpan/bhpan_search_controller.dart](#featuresbhpanbhpansearchcontrollerdart) (1)
- [features/bhpan/bhpan_search_section.dart](#featuresbhpanbhpansearchsectiondart) (1)
- [features/bhpan/bhpan_share_controller.dart](#featuresbhpanbhpansharecontrollerdart) (1)
- [features/bhpan/bhpan_share_section.dart](#featuresbhpanbhpansharesectiondart) (1)
- [features/bhpan/bhpan_sheets.dart](#featuresbhpanbhpansheetsdart) (6)
- [features/bhpan/bhpan_transfer_controller.dart](#featuresbhpanbhpantransfercontrollerdart) (3)
- [features/bhpan/bhpan_widgets.dart](#featuresbhpanbhpanwidgetsdart) (5)

## features/bhpan/bhpan_controller.dart

- `enum BhpanViewTab { files, search, share }`
  <sub>enum · features/bhpan/bhpan_controller.dart:14</sub>
- `class BhpanController extends SafeChangeNotifier` — Manages BUAA Cloud Drive browsing, sorting, full-disk search, active
  <sub>class · features/bhpan/bhpan_controller.dart:18</sub>
    - `BhpanViewTab get tab => …`  <sub>:60</sub>
    - `BhpanRootKind get rootKind => …`  <sub>:61</sub>
    - `BhpanQuota? get quota => …`  <sub>:62</sub>
    - `bool get loadingQuota => …`  <sub>:63</sub>
    - `FailureCode? get quotaFailure => …`  <sub>:64</sub>
    - `List<BhpanBreadcrumb> get breadcrumbs => …`  <sub>:66</sub>
    - `BhpanBreadcrumb? get currentFolder => …`  <sub>:67</sub>
    - `BhpanDirListing? get listing => …`  <sub>:69</sub>
    - `bool get loadingDir => …`  <sub>:70</sub>
    - `FailureCode? get dirFailure => …`  <sub>:71</sub>
    - `BhpanSortField get sortField => …`  <sub>:72</sub>
    - `bool get sortAscending => …`  <sub>:73</sub>
    - `String get localFilter => …`  <sub>:74</sub>
    - `String get searchQuery => …`  <sub>:76</sub>
    - `bool get searchInCurrentFolder => …`  <sub>:77</sub>
    - `BhpanSearchResult? get searchResult => …`  <sub>:78</sub>
    - `bool get searching => …`  <sub>:79</sub>
    - `FailureCode? get searchFailure => …`  <sub>:80</sub>
    - `BhpanReceivedShare? get activeShare => …`  <sub>:83</sub>
    - `List<BhpanBreadcrumb> get shareBreadcrumbs => …`  <sub>:84</sub>
    - `BhpanBreadcrumb? get currentShareFolder => …`  <sub>:85</sub>
    - `BhpanDirListing? get shareListing => …`  <sub>:86</sub>
    - `bool get loadingShare => …`  <sub>:87</sub>
    - `String? get shareError => …`  <sub>:88</sub>
    - `bool get sharePasswordRequired => …`  <sub>:89</sub>
    - `String? get pendingShareId => …`  <sub>:90</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:92</sub>
    - `bool get hasRunningTransfer => …`  <sub>:93</sub>
    - `bool get mutating => …`  <sub>:94</sub>
    - `MutationResponse? get mutationNotice => …`  <sub>:95</sub>
    - `bool get canWriteCurrentFolder {…}`  <sub>:97</sub>
    - `List<BhpanItem> get visibleItems => …`  <sub>:105</sub>
    - `List<BhpanItem> get visibleShareItems => …`  <sub>:108</sub>
    - `void selectTab(BhpanViewTab next) {…}`  <sub>:128</sub>
    - `void setLocalFilter(String value) {…}`  <sub>:134</sub>
    - `void setSort(BhpanSortField field) {…}`  <sub>:140</sub>
    - `void setSearchInCurrentFolder(bool scoped) => …`  <sub>:150</sub>
    - `void clearMutationNotice() {…}`  <sub>:153</sub>
    - `void reportLocalNotice(MutationResponse response) {…}`  <sub>:159</sub>
    - `Future<void> refreshActiveShareFolder() => …`  <sub>:164</sub>
    - `void dismissCompletedTransfer() {…}`  <sub>:167</sub>
    - `void cancelActiveTransfer() => …`  <sub>:174</sub>
    - `Future<void> initialize() async {…}`  <sub>:176</sub>
    - `Future<void> loadQuota() async {…}`  <sub>:181</sub>
    - `Future<void> selectRootKind(BhpanRootKind kind, {bool force = false}) async {…}`  <sub>:206</sub>
    - `Future<void> refreshCurrentDirectory() async {…}`  <sub>:252</sub>
    - `Future<void> enterFolder(BhpanItem folder) async {…}`  <sub>:274</sub>
    - `Future<void> navigateToBreadcrumb(int index) async {…}`  <sub>:284</sub>
    - `Future<void> navigateUp() async {…}`  <sub>:292</sub>
    - `Future<void> openFolderFromSearch(BhpanItem folder) async {…}`  <sub>:297</sub>
    - `bool get isMutationRedundantWithTransfer {…}`  <sub>:315</sub>
    - `void updateTransferOutcome({ required BhpanTransferPhase phase, required String message, }) => …`  <sub>:324</sub>
    - `Future<void> runSearch(String query) => …`  <sub>:364</sub>
    - `Future<void> openShareInput(String rawInput, {String? password}) => …`  <sub>:367</sub>
    - `Future<void> openShareById(String shareId, {String? password}) => …`  <sub>:369</sub>
    - `Future<void> enterShareFolder(BhpanItem folder) => …`  <sub>:371</sub>
    - `Future<void> navigateShareBreadcrumb(int index) => …`  <sub>:373</sub>
    - `void closeActiveShare() => …`  <sub>:375</sub>
    - `Future<BhpanDirSizeRead> statItem(BhpanItem item) async {…}`  <sub>:377</sub>
    - `Future<List<BhpanItem>> loadPersonalFolderDestinations() async {…}`  <sub>:389</sub>
    - `Future<MutationResponse> createFolder(String name) async {…}`  <sub>:409</sub>
    - `Future<MutationResponse> renameItem(BhpanItem item, String newName) async {…}`  <sub>:427</sub>
    - `Future<MutationResponse> moveItem(BhpanItem item, String destParentId) async {…}`  <sub>:445</sub>
    - `Future<MutationResponse> copyItem( BhpanItem item, String destParentId, { bool fromShare = false, }) async {…}`  <sub>:459</sub>
    - `bool deleteBlocked(String id) => …`  <sub>:479</sub>
    - `Future<MutationResponse> deleteItem(BhpanItem item) async {…}`  <sub>:481</sub>
    - `Future<MutationResponse> uploadFile({ required String name, required Uint8List bytes, String? targetFolderId, BhpanScope? targetScope, }) async {…}`  <sub>:498</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) => …`  <sub>:545</sub>
    - `void dispose() {…}`  <sub>:582</sub>

## features/bhpan/bhpan_detail_sheet.dart

- `Future<void> showBhpanDetailSheet( BuildContext context, { required BhpanController controller, required BhpanItem item, }) => …` — Shows item metadata and lazily queries `dir/size` statistics.
  <sub>function · features/bhpan/bhpan_detail_sheet.dart:11</sub>

## features/bhpan/bhpan_files_section.dart

- `class BhpanFilesSection extends StatefulWidget` — Main file-browser tab: document library switch, storage quota, folder
  <sub>class · features/bhpan/bhpan_files_section.dart:14</sub>
    - `const BhpanFilesSection({ super.key, required this.controller, this.canUpload = true, required this.onCreateFolder, required this.onUploadFile, required this.onItemMore, });`  <sub>:15</sub>
    - `State<BhpanFilesSection> createState() => …`  <sub>:31</sub>

## features/bhpan/bhpan_page.dart

- `class BhpanPage extends StatefulWidget` — BUAA Cloud Drive workbench: multi-library browsing, real-time storage quota,
  <sub>class · features/bhpan/bhpan_page.dart:27</sub>
    - `const BhpanPage({ super.key, this.gateway, this.onSendToCloudPrint, this.officialLinks, this.platformActions = const PlatformActions(), this.route, this.isDemo = false, });`  <sub>:28</sub>
    - `final Future<void> Function(BuildContext context, XFile file)? onSendToCloudPrint;`  <sub>:39</sub>
    - `State<BhpanPage> createState() => …`  <sub>:47</sub>

## features/bhpan/bhpan_page_actions.dart

- `class BhpanPageActions` — Orchestrates modal dialogs and local file I/O actions for [BhpanPage].
  <sub>class · features/bhpan/bhpan_page_actions.dart:18</sub>
    - `final BhpanController Function() currentController;`  <sub>:29</sub>
    - `final bool Function(BhpanController controller) isCurrent;`  <sub>:30</sub>
    - `final Future<void> Function(BuildContext context, XFile file)? onSendToCloudPrint;`  <sub>:33</sub>
    - `Future<void> createFolder() async {…}`  <sub>:39</sub>
    - `Future<void> uploadToFolder({ String? targetFolderId, BhpanScope? targetScope, }) async {…}`  <sub>:59</sub>
    - `Future<void> openItemActions(BhpanItem item) async {…}`  <sub>:228</sub>
    - `Future<void> pickFolderAndCopy( BhpanItem item, { required bool fromShare, }) async {…}`  <sub>:429</sub>

## features/bhpan/bhpan_search_controller.dart

- `class BhpanSearchController extends SafeChangeNotifier` — Manages full-disk and folder-scoped search queries with generation fencing
  <sub>class · features/bhpan/bhpan_search_controller.dart:7</sub>
    - `String get query => …`  <sub>:19</sub>
    - `bool get inCurrentFolder => …`  <sub>:20</sub>
    - `BhpanSearchResult? get result => …`  <sub>:21</sub>
    - `bool get searching => …`  <sub>:22</sub>
    - `FailureCode? get failure => …`  <sub>:23</sub>
    - `void setInCurrentFolder(bool scoped) {…}`  <sub>:25</sub>
    - `Future<void> run(String rawQuery, {String? currentFolderId}) async {…}`  <sub>:31</sub>
    - `void dispose() {…}`  <sub>:74</sub>

## features/bhpan/bhpan_search_section.dart

- `class BhpanSearchSection extends StatefulWidget` — Full-disk & folder-scoped file search tab (`ecosearch/v1/file-search`).
  <sub>class · features/bhpan/bhpan_search_section.dart:11</sub>
    - `const BhpanSearchSection({ super.key, required this.controller, required this.onItemMore, this.onOpenFolder, });`  <sub>:12</sub>
    - `State<BhpanSearchSection> createState() => …`  <sub>:24</sub>

## features/bhpan/bhpan_share_controller.dart

- `class BhpanShareSessionController extends SafeChangeNotifier` — Isolated controller for received share link parsing and directory browsing.
  <sub>class · features/bhpan/bhpan_share_controller.dart:9</sub>
    - `BhpanReceivedShare? get activeShare => …`  <sub>:23</sub>
    - `List<BhpanBreadcrumb> get breadcrumbs => …`  <sub>:24</sub>
    - `BhpanBreadcrumb? get currentFolder => …`  <sub>:25</sub>
    - `BhpanDirListing? get listing => …`  <sub>:27</sub>
    - `bool get loading => …`  <sub>:28</sub>
    - `String? get error => …`  <sub>:29</sub>
    - `bool get passwordRequired => …`  <sub>:30</sub>
    - `String? get pendingShareId => …`  <sub>:31</sub>
    - `Future<void> openInput(String rawInput, {String? password}) async {…}`  <sub>:33</sub>
    - `Future<void> openById(String shareId, {String? password}) async {…}`  <sub>:53</sub>
    - `Future<void> enterFolder(BhpanItem folder) async {…}`  <sub>:117</sub>
    - `Future<void> navigateBreadcrumb(int index) async {…}`  <sub>:135</sub>
    - `Future<void> refreshCurrentFolder() async {…}`  <sub>:147</sub>
    - `void close() {…}`  <sub>:180</sub>
    - `void dispose() {…}`  <sub>:193</sub>

## features/bhpan/bhpan_share_section.dart

- `class BhpanShareSection extends StatefulWidget` — Received share link opener and isolated share folder browser.
  <sub>class · features/bhpan/bhpan_share_section.dart:13</sub>
    - `const BhpanShareSection({ super.key, required this.controller, this.canSaveToPersonal = true, this.canUpload = true, required this.onItemMore, required this.onSaveShareRoot, required this.onUploadToShare, });`  <sub>:14</sub>
    - `State<BhpanShareSection> createState() => …`  <sub>:32</sub>

## features/bhpan/bhpan_sheets.dart

- `enum BhpanItemAction`
  <sub>enum · features/bhpan/bhpan_sheets.dart:14</sub>
- `Future<BhpanItemAction?> showBhpanItemActionSheet( BuildContext context, { required BhpanItem item, bool canDownload = true, bool pendingDelete = false, required bool canWritePersonal, required bool canSendToCloudPrint, required bool canSaveShare, }) {…}`
  <sub>function · features/bhpan/bhpan_sheets.dart:94</sub>
- `Future<String?> showBhpanNameDialog( BuildContext context, { required String title, required String placeholder, required String actionLabel, String initialValue = '', }) => …` — Prompts for a validated folder or file name with inline validation error.
  <sub>function · features/bhpan/bhpan_sheets.dart:165</sub>
- `Future<BhpanItem?> showBhpanFolderPickerSheet( BuildContext context, { required String title, required List<BhpanItem> folders, String? excludedId, }) {…}` — Lets the user choose a personal destination folder for Move / Copy / Save.
  <sub>function · features/bhpan/bhpan_sheets.dart:271</sub>
- `class BhpanUploadChoice` — Upload chooser: picks local device files or (in synthetic demo mode) lets
  <sub>class · features/bhpan/bhpan_sheets.dart:322</sub>
- `Future<BhpanUploadChoice?> showBhpanUploadSourceSheet( BuildContext context, { required bool canPickLocal, required bool isSyntheticDemo, bool isShareTarget = false, }) {…}`
  <sub>function · features/bhpan/bhpan_sheets.dart:340</sub>

## features/bhpan/bhpan_transfer_controller.dart

- `typedef BhpanUploadMetadata = ({int size, DateTime? modified});`
  <sub>typedef · features/bhpan/bhpan_transfer_controller.dart:11</sub>
- `Future<BhpanUploadMetadata> inspectBhpanUpload(XFile file) async {…}` — Capture the whole selection before confirmation, including files that
  <sub>function · features/bhpan/bhpan_transfer_controller.dart:15</sub>
- `class BhpanTransferController extends SafeChangeNotifier` — Manages single-flight in-memory upload/download progress and cancellation
  <sub>class · features/bhpan/bhpan_transfer_controller.dart:66</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:75</sub>
    - `bool get hasRunningTransfer => …`  <sub>:76</sub>
    - `void dismissCompleted() {…}`  <sub>:79</sub>
    - `void updateTransferOutcome({ required BhpanTransferPhase phase, required String message, }) {…}`  <sub>:85</sub>
    - `void cancelActive() {…}`  <sub>:94</sub>
    - `Future<MutationResponse> uploadFile({ required String folderId, required BhpanScope scope, required String name, required Uint8List bytes, }) async {…}`  <sub>:106</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) async {…}`  <sub>:207</sub>
    - `void dispose() {…}`  <sub>:269</sub>

## features/bhpan/bhpan_widgets.dart

- `class BhpanQuotaCard extends StatelessWidget` — Displays real-time personal cloud storage usage bar cleanly inline.
  <sub>class · features/bhpan/bhpan_widgets.dart:11</sub>
    - `const BhpanQuotaCard({ super.key, required this.quota, required this.loading, this.failure, this.onRetry, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>
- `class BhpanTransferBanner extends StatelessWidget` — Active upload/download progress card with cancel / dismiss controls.
  <sub>class · features/bhpan/bhpan_widgets.dart:100</sub>
    - `const BhpanTransferBanner({ super.key, required this.task, required this.onCancel, required this.onDismiss, });`  <sub>:101</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:113</sub>
- `class BhpanMutationBanner extends StatelessWidget` — Displays the last mutation result with clear distinction between accepted,
  <sub>class · features/bhpan/bhpan_widgets.dart:242</sub>
    - `const BhpanMutationBanner({ super.key, required this.response, required this.onDismiss, });`  <sub>:243</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:253</sub>
- `class BhpanBreadcrumbBar extends StatefulWidget` — Auto-scrolling breadcrumb strip shared between file browser and share views.
  <sub>class · features/bhpan/bhpan_widgets.dart:334</sub>
    - `const BhpanBreadcrumbBar({ super.key, required this.breadcrumbs, required this.onSelect, this.onNavigateUp, this.keyPrefix = 'bhpan-crumb', this.navUpKey, });`  <sub>:335</sub>
    - `State<BhpanBreadcrumbBar> createState() => …`  <sub>:351</sub>
- `class BhpanItemTile extends StatelessWidget` — Renders one folder or file row with file-type iconography, metadata, and
  <sub>class · features/bhpan/bhpan_widgets.dart:447</sub>
    - `const BhpanItemTile({ super.key, required this.item, this.subtitleOverride, this.onTap, required this.onMore, });`  <sub>:448</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:495</sub>
