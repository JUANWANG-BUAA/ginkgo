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
- [features/bhpan/bhpan_transfer_controller.dart](#featuresbhpanbhpantransfercontrollerdart) (1)
- [features/bhpan/bhpan_widgets.dart](#featuresbhpanbhpanwidgetsdart) (5)

## features/bhpan/bhpan_controller.dart

- `enum BhpanViewTab { files, search, share }`
  <sub>enum · features/bhpan/bhpan_controller.dart:11</sub>
- `class BhpanController extends SafeChangeNotifier` — Manages BUAA Cloud Drive browsing, sorting, full-disk search, active
  <sub>class · features/bhpan/bhpan_controller.dart:15</sub>
    - `BhpanViewTab get tab => …`  <sub>:55</sub>
    - `BhpanRootKind get rootKind => …`  <sub>:56</sub>
    - `BhpanQuota? get quota => …`  <sub>:57</sub>
    - `bool get loadingQuota => …`  <sub>:58</sub>
    - `FailureCode? get quotaFailure => …`  <sub>:59</sub>
    - `List<BhpanBreadcrumb> get breadcrumbs => …`  <sub>:61</sub>
    - `BhpanBreadcrumb? get currentFolder => …`  <sub>:62</sub>
    - `BhpanDirListing? get listing => …`  <sub>:64</sub>
    - `bool get loadingDir => …`  <sub>:65</sub>
    - `FailureCode? get dirFailure => …`  <sub>:66</sub>
    - `BhpanSortField get sortField => …`  <sub>:67</sub>
    - `bool get sortAscending => …`  <sub>:68</sub>
    - `String get localFilter => …`  <sub>:69</sub>
    - `String get searchQuery => …`  <sub>:71</sub>
    - `bool get searchInCurrentFolder => …`  <sub>:72</sub>
    - `BhpanSearchResult? get searchResult => …`  <sub>:73</sub>
    - `bool get searching => …`  <sub>:74</sub>
    - `FailureCode? get searchFailure => …`  <sub>:75</sub>
    - `BhpanReceivedShare? get activeShare => …`  <sub>:78</sub>
    - `List<BhpanBreadcrumb> get shareBreadcrumbs => …`  <sub>:79</sub>
    - `BhpanBreadcrumb? get currentShareFolder => …`  <sub>:80</sub>
    - `BhpanDirListing? get shareListing => …`  <sub>:81</sub>
    - `bool get loadingShare => …`  <sub>:82</sub>
    - `String? get shareError => …`  <sub>:83</sub>
    - `bool get sharePasswordRequired => …`  <sub>:84</sub>
    - `String? get pendingShareId => …`  <sub>:85</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:87</sub>
    - `bool get hasRunningTransfer => …`  <sub>:88</sub>
    - `bool get mutating => …`  <sub>:89</sub>
    - `MutationResponse? get mutationNotice => …`  <sub>:90</sub>
    - `bool get canWriteCurrentFolder {…}`  <sub>:92</sub>
    - `List<BhpanItem> get visibleItems => …`  <sub>:100</sub>
    - `List<BhpanItem> get visibleShareItems => …`  <sub>:102</sub>
    - `void selectTab(BhpanViewTab next) {…}`  <sub>:122</sub>
    - `void setLocalFilter(String value) {…}`  <sub>:128</sub>
    - `void setSort(BhpanSortField field) {…}`  <sub>:134</sub>
    - `void setSearchInCurrentFolder(bool scoped) => …`  <sub>:144</sub>
    - `void clearMutationNotice() {…}`  <sub>:147</sub>
    - `void reportLocalNotice(MutationResponse response) {…}`  <sub>:153</sub>
    - `Future<void> refreshActiveShareFolder() => …`  <sub>:158</sub>
    - `void dismissCompletedTransfer() {…}`  <sub>:160</sub>
    - `void cancelActiveTransfer() => …`  <sub>:167</sub>
    - `Future<void> initialize() async {…}`  <sub>:169</sub>
    - `Future<void> loadQuota() async {…}`  <sub>:174</sub>
    - `Future<void> selectRootKind(BhpanRootKind kind, {bool force = false}) async {…}`  <sub>:199</sub>
    - `Future<void> refreshCurrentDirectory() async {…}`  <sub>:245</sub>
    - `Future<void> enterFolder(BhpanItem folder) async {…}`  <sub>:267</sub>
    - `Future<void> navigateToBreadcrumb(int index) async {…}`  <sub>:277</sub>
    - `Future<void> navigateUp() async {…}`  <sub>:285</sub>
    - `Future<void> openFolderFromSearch(BhpanItem folder) async {…}`  <sub>:290</sub>
    - `bool get isMutationRedundantWithTransfer {…}`  <sub>:308</sub>
    - `void updateTransferOutcome({ required BhpanTransferPhase phase, required String message, }) => …`  <sub>:317</sub>
    - `Future<void> runSearch(String query) => …`  <sub>:350</sub>
    - `Future<void> openShareInput(String rawInput, {String? password}) => …`  <sub>:353</sub>
    - `Future<void> openShareById(String shareId, {String? password}) => …`  <sub>:355</sub>
    - `Future<void> enterShareFolder(BhpanItem folder) => …`  <sub>:357</sub>
    - `Future<void> navigateShareBreadcrumb(int index) => …`  <sub>:359</sub>
    - `void closeActiveShare() => …`  <sub>:361</sub>
    - `Future<BhpanDirSizeRead> statItem(BhpanItem item) async {…}`  <sub>:363</sub>
    - `Future<List<BhpanItem>> loadPersonalFolderDestinations() async {…}`  <sub>:375</sub>
    - `Future<MutationResponse> createFolder(String name) async {…}`  <sub>:395</sub>
    - `Future<MutationResponse> renameItem(BhpanItem item, String newName) async {…}`  <sub>:410</sub>
    - `Future<MutationResponse> moveItem(BhpanItem item, String destParentId) async {…}`  <sub>:428</sub>
    - `Future<MutationResponse> copyItem( BhpanItem item, String destParentId, { bool fromShare = false, }) async {…}`  <sub>:442</sub>
    - `Future<MutationResponse> deleteItem(BhpanItem item) async {…}`  <sub>:462</sub>
    - `Future<MutationResponse> uploadFile({ required String name, required Uint8List bytes, String? targetFolderId, BhpanScope? targetScope, }) async {…}`  <sub>:473</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) => …`  <sub>:509</sub>
    - `void dispose() {…}`  <sub>:546</sub>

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
  <sub>class · features/bhpan/bhpan_page_actions.dart:17</sub>
    - `final BhpanController Function() currentController;`  <sub>:28</sub>
    - `final bool Function(BhpanController controller) isCurrent;`  <sub>:29</sub>
    - `final Future<void> Function(BuildContext context, XFile file)? onSendToCloudPrint;`  <sub>:32</sub>
    - `Future<void> createFolder() async {…}`  <sub>:37</sub>
    - `Future<void> uploadToFolder({ String? targetFolderId, BhpanScope? targetScope, }) async {…}`  <sub>:57</sub>
    - `Future<void> openItemActions(BhpanItem item) async {…}`  <sub>:168</sub>
    - `Future<void> pickFolderAndCopy( BhpanItem item, { required bool fromShare, }) async {…}`  <sub>:370</sub>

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
    - `Future<void> openById(String shareId, {String? password}) async {…}`  <sub>:52</sub>
    - `Future<void> enterFolder(BhpanItem folder) async {…}`  <sub>:114</sub>
    - `Future<void> navigateBreadcrumb(int index) async {…}`  <sub>:132</sub>
    - `Future<void> refreshCurrentFolder() async {…}`  <sub>:144</sub>
    - `void close() {…}`  <sub>:179</sub>
    - `void dispose() {…}`  <sub>:192</sub>

## features/bhpan/bhpan_share_section.dart

- `class BhpanShareSection extends StatefulWidget` — Received share link opener and isolated share folder browser.
  <sub>class · features/bhpan/bhpan_share_section.dart:13</sub>
    - `const BhpanShareSection({ super.key, required this.controller, this.canSaveToPersonal = true, this.canUpload = true, required this.onItemMore, required this.onSaveShareRoot, required this.onUploadToShare, });`  <sub>:14</sub>
    - `State<BhpanShareSection> createState() => …`  <sub>:32</sub>

## features/bhpan/bhpan_sheets.dart

- `enum BhpanItemAction`
  <sub>enum · features/bhpan/bhpan_sheets.dart:14</sub>
- `Future<BhpanItemAction?> showBhpanItemActionSheet( BuildContext context, { required BhpanItem item, bool canDownload = true, required bool canWritePersonal, required bool canSendToCloudPrint, required bool canSaveShare, }) {…}`
  <sub>function · features/bhpan/bhpan_sheets.dart:94</sub>
- `Future<String?> showBhpanNameDialog( BuildContext context, { required String title, required String placeholder, required String actionLabel, String initialValue = '', }) async {…}` — Prompts for a validated folder or file name with inline validation error.
  <sub>function · features/bhpan/bhpan_sheets.dart:162</sub>
- `Future<BhpanItem?> showBhpanFolderPickerSheet( BuildContext context, { required String title, required List<BhpanItem> folders, String? excludedId, }) {…}` — Lets the user choose a personal destination folder for Move / Copy / Save.
  <sub>function · features/bhpan/bhpan_sheets.dart:242</sub>
- `class BhpanUploadChoice` — Upload chooser: picks local device files or (in synthetic demo mode) lets
  <sub>class · features/bhpan/bhpan_sheets.dart:293</sub>
- `Future<BhpanUploadChoice?> showBhpanUploadSourceSheet( BuildContext context, { required bool canPickLocal, required bool isSyntheticDemo, bool isShareTarget = false, }) {…}`
  <sub>function · features/bhpan/bhpan_sheets.dart:311</sub>

## features/bhpan/bhpan_transfer_controller.dart

- `class BhpanTransferController extends SafeChangeNotifier` — Manages single-flight in-memory upload/download progress and cancellation
  <sub>class · features/bhpan/bhpan_transfer_controller.dart:56</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:65</sub>
    - `bool get hasRunningTransfer => …`  <sub>:66</sub>
    - `void dismissCompleted() {…}`  <sub>:69</sub>
    - `void updateTransferOutcome({ required BhpanTransferPhase phase, required String message, }) {…}`  <sub>:75</sub>
    - `void cancelActive() {…}`  <sub>:87</sub>
    - `Future<MutationResponse> uploadFile({ required String folderId, required BhpanScope scope, required String name, required Uint8List bytes, }) async {…}`  <sub>:99</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) async {…}`  <sub>:198</sub>
    - `void dispose() {…}`  <sub>:260</sub>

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
