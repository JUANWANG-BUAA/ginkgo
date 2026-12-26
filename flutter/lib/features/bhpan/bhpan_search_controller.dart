import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// Only identical queries in the same search scope may share a read or snapshot.
class BhpanSearchController extends SafeChangeNotifier {
  BhpanSearchController(this.gateway) {
    _section.addListener(_onRead);
  }

  final BhpanGateway? gateway;
  final _section = RefreshSection<BhpanSearchResult>();
  String _query = '';
  String? _folderId;
  bool _inCurrentFolder = false;

  String get query => _query;
  bool get inCurrentFolder => _inCurrentFolder;
  BhpanSearchResult? get result => _section.value;
  bool get searching => _section.loading;
  FailureCode? get failure =>
      _section.failure ??
      (_section.error == null ? null : FailureCode.serviceUnavailable);

  void _onRead() {
    if (failure == FailureCode.sessionExpired ||
        failure == FailureCode.moduleAuthRequired) {
      _section.value = null;
    }
    notifyListeners();
  }

  void setInCurrentFolder(bool scoped) {
    if (_inCurrentFolder == scoped) return;
    _inCurrentFolder = scoped;
    _reset();
    notifyListeners();
  }

  // Keep the entered text, but never expose actionable results after the
  // directory or files they referred to have changed.
  void invalidate() {
    if (!searching && result == null && failure == null) return;
    _reset();
    notifyListeners();
  }

  void _reset() {
    _section.invalidate();
    _section.value = null;
    _section.error = null;
    _section.failure = null;
  }

  static String normalizeQuery(String raw) {
    final value = raw.trim();
    return value.length > kBhpanMaxSearchQueryChars
        ? String.fromCharCodes(value.runes.take(kBhpanMaxSearchQueryChars))
        : value;
  }

  Future<void> run(String rawQuery, {String? currentFolderId}) {
    final currentGateway = gateway;
    if (isDisposed || currentGateway == null) return Future.value();
    final trimmed = normalizeQuery(rawQuery);
    final scope = _inCurrentFolder ? currentFolderId : null;
    if (_query != trimmed || _folderId != scope) _reset();
    _query = trimmed;
    _folderId = scope;
    if (trimmed.isEmpty || (_inCurrentFolder && (scope?.isEmpty ?? true))) {
      if (trimmed.isNotEmpty) _section.failure = FailureCode.invalidRequest;
      notifyListeners();
      return Future.value();
    }

    return _section.refresh(() async {
      final read = await currentGateway.searchBhpanFiles(
        trimmed,
        scopeFolderId: scope,
      );
      if (read.failure == null && read.result != null) {
        return SectionResult(value: read.result);
      }
      final code = read.failure ?? FailureCode.changedResponse;
      return SectionResult(failure: code, error: bhpanFailureMessage(code));
    }, fallbackError: '云盘搜索暂不可用');
  }

  @override
  void dispose() {
    _section.dispose();
    super.dispose();
  }
}
