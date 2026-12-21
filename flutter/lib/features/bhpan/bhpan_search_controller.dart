import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// Manages full-disk and folder-scoped search queries with generation fencing
/// so stale out-of-order responses never overwrite newer queries.
class BhpanSearchController extends SafeChangeNotifier {
  BhpanSearchController(this.gateway);

  final BhpanGateway? gateway;

  String _query = '';
  bool _inCurrentFolder = false;
  BhpanSearchResult? _result;
  bool _searching = false;
  FailureCode? _failure;
  int _generation = 0;

  String get query => _query;
  bool get inCurrentFolder => _inCurrentFolder;
  BhpanSearchResult? get result => _result;
  bool get searching => _searching;
  FailureCode? get failure => _failure;

  void setInCurrentFolder(bool scoped) {
    if (_inCurrentFolder == scoped) return;
    _inCurrentFolder = scoped;
    notifyListeners();
  }

  Future<void> run(String rawQuery, {String? currentFolderId}) async {
    final currentGateway = gateway;
    final rawTrimmed = rawQuery.trim();
    final trimmed = rawTrimmed.length > kBhpanMaxSearchQueryChars
        ? rawTrimmed.substring(0, kBhpanMaxSearchQueryChars)
        : rawTrimmed;
    _query = trimmed;
    if (trimmed.isEmpty) {
      _generation++;
      _searching = false;
      _result = null;
      _failure = null;
      notifyListeners();
      return;
    }
    if (currentGateway == null) return;
    final token = ++_generation;
    _searching = true;
    _failure = null;
    notifyListeners();

    final scopeFolderId = _inCurrentFolder ? currentFolderId : null;
    BhpanSearchRead read;
    try {
      read = await currentGateway.searchBhpanFiles(
        trimmed,
        scopeFolderId: scopeFolderId,
      );
    } catch (_) {
      read = const BhpanSearchRead(failure: FailureCode.serviceUnavailable);
    }
    if (isDisposed || token != _generation) return;
    _searching = false;
    if (read.failure == null && read.result != null) {
      _result = read.result;
      _failure = null;
    } else {
      _failure = read.failure ?? FailureCode.changedResponse;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
