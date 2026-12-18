# Flutter 功能域：bhpan

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/bhpan/` 的页面、域内组件与模型。

## 目录

- [features/bhpan/bhpan_controller.dart](#featuresbhpanbhpancontrollerdart) (2)
- [features/bhpan/bhpan_files_section.dart](#featuresbhpanbhpanfilessectiondart) (1)
- [features/bhpan/bhpan_page.dart](#featuresbhpanbhpanpagedart) (1)
- [features/bhpan/bhpan_search_section.dart](#featuresbhpanbhpansearchsectiondart) (1)
- [features/bhpan/bhpan_share_controller.dart](#featuresbhpanbhpansharecontrollerdart) (1)
- [features/bhpan/bhpan_share_section.dart](#featuresbhpanbhpansharesectiondart) (1)
- [features/bhpan/bhpan_sheets.dart](#featuresbhpanbhpansheetsdart) (7)
- [features/bhpan/bhpan_transfer_controller.dart](#featuresbhpanbhpantransfercontrollerdart) (1)
- [features/bhpan/bhpan_widgets.dart](#featuresbhpanbhpanwidgetsdart) (4)

## features/bhpan/bhpan_controller.dart

- `enum BhpanViewTab { files, search, share }`
  <sub>enum · features/bhpan/bhpan_controller.dart:10</sub>
- `class BhpanController extends SafeChangeNotifier` — Manages BUAA Cloud Drive browsing, sorting, full-disk search, active
  <sub>class · features/bhpan/bhpan_controller.dart:14</sub>
    - `BhpanViewTab get tab => …`  <sub>:58</sub>
    - `BhpanRootKind get rootKind => …`  <sub>:59</sub>
    - `BhpanQuota? get quota => …`  <sub>:60</sub>
    - `bool get loadingQuota => …`  <sub>:61</sub>
    - `FailureCode? get quotaFailure => …`  <sub>:62</sub>
    - `List<BhpanBreadcrumb> get breadcrumbs => …`  <sub>:64</sub>
    - `BhpanBreadcrumb? get currentFolder => …`  <sub>:65</sub>
    - `BhpanDirListing? get listing => …`  <sub>:67</sub>
    - `bool get loadingDir => …`  <sub>:68</sub>
    - `FailureCode? get dirFailure => …`  <sub>:69</sub>
    - `BhpanSortField get sortField => …`  <sub>:70</sub>
    - `bool get sortAscending => …`  <sub>:71</sub>
    - `String get localFilter => …`  <sub>:72</sub>
    - `String get searchQuery => …`  <sub>:74</sub>
    - `bool get searchInCurrentFolder => …`  <sub>:75</sub>
    - `BhpanSearchResult? get searchResult => …`  <sub>:76</sub>
    - `bool get searching => …`  <sub>:77</sub>
    - `FailureCode? get searchFailure => …`  <sub>:78</sub>
    - `BhpanReceivedShare? get activeShare => …`  <sub>:81</sub>
    - `List<BhpanBreadcrumb> get shareBreadcrumbs => …`  <sub>:82</sub>
    - `BhpanBreadcrumb? get currentShareFolder => …`  <sub>:83</sub>
    - `BhpanDirListing? get shareListing => …`  <sub>:84</sub>
    - `bool get loadingShare => …`  <sub>:85</sub>
    - `String? get shareError => …`  <sub>:86</sub>
    - `bool get sharePasswordRequired => …`  <sub>:87</sub>
    - `String? get pendingShareId => …`  <sub>:88</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:90</sub>
    - `bool get hasRunningTransfer => …`  <sub>:91</sub>
    - `bool get mutating => …`  <sub>:92</sub>
    - `MutationResponse? get mutationNotice => …`  <sub>:93</sub>
    - `bool get canWriteCurrentFolder {…}`  <sub>:95</sub>
    - `List<BhpanItem> get visibleItems => …`  <sub>:103</sub>
    - `List<BhpanItem> get visibleShareItems => …`  <sub>:105</sub>
    - `void selectTab(BhpanViewTab next) {…}`  <sub>:138</sub>
    - `void setLocalFilter(String value) {…}`  <sub>:144</sub>
    - `void setSort(BhpanSortField field) {…}`  <sub>:150</sub>
    - `void setSearchInCurrentFolder(bool scoped) {…}`  <sub>:160</sub>
    - `void clearMutationNotice() {…}`  <sub>:166</sub>
    - `void reportLocalNotice(MutationResponse response) {…}`  <sub>:172</sub>
    - `Future<void> refreshActiveShareFolder() => …`  <sub>:177</sub>
    - `void dismissCompletedTransfer() => …`  <sub>:179</sub>
    - `void cancelActiveTransfer() => …`  <sub>:181</sub>
    - `Future<void> initialize() async {…}`  <sub>:183</sub>
    - `Future<void> loadQuota() async {…}`  <sub>:188</sub>
    - `Future<void> selectRootKind(BhpanRootKind kind, {bool force = false}) async {…}`  <sub>:213</sub>
    - `Future<void> refreshCurrentDirectory() async {…}`  <sub>:252</sub>
    - `Future<void> enterFolder(BhpanItem folder) async {…}`  <sub>:265</sub>
    - `Future<void> navigateToBreadcrumb(int index) async {…}`  <sub>:280</sub>
    - `Future<void> navigateUp() async {…}`  <sub>:293</sub>
    - `Future<void> runSearch(String query) async {…}`  <sub>:326</sub>
    - `Future<void> openShareInput(String rawInput, {String? password}) => …`  <sub>:365</sub>
    - `Future<void> openShareById(String shareId, {String? password}) => …`  <sub>:367</sub>
    - `Future<void> enterShareFolder(BhpanItem folder) => …`  <sub>:369</sub>
    - `Future<void> navigateShareBreadcrumb(int index) => …`  <sub>:371</sub>
    - `void closeActiveShare() => …`  <sub>:373</sub>
    - `Future<BhpanDirSizeRead> statItem(BhpanItem item) async {…}`  <sub>:375</sub>
    - `Future<List<BhpanItem>> loadPersonalFolderDestinations() async {…}`  <sub>:387</sub>
    - `Future<MutationResponse> createFolder(String name) async {…}`  <sub>:407</sub>
    - `Future<MutationResponse> renameItem(BhpanItem item, String newName) async {…}`  <sub>:422</sub>
    - `Future<MutationResponse> moveItem(BhpanItem item, String destParentId) async {…}`  <sub>:436</sub>
    - `Future<MutationResponse> copyItem( BhpanItem item, String destParentId, { bool fromShare = false, }) async {…}`  <sub>:446</sub>
    - `Future<MutationResponse> deleteItem(BhpanItem item) async {…}`  <sub>:465</sub>
    - `Future<MutationResponse> uploadFile({ required String name, required Uint8List bytes, String? targetFolderId, BhpanScope? targetScope, }) async {…}`  <sub>:476</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) => …`  <sub>:512</sub>
    - `void dispose() {…}`  <sub>:549</sub>

## features/bhpan/bhpan_files_section.dart

- `class BhpanFilesSection extends StatefulWidget` — Main file-browser tab: document library switch, storage quota, folder
  <sub>class · features/bhpan/bhpan_files_section.dart:14</sub>
    - `const BhpanFilesSection({ super.key, required this.controller, required this.onCreateFolder, required this.onUploadFile, required this.onItemMore, });`  <sub>:15</sub>
    - `State<BhpanFilesSection> createState() => …`  <sub>:29</sub>

## features/bhpan/bhpan_page.dart

- `class BhpanPage extends StatefulWidget` — BUAA Cloud Drive workbench: multi-library browsing, real-time storage quota,
  <sub>class · features/bhpan/bhpan_page.dart:29</sub>
    - `const BhpanPage({ super.key, this.gateway, this.onSendToCloudPrint, this.officialLinks, this.platformActions = const PlatformActions(), this.route, this.isDemo = false, });`  <sub>:30</sub>
    - `final Future<void> Function(BuildContext context, XFile file)? onSendToCloudPrint;`  <sub>:41</sub>
    - `State<BhpanPage> createState() => …`  <sub>:49</sub>

## features/bhpan/bhpan_search_section.dart

- `class BhpanSearchSection extends StatefulWidget` — Full-disk & folder-scoped file search tab (`ecosearch/v1/file-search`).
  <sub>class · features/bhpan/bhpan_search_section.dart:11</sub>
    - `const BhpanSearchSection({ super.key, required this.controller, required this.onItemMore, });`  <sub>:12</sub>
    - `State<BhpanSearchSection> createState() => …`  <sub>:22</sub>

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
    - `Future<void> navigateBreadcrumb(int index) async {…}`  <sub>:131</sub>
    - `Future<void> refreshCurrentFolder() async {…}`  <sub>:142</sub>
    - `void close() {…}`  <sub>:177</sub>
    - `void dispose() {…}`  <sub>:190</sub>

## features/bhpan/bhpan_share_section.dart

- `class BhpanShareSection extends StatefulWidget` — Received share link opener and isolated share folder browser.
  <sub>class · features/bhpan/bhpan_share_section.dart:12</sub>
    - `const BhpanShareSection({ super.key, required this.controller, this.canSaveToPersonal = true, required this.onItemMore, required this.onSaveShareRoot, required this.onUploadToShare, });`  <sub>:13</sub>
    - `State<BhpanShareSection> createState() => …`  <sub>:29</sub>

## features/bhpan/bhpan_sheets.dart

- `enum BhpanItemAction`
  <sub>enum · features/bhpan/bhpan_sheets.dart:12</sub>
- `Future<BhpanItemAction?> showBhpanItemActionSheet( BuildContext context, { required BhpanItem item, bool canDownload = true, required bool canWritePersonal, required bool canSendToCloudPrint, required bool canSaveShare, }) => …`
  <sub>function · features/bhpan/bhpan_sheets.dart:23</sub>
- `Future<String?> showBhpanNameDialog( BuildContext context, { required String title, required String placeholder, required String actionLabel, String initialValue = '', }) async {…}` — Prompts for a validated folder or file name with inline validation error.
  <sub>function · features/bhpan/bhpan_sheets.dart:107</sub>
- `Future<BhpanItem?> showBhpanFolderPickerSheet( BuildContext context, { required String title, required List<BhpanItem> folders, String? excludedId, }) => …` — Lets the user choose a personal destination folder for Move / Copy / Save.
  <sub>function · features/bhpan/bhpan_sheets.dart:178</sub>
- `class BhpanUploadChoice` — Upload chooser: picks local device files or (in synthetic demo mode) lets
  <sub>class · features/bhpan/bhpan_sheets.dart:206</sub>
- `Future<BhpanUploadChoice?> showBhpanUploadSourceSheet( BuildContext context, { required bool canPickLocal, required bool isSyntheticDemo, }) => …`
  <sub>function · features/bhpan/bhpan_sheets.dart:224</sub>
- `Future<void> showBhpanDetailSheet( BuildContext context, { required BhpanController controller, required BhpanItem item, }) => …` — Shows item metadata and lazily queries `dir/size` statistics.
  <sub>function · features/bhpan/bhpan_sheets.dart:273</sub>

## features/bhpan/bhpan_transfer_controller.dart

- `class BhpanTransferController extends SafeChangeNotifier` — Manages single-flight in-memory upload/download progress and cancellation
  <sub>class · features/bhpan/bhpan_transfer_controller.dart:56</sub>
    - `BhpanTransferTask? get activeTransfer => …`  <sub>:65</sub>
    - `bool get hasRunningTransfer => …`  <sub>:66</sub>
    - `void dismissCompleted() {…}`  <sub>:69</sub>
    - `void cancelActive() {…}`  <sub>:75</sub>
    - `Future<MutationResponse> uploadFile({ required String folderId, required BhpanScope scope, required String name, required Uint8List bytes, }) async {…}`  <sub>:86</sub>
    - `Future<BhpanDownloadRead> downloadItem(BhpanItem item) async {…}`  <sub>:176</sub>
    - `void dispose() {…}`  <sub>:238</sub>

## features/bhpan/bhpan_widgets.dart

- `class BhpanQuotaCard extends StatelessWidget` — Displays real-time personal cloud storage usage bar cleanly inline.
  <sub>class · features/bhpan/bhpan_widgets.dart:10</sub>
    - `const BhpanQuotaCard({ super.key, required this.quota, required this.loading, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:21</sub>
- `class BhpanTransferBanner extends StatelessWidget` — Active upload/download progress card with cancel / dismiss controls.
  <sub>class · features/bhpan/bhpan_widgets.dart:81</sub>
    - `const BhpanTransferBanner({ super.key, required this.task, required this.onCancel, required this.onDismiss, });`  <sub>:82</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:94</sub>
- `class BhpanMutationBanner extends StatelessWidget` — Displays the last mutation result with clear distinction between accepted,
  <sub>class · features/bhpan/bhpan_widgets.dart:215</sub>
    - `const BhpanMutationBanner({ super.key, required this.response, required this.onDismiss, });`  <sub>:216</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:226</sub>
- `class BhpanItemTile extends StatelessWidget` — Renders one folder or file row with file-type iconography, metadata, and
  <sub>class · features/bhpan/bhpan_widgets.dart:287</sub>
    - `const BhpanItemTile({ super.key, required this.item, this.subtitleOverride, this.onTap, required this.onMore, });`  <sub>:288</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:329</sub>
