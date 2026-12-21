import 'dart:async';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// Isolated controller for received share link parsing and directory browsing.
/// Keeps temporary share navigation completely separate from personal folders.
class BhpanShareSessionController extends SafeChangeNotifier {
  BhpanShareSessionController(this.gateway);

  final BhpanGateway? gateway;

  BhpanReceivedShare? _activeShare;
  List<BhpanBreadcrumb> _breadcrumbs = const [];
  BhpanDirListing? _listing;
  bool _loading = false;
  String? _error;
  bool _passwordRequired = false;
  String? _pendingShareId;
  int _generation = 0;

  BhpanReceivedShare? get activeShare => _activeShare;
  List<BhpanBreadcrumb> get breadcrumbs => List.unmodifiable(_breadcrumbs);
  BhpanBreadcrumb? get currentFolder =>
      _breadcrumbs.isEmpty ? null : _breadcrumbs.last;
  BhpanDirListing? get listing => _listing;
  bool get loading => _loading;
  String? get error => _error;
  bool get passwordRequired => _passwordRequired;
  String? get pendingShareId => _pendingShareId;

  Future<void> openInput(String rawInput, {String? password}) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    final parsed = parseBhpanShareInput(
      rawInput,
      allowedHost: currentGateway.shareHost,
    );
    if (parsed == null) {
      close();
      _error = '未识别到有效的北航云盘分享链接或分享标识';
      _passwordRequired = false;
      notifyListeners();
      return;
    }
    final effectivePassword = (password?.trim().isNotEmpty ?? false)
        ? password!.trim()
        : parsed.extractedPassword;
    await openById(parsed.shareId, password: effectivePassword);
  }

  Future<void> openById(String shareId, {String? password}) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    final token = ++_generation;
    _loading = true;
    _error = null;
    _pendingShareId = shareId;
    // A previous share must not stay actionable during a new challenge.
    _activeShare = null;
    _passwordRequired = false;
    _listing = null;
    _breadcrumbs = const [];
    notifyListeners();

    BhpanShareOpenRead read;
    try {
      read = await currentGateway.openBhpanShare(
        shareId: shareId,
        password: password,
      );
    } catch (_) {
      read = const BhpanShareOpenRead(
        failure: FailureCode.serviceUnavailable,
        message: '分享服务暂不可用，请稍后重试',
      );
    }
    if (isDisposed || token != _generation) return;
    if (read.share == null) {
      _loading = false;
      _passwordRequired = read.passwordRequired;
      _error =
          read.message ??
          (read.failure != null
              ? bhpanFailureMessage(read.failure!)
              : '无法打开分享');
      notifyListeners();
      return;
    }

    final share = read.share!;
    _activeShare = share;
    _passwordRequired = false;
    _error = null;
    if (share.root.isFolder) {
      _breadcrumbs = [
        BhpanBreadcrumb(
          id: share.root.id,
          name: share.title,
          scope: BhpanScope.receivedShare,
        ),
      ];
      await _loadDir(share.root.id, token);
    } else {
      _loading = false;
      _breadcrumbs = const [];
      _listing = BhpanDirListing(
        items: [share.root],
        complete: true,
        totalHint: 1,
      );
      notifyListeners();
    }
  }

  Future<void> enterFolder(BhpanItem folder) async {
    if (!folder.isFolder || _activeShare == null) return;
    _breadcrumbs = [
      ..._breadcrumbs,
      BhpanBreadcrumb(
        id: folder.id,
        name: folder.name,
        scope: BhpanScope.receivedShare,
      ),
    ];
    final token = ++_generation;
    _loading = true;
    _error = null;
    _listing = null;
    notifyListeners();
    await _loadDir(folder.id, token);
  }

  Future<void> navigateBreadcrumb(int index) async {
    if (index < 0 || index >= _breadcrumbs.length - 1) return;
    _breadcrumbs = _breadcrumbs.sublist(0, index + 1);
    final target = _breadcrumbs.last;
    final token = ++_generation;
    _loading = true;
    _error = null;
    _listing = null;
    notifyListeners();
    await _loadDir(target.id, token);
  }

  Future<void> refreshCurrentFolder() async {
    final folder = currentFolder;
    if (folder == null) return;
    final token = ++_generation;
    _loading = true;
    _error = null;
    notifyListeners();
    await _loadDir(folder.id, token);
  }

  Future<void> _loadDir(String folderId, int token) async {
    final currentGateway = gateway;
    if (currentGateway == null) return;
    BhpanDirRead read;
    try {
      read = await currentGateway.listBhpanDir(
        folderId,
        scope: BhpanScope.receivedShare,
      );
    } catch (_) {
      read = const BhpanDirRead(failure: FailureCode.serviceUnavailable);
    }
    if (isDisposed || token != _generation) return;
    _loading = false;
    if (read.failure == null && read.listing != null) {
      _listing = read.listing;
      _error = null;
    } else {
      _error = bhpanFailureMessage(read.failure ?? FailureCode.changedResponse);
    }
    notifyListeners();
  }

  void close() {
    _generation++;
    _activeShare = null;
    _breadcrumbs = const [];
    _listing = null;
    _error = null;
    _passwordRequired = false;
    _pendingShareId = null;
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
