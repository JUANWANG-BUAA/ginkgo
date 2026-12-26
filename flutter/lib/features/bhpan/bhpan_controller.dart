import 'dart:async';
import 'dart:typed_data';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/application/delete_journal.dart';
import 'package:ginkgo_mirror/application/pending_deletes.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_directory_projection.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_search_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_share_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart';

enum BhpanViewTab { files, search, share }

/// Manages BUAA Cloud Drive browsing, sorting, full-disk search, active
/// transfer progress/cancellation, and single-attempt file mutations.
class BhpanController extends SafeChangeNotifier {
  BhpanController(this.gateway)
    : search = BhpanSearchController(gateway),
      shareSession = BhpanShareSessionController(gateway),
      transfers = BhpanTransferController(gateway) {
    search.addListener(notifyListeners);
    shareSession.addListener(notifyListeners);
    transfers.addListener(notifyListeners);
  }

  late final _deletes = PendingDeletes.forGateway(gateway, DeleteModule.bhpan);

  final BhpanGateway? gateway;
  final BhpanSearchController search;
  final BhpanShareSessionController shareSession;
  final BhpanTransferController transfers;

  BhpanViewTab _tab = BhpanViewTab.files;
  BhpanRootKind _rootKind = BhpanRootKind.personal;

  // Quota state.
  BhpanQuota? _quota;
  bool _loadingQuota = false;
  FailureCode? _quotaFailure;
  int _quotaGeneration = 0;

  // Directory browser state.
  final Map<BhpanRootKind, BhpanBreadcrumb> _knownRoots = {};
  List<BhpanBreadcrumb> _breadcrumbs = const [];
  BhpanDirListing? _listing;
  bool _loadingDir = false;
  FailureCode? _dirFailure;
  int _dirGeneration = 0;
  BhpanSortField _sortField = BhpanSortField.name;
  bool _sortAscending = true;
  String _localFilter = '';

  // Mutation feedback state.
  bool _mutating = false;
  MutationResponse? _mutationNotice;
  int _uploadGeneration = 0;

  BhpanViewTab get tab => _tab;
  BhpanRootKind get rootKind => _rootKind;
  BhpanQuota? get quota => _quota;
  bool get loadingQuota => _loadingQuota;
  FailureCode? get quotaFailure => _quotaFailure;

  List<BhpanBreadcrumb> get breadcrumbs => List.unmodifiable(_breadcrumbs);
  BhpanBreadcrumb? get currentFolder =>
      _breadcrumbs.isEmpty ? null : _breadcrumbs.last;
  BhpanDirListing? get listing => _listing;
  bool get loadingDir => _loadingDir;
  FailureCode? get dirFailure => _dirFailure;
  BhpanSortField get sortField => _sortField;
  bool get sortAscending => _sortAscending;
  String get localFilter => _localFilter;

  String get searchQuery => search.query;
  bool get searchInCurrentFolder => search.inCurrentFolder;
  BhpanSearchResult? get searchResult => search.result;
  bool get searching => search.searching;
  FailureCode? get searchFailure => search.failure;

  // Delegated received-share accessors for UI convenience.
  BhpanReceivedShare? get activeShare => shareSession.activeShare;
  List<BhpanBreadcrumb> get shareBreadcrumbs => shareSession.breadcrumbs;
  BhpanBreadcrumb? get currentShareFolder => shareSession.currentFolder;
  BhpanDirListing? get shareListing => shareSession.listing;
  bool get loadingShare => shareSession.loading;
  String? get shareError => shareSession.error;
  bool get sharePasswordRequired => shareSession.passwordRequired;
  String? get pendingShareId => shareSession.pendingShareId;

  BhpanTransferTask? get activeTransfer => transfers.activeTransfer;
  bool get hasRunningTransfer => transfers.hasRunningTransfer;
  bool get mutating => _mutating;
  MutationResponse? get mutationNotice => _mutationNotice;

  bool get canWriteCurrentFolder {
    return !isDisposed &&
        gateway != null &&
        currentFolder?.scope.isPersonalWritable == true;
  }

  final _projection = BhpanDirectoryProjection();
  List<BhpanItem> get visibleItems =>
      _projection.items(_listing, _sortField, _sortAscending, _localFilter);

  List<BhpanItem> get visibleShareItems =>
      _projection.items(shareSession.listing, _sortField, _sortAscending);

  void selectTab(BhpanViewTab next) {
    if (_tab == next) return;
    _tab = next;
    notifyListeners();
  }

  void setLocalFilter(String value) {
    if (_localFilter == value) return;
    _localFilter = value;
    notifyListeners();
  }

  void setSort(BhpanSortField field) {
    if (_sortField == field) {
      _sortAscending = !_sortAscending;
    } else {
      _sortField = field;
      _sortAscending = field == BhpanSortField.name;
    }
    notifyListeners();
  }

  void setSearchInCurrentFolder(bool scoped) =>
      search.setInCurrentFolder(scoped);

  void clearMutationNotice() {
    if (_mutationNotice == null) return;
    _mutationNotice = null;
    notifyListeners();
  }

  void reportLocalNotice(MutationResponse response) {
    _mutationNotice = response;
    notifyListeners();
  }

  Future<void> refreshActiveShareFolder() =>
      shareSession.refreshCurrentFolder();

  void dismissCompletedTransfer() {
    final task = transfers.activeTransfer;
    if (task == null || !task.phase.isTerminal) return;
    if (isMutationRedundantWithTransfer) _mutationNotice = null;
    transfers.dismissCompleted();
  }

  void cancelActiveTransfer() => transfers.cancelActive();

  Future<void> initialize() async {
    if (gateway == null) return;
    await Future.wait([loadQuota(), selectRootKind(_rootKind, force: true)]);
  }

  Future<void> loadQuota() async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    final token = ++_quotaGeneration;
    _loadingQuota = true;
    _quotaFailure = null;
    notifyListeners();

    BhpanQuotaRead result;
    try {
      result = await currentGateway.loadBhpanQuota();
    } catch (_) {
      result = const BhpanQuotaRead(failure: FailureCode.serviceUnavailable);
    }
    if (isDisposed || token != _quotaGeneration) return;
    _loadingQuota = false;
    if (result.failure == null && result.quota != null) {
      _quota = result.quota;
      _quotaFailure = null;
    } else {
      _quotaFailure = result.failure ?? FailureCode.changedResponse;
    }
    notifyListeners();
  }

  Future<void> selectRootKind(BhpanRootKind kind, {bool force = false}) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    final atLoadedRoot =
        _breadcrumbs.length == 1 &&
        _knownRoots[kind]?.id == _breadcrumbs.first.id;
    if (!force && _rootKind == kind && atLoadedRoot) return;
    _rootKind = kind;
    _localFilter = '';
    final token = ++_dirGeneration;
    _loadingDir = true;
    _dirFailure = null;
    _listing = null;
    _breadcrumbs = const [];
    if (search.inCurrentFolder) search.invalidate();
    notifyListeners();

    BhpanRootsRead rootsRead;
    try {
      rootsRead = await currentGateway.loadBhpanRoots(kind);
    } catch (_) {
      rootsRead = const BhpanRootsRead(failure: FailureCode.serviceUnavailable);
    }
    if (isDisposed || token != _dirGeneration) return;
    if (rootsRead.failure != null) {
      _loadingDir = false;
      _dirFailure = rootsRead.failure;
      notifyListeners();
      return;
    }
    if (rootsRead.roots.isEmpty) {
      _loadingDir = false;
      _listing = const BhpanDirListing(items: [], complete: true, totalHint: 0);
      notifyListeners();
      return;
    }
    final root = rootsRead.roots.first;
    final rootCrumb = BhpanBreadcrumb(
      id: root.id,
      name: root.name,
      scope: root.scope,
    );
    _knownRoots[kind] = rootCrumb;
    _breadcrumbs = [rootCrumb];
    await _loadDirForToken(root.id, root.scope, token);
  }

  Future<void> refreshCurrentDirectory() async {
    final folder = currentFolder;
    if (folder == null) {
      await selectRootKind(_rootKind, force: true);
      return;
    }
    final token = ++_dirGeneration;
    _loadingDir = true;
    _dirFailure = null;
    notifyListeners();
    await _loadDirForToken(folder.id, folder.scope, token);
  }

  Future<void> _beginDirLoad(String folderId, BhpanScope scope) {
    final token = ++_dirGeneration;
    _loadingDir = true;
    _dirFailure = null;
    _listing = null;
    if (search.inCurrentFolder) search.invalidate();
    notifyListeners();
    return _loadDirForToken(folderId, scope, token);
  }

  Future<void> enterFolder(BhpanItem folder) async {
    if (!folder.isFolder || gateway == null) return;
    _localFilter = '';
    _breadcrumbs = [
      ..._breadcrumbs,
      BhpanBreadcrumb(id: folder.id, name: folder.name, scope: folder.scope),
    ];
    await _beginDirLoad(folder.id, folder.scope);
  }

  Future<void> navigateToBreadcrumb(int index) async {
    if (index < 0 || index >= _breadcrumbs.length - 1) return;
    _localFilter = '';
    _breadcrumbs = _breadcrumbs.sublist(0, index + 1);
    final target = _breadcrumbs.last;
    await _beginDirLoad(target.id, target.scope);
  }

  Future<void> navigateUp() async {
    if (_breadcrumbs.length <= 1) return;
    await navigateToBreadcrumb(_breadcrumbs.length - 2);
  }

  Future<void> openFolderFromSearch(BhpanItem folder) async {
    if (!folder.isFolder || gateway == null) return;
    _tab = BhpanViewTab.files;
    _localFilter = '';
    final targetKind = folder.scope.rootKind;
    if (targetKind != null) _rootKind = targetKind;
    final crumb = BhpanBreadcrumb(
      id: folder.id,
      name: folder.name,
      scope: folder.scope,
    );
    final knownRoot = targetKind == null ? null : _knownRoots[targetKind];
    _breadcrumbs = knownRoot != null && knownRoot.id != folder.id
        ? [knownRoot, crumb]
        : [crumb];
    await _beginDirLoad(folder.id, folder.scope);
  }

  bool get isMutationRedundantWithTransfer {
    final notice = _mutationNotice;
    final task = transfers.activeTransfer;
    return notice != null &&
        task != null &&
        task.isUpload &&
        task.message == notice.message;
  }

  void updateTransferOutcome({
    required BhpanTransferPhase phase,
    required String message,
  }) => transfers.updateTransferOutcome(phase: phase, message: message);

  Future<void> _loadDirForToken(
    String folderId,
    BhpanScope scope,
    int token,
  ) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    final startedAt = _deletes.revision;
    BhpanDirRead read;
    try {
      read = await currentGateway.listBhpanDir(folderId, scope: scope);
    } catch (_) {
      read = const BhpanDirRead(failure: FailureCode.serviceUnavailable);
    }
    if (isDisposed || token != _dirGeneration) return;
    if (read.failure == null && read.listing != null) {
      await _deletes.confirmVisible(
        read.listing!.items.map((item) => item.id),
        startedAt: startedAt,
        isCurrent: () => !isDisposed && token == _dirGeneration,
      );
      if (isDisposed || token != _dirGeneration) return;
      _listing = read.listing;
      _dirFailure = null;
    } else {
      _dirFailure = read.failure ?? FailureCode.changedResponse;
      if (_dirFailure == FailureCode.sessionExpired ||
          _dirFailure == FailureCode.moduleAuthRequired) {
        _listing = null;
      }
    }
    _loadingDir = false;
    notifyListeners();
  }

  Future<void> runSearch(String query) =>
      search.run(query, currentFolderId: currentFolder?.id);

  Future<void> openShareInput(String rawInput, {String? password}) =>
      shareSession.openInput(rawInput, password: password);
  Future<void> openShareById(String shareId, {String? password}) =>
      shareSession.openById(shareId, password: password);
  Future<void> enterShareFolder(BhpanItem folder) =>
      shareSession.enterFolder(folder);
  Future<void> navigateShareBreadcrumb(int index) =>
      shareSession.navigateBreadcrumb(index);
  void closeActiveShare() => shareSession.close();

  Future<BhpanDirSizeRead> statItem(BhpanItem item) async {
    final currentGateway = gateway;
    if (currentGateway == null) {
      return const BhpanDirSizeRead(failure: FailureCode.serviceUnavailable);
    }
    try {
      return await currentGateway.statBhpanDir(item.id, scope: item.scope);
    } catch (_) {
      return const BhpanDirSizeRead(failure: FailureCode.serviceUnavailable);
    }
  }

  Future<List<BhpanItem>> loadPersonalFolderDestinations() async {
    final currentGateway = gateway;
    if (isDisposed || currentGateway == null) return const [];
    try {
      final roots = await currentGateway.loadBhpanRoots(BhpanRootKind.personal);
      if (isDisposed || roots.failure != null || roots.roots.isEmpty) {
        return const [];
      }
      final personalRoot = roots.roots.first;
      final children = await currentGateway.listBhpanDir(
        personalRoot.id,
        scope: BhpanScope.personal,
      );
      final folders = (children.listing?.items ?? const [])
          .where((item) => item.isFolder)
          .toList(growable: false);
      return [personalRoot, ...folders];
    } catch (_) {
      return const [];
    }
  }

  Future<MutationResponse> createFolder(String name) async {
    final folder = currentFolder;
    if (!canWriteCurrentFolder || folder == null || _mutating) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '当前无法新建文件夹',
      );
    }
    final nameErr = validateBhpanName(name);
    if (nameErr != null) {
      return MutationResponse(state: 'notSubmitted', message: nameErr);
    }
    return _runMutation(
      () => gateway!.createBhpanDir(parentId: folder.id, name: name),
      refreshDir: true,
    );
  }

  Future<MutationResponse> renameItem(BhpanItem item, String newName) async {
    if (gateway == null || _mutating) {
      return const MutationResponse(state: 'notSubmitted', message: '当前无法重命名');
    }
    final nameErr = validateBhpanName(newName);
    if (nameErr != null) {
      return MutationResponse(state: 'notSubmitted', message: nameErr);
    }
    return _runMutation(
      () => gateway!.renameBhpanItem(
        itemId: item.id,
        kind: item.kind,
        newName: newName,
      ),
      refreshDir: true,
    );
  }

  Future<MutationResponse> moveItem(BhpanItem item, String destParentId) async {
    if (gateway == null || _mutating) {
      return const MutationResponse(state: 'notSubmitted', message: '当前无法移动');
    }
    return _runMutation(
      () => gateway!.moveBhpanItem(
        itemId: item.id,
        kind: item.kind,
        destParentId: destParentId,
      ),
      refreshDir: true,
    );
  }

  Future<MutationResponse> copyItem(
    BhpanItem item,
    String destParentId, {
    bool fromShare = false,
  }) async {
    if (gateway == null || _mutating) {
      return const MutationResponse(state: 'notSubmitted', message: '当前无法复制');
    }
    return _runMutation(
      () => gateway!.copyBhpanItem(
        itemId: item.id,
        kind: item.kind,
        destParentId: destParentId,
        fromShare: fromShare,
      ),
      refreshDir: !fromShare,
      refreshQuota: true,
    );
  }

  bool deleteBlocked(String id) => _deletes.blocked(id);

  Future<MutationResponse> deleteItem(BhpanItem item) async {
    if (isDisposed || gateway == null || _mutating || deleteBlocked(item.id)) {
      return const MutationResponse(state: 'notSubmitted', message: '当前无法删除');
    }
    final generation = SessionMemoryCache.shared.generation;
    return _runMutation(
      () => _deletes.submit(
        item.id,
        () => gateway!.deleteBhpanItem(item.id, kind: item.kind),
        isCurrent: () =>
            !isDisposed && generation == SessionMemoryCache.shared.generation,
      ),
      refreshDir: true,
      refreshQuota: true,
    );
  }

  Future<MutationResponse> uploadFile({
    required String name,
    required Uint8List bytes,
    String? targetFolderId,
    BhpanScope? targetScope,
  }) => uploadPayload(
    name: name,
    payload: MemoryPayload(bytes),
    targetFolderId: targetFolderId,
    targetScope: targetScope,
  );

  Future<MutationResponse> uploadPayload({
    required String name,
    required UploadPayload payload,
    String? targetFolderId,
    BhpanScope? targetScope,
  }) async {
    final folderId = targetFolderId ?? currentFolder?.id;
    final scope = targetScope ?? currentFolder?.scope;
    if (isDisposed || gateway == null || folderId == null || scope == null) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '未定位目标目录，无法上传',
      );
    }
    if (hasRunningTransfer) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '已有传输任务进行中',
      );
    }
    final uploadToken = ++_uploadGeneration;
    _mutationNotice = null;
    notifyListeners();
    final response = await transfers.uploadFile(
      folderId: folderId,
      scope: scope,
      name: name,
      payload: payload,
    );
    if (isDisposed || uploadToken != _uploadGeneration) return response;
    _mutationNotice = response;
    notifyListeners();
    if (response.state == 'accepted') {
      if (scope == BhpanScope.receivedShare) {
        if (currentShareFolder?.id == folderId) {
          await shareSession.refreshCurrentFolder();
        }
      } else {
        search.invalidate();
        await Future.wait([
          if (currentFolder?.id == folderId) refreshCurrentDirectory(),
          loadQuota(),
        ]);
      }
    }
    return response;
  }

  Future<BhpanDownloadRead> downloadItem(BhpanItem item) =>
      transfers.downloadItem(item);

  Future<MutationResponse> _runMutation(
    Future<MutationResponse> Function() action, {
    bool refreshDir = false,
    bool refreshQuota = false,
  }) async {
    if (isDisposed) {
      return const MutationResponse(state: 'notSubmitted', message: '页面已关闭');
    }
    _mutating = true;
    _mutationNotice = null;
    notifyListeners();
    MutationResponse response;
    try {
      response = await action();
    } catch (_) {
      response = const MutationResponse(
        state: 'uncertain',
        message: '操作结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
    if (isDisposed) return response;
    _mutating = false;
    _mutationNotice = response;
    if (response.state == 'accepted') search.invalidate();
    notifyListeners();
    if (response.state == 'accepted') {
      final refreshes = <Future<void>>[
        if (refreshDir) refreshCurrentDirectory(),
        if (refreshQuota) loadQuota(),
      ];
      if (refreshes.isNotEmpty) {
        await Future.wait(refreshes);
      }
    }
    return response;
  }

  @override
  void dispose() {
    _quotaGeneration++;
    _dirGeneration++;
    _uploadGeneration++;
    for (final controller in [search, shareSession, transfers]) {
      controller.removeListener(notifyListeners);
      controller.dispose();
    }
    super.dispose();
  }
}
