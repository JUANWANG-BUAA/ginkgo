import 'package:ginkgo_mirror/application/contracts.dart'
    show CampusCardBalanceResponse;
import 'package:ginkgo_mirror/application/finance.dart'
    show FinanceIncomeReport;
import 'package:ginkgo_mirror/application/library_loans.dart'
    show LibraryLoanPage;
import 'package:ginkgo_mirror/application/network_account.dart'
    show NetworkAccountReport;

/// Only reclaim projections that can be reconstructed without losing a draft.
abstract interface class DiscardableCacheOwner {
  Future<void> releaseCachedData();
}

class _TimedEntry<T> {
  const _TimedEntry(this.value, this.savedAt);
  final T value;
  final DateTime savedAt;

  bool isFresh(DateTime now, Duration ttl) => now.difference(savedAt) <= ttl;
}

/// Memory-only CGYY booking form draft bound to one gateway session.
/// Never persisted to disk and always cleared on sign-out or cache clear so
/// personal contact fields cannot leak across accounts.
final class CgyyDraftSnapshot {
  const CgyyDraftSnapshot({
    required this.phone,
    required this.theme,
    required this.count,
    required this.content,
    required this.joiners,
  });

  final String phone;
  final String theme;
  final String count;
  final String content;
  final String joiners;
}

/// Process-local, memory-only session cache for secondary account views
/// (campus card, network fee/traffic, finance income, library loans).
///
/// Never persists to disk; keyed by gateway instance (`Expando`) and cleared on
/// sign-out, route change, or explicit cache clear so re-entering a page renders
/// immediately without a cold start while preserving strict account isolation.
final class SessionMemoryCache {
  SessionMemoryCache._();

  static final shared = SessionMemoryCache._();
  // An account can be signed out and signed back in under the same ID.
  // Old reads must not republish their results after local state was cleared.
  int _generation = 0;
  int get generation => _generation;

  static const Duration ttl = Duration(minutes: 5);

  Expando<_TimedEntry<CampusCardBalanceResponse>> _campusCard = Expando();
  Expando<_TimedEntry<NetworkAccountReport>> _networkAccount = Expando();
  Expando<_TimedEntry<FinanceIncomeReport>> _finance = Expando();
  Expando<Map<int, _TimedEntry<LibraryLoanPage>>> _libraryLoans = Expando();
  Expando<Map<String, CgyyDraftSnapshot>> _cgyyDrafts = Expando();

  CampusCardBalanceResponse? readCampusCard(Object gateway) =>
      _fresh(_campusCard[gateway]);

  void writeCampusCard(Object gateway, CampusCardBalanceResponse value) {
    _campusCard[gateway] = _TimedEntry(value, DateTime.now());
  }

  NetworkAccountReport? readNetworkAccount(Object gateway) =>
      _fresh(_networkAccount[gateway]);

  void writeNetworkAccount(Object gateway, NetworkAccountReport value) {
    _networkAccount[gateway] = _TimedEntry(value, DateTime.now());
  }

  FinanceIncomeReport? readFinance(Object gateway) => _fresh(_finance[gateway]);

  void writeFinance(Object gateway, FinanceIncomeReport value) {
    _finance[gateway] = _TimedEntry(value, DateTime.now());
  }

  LibraryLoanPage? readLibraryLoans(Object gateway, int page) {
    final pages = _libraryLoans[gateway];
    if (pages == null) return null;
    return _fresh(pages[page]);
  }

  void writeLibraryLoans(Object gateway, int page, LibraryLoanPage value) {
    final pages = _libraryLoans[gateway] ??= {};
    pages[page] = _TimedEntry(value, DateTime.now());
  }

  void clearLibraryLoans(Object gateway) {
    _libraryLoans[gateway]?.clear();
  }

  CgyyDraftSnapshot? readCgyyDraft(Object gateway, String key) =>
      _cgyyDrafts[gateway]?[key];

  void writeCgyyDraft(Object gateway, String key, CgyyDraftSnapshot draft) {
    final drafts = _cgyyDrafts[gateway] ??= <String, CgyyDraftSnapshot>{};
    drafts[key] = draft;
  }

  void clearCgyyDraft(Object gateway, String key) {
    _cgyyDrafts[gateway]?.remove(key);
  }

  void releaseSnapshots() {
    _campusCard = Expando();
    _networkAccount = Expando();
    _finance = Expando();
    _libraryLoans = Expando();
  }

  void clearAll() {
    _generation++;
    releaseSnapshots();
    _cgyyDrafts = Expando();
  }

  T? _fresh<T>(_TimedEntry<T>? entry) {
    if (entry == null) return null;
    return entry.isFresh(DateTime.now(), ttl) ? entry.value : null;
  }
}
