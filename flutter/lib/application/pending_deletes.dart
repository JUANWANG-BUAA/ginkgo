import 'package:ginkgo_mirror/application/contracts.dart' show MutationResponse;
import 'package:ginkgo_mirror/application/delete_journal.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';

/// Scope reservations to the account and module, including across service
/// replacement. Demo and isolated test gateways remain in memory only.
class PendingDeletes {
  PendingDeletes([this._journal]);

  static final _gateways = Expando<Map<DeleteModule, PendingDeletes>>();
  static final _scopes = <String, WeakReference<PendingDeletes>>{};

  static PendingDeletes forGateway(Object? gateway, DeleteModule module) {
    if (gateway == null) return PendingDeletes();
    final domains = _gateways[gateway] ??= {};
    return domains.putIfAbsent(module, () {
      final journal = gateway is DeleteJournalSource
          ? gateway.deleteJournal(module)
          : null;
      if (journal == null) return PendingDeletes();
      _scopes.removeWhere((_, reference) => reference.target == null);
      final guard = _scopes[journal.scope]?.target ?? PendingDeletes(journal);
      _scopes[journal.scope] = WeakReference(guard);
      return guard;
    });
  }

  final DeleteJournal? _journal;
  late final _disk = SerialTaskQueue();
  Future<T> _serialized<T>(Future<T> Function() operation) =>
      _journal == null ? operation() : _disk.run(operation);

  final _inFlight = <String>{};
  final _uncertain = <String, int>{};
  int _revision = 0;
  bool _restored = false;

  int get revision => _revision;
  String _key(String id) => _journal?.keyFor(id) ?? id;
  bool blocked(String id) {
    if (_inFlight.isEmpty && _uncertain.isEmpty) return false;
    final key = _key(id);
    return _inFlight.contains(key) || _uncertain.containsKey(key);
  }

  Future<void> _restore() async {
    final journal = _journal;
    if (journal == null || _restored) return;
    final keys = await journal.recover();
    // Lists started before recovery cannot clear recovered reservations.
    if (keys.isNotEmpty) {
      final restoredAt = ++_revision;
      for (final key in keys) {
        _uncertain[key] = restoredAt;
      }
    }
    _restored = true;
  }

  Future<void> _release(String key) async {
    try {
      await _journal?.release(key);
      _uncertain.remove(key);
    } catch (_) {
      _uncertain[key] = ++_revision;
    }
  }

  Future<void> confirmVisible(
    Iterable<String> ids, {
    required int startedAt,
    required bool Function() isCurrent,
  }) => _serialized(() async {
    try {
      await _restore();
    } catch (_) {
      // Browsing is still available. A write must first retry recovery.
      return;
    }
    if (_uncertain.isEmpty) return;
    for (final id in ids) {
      if (!isCurrent()) return;
      final key = _key(id);
      final pending = _uncertain[key];
      if (pending != null && pending <= startedAt && !_inFlight.contains(key)) {
        await _release(key);
      }
    }
  });

  Future<MutationResponse> submit(
    String id,
    Future<MutationResponse> Function() action, {
    required bool Function() isCurrent,
  }) async {
    const pending = MutationResponse(
      state: 'notSubmitted',
      message: '删除结果待核实，请先刷新列表',
    );
    final key = _key(id);
    if (id.trim().isEmpty || blocked(id)) return pending;
    _inFlight.add(key);
    try {
      if (_journal != null) {
        try {
          final reserved = await _serialized(() async {
            await _restore();
            if (_uncertain.containsKey(key)) return false;
            if (!await _journal.reserve(key)) {
              _uncertain[key] = ++_revision;
              return false;
            }
            return true;
          });
          if (!reserved) return pending;
        } catch (_) {
          return const MutationResponse(
            state: 'notSubmitted',
            message: '无法保存删除保护记录，操作未发送，请检查本机存储',
          );
        }
      }
      if (!isCurrent()) {
        await _serialized(() => _release(key));
        return const MutationResponse(state: 'notSubmitted', message: '操作已失效');
      }
      final result = await action();
      if (const {
        'accepted',
        'rejected',
        'notSubmitted',
      }.contains(result.state)) {
        await _serialized(() => _release(key));
      } else {
        _uncertain[key] = ++_revision;
      }
      return result;
    } catch (_) {
      _uncertain[key] = ++_revision;
      rethrow;
    } finally {
      _inFlight.remove(key);
    }
  }
}
