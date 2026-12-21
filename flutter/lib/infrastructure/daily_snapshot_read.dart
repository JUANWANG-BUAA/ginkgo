import 'package:ginkgo_mirror/application/contracts.dart' show FailureCode;
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';

// Only active requests have entries. Joined callers share the original ticket.
// A later forced refresh supersedes an earlier command for the same selection.
final _latest = <(String, String), Object>{};

Future<T> readDailySnapshot<T>({
  required String? account,
  required String key,
  required bool offlineFastPath,
  required bool forceRefresh,
  required Future<T> Function() command,
  required Future<T?> Function(String owner, FailureCode? failure) read,
  required FailureCode? Function(T result) fallbackFailure,
  required void Function(String owner, T result) publish,
}) async {
  final generation = SessionMemoryCache.shared.generation;
  bool current() => SessionMemoryCache.shared.generation == generation;
  final bound = account != null && account.isNotEmpty;
  if (offlineFastPath && !forceRefresh && bound) {
    final cached = await read(account, null);
    if (!current()) throw StateError('本机缓存已失效');
    if (cached != null) return cached;
  }
  return coalescedNativeRead(
    account: account,
    key: 'daily:$generation:$key',
    forceRefresh: forceRefresh,
    command: () async {
      if (!bound) return command();
      final slot = (account, key);
      final ticket = Object();
      _latest[slot] = ticket;
      bool canPublish() => current() && identical(_latest[slot], ticket);
      try {
        final result = await command();
        if (!canPublish()) return result;
        final failure = fallbackFailure(result);
        if (failure != null) {
          final cached = await read(account, failure);
          if (cached != null && canPublish()) return cached;
        } else {
          // Enqueue immediately, before the next await. Any subsequent clear
          // is serialized behind this disk write by OfflineCacheStore.
          publish(account, result);
        }
        return result;
      } finally {
        if (identical(_latest[slot], ticket)) _latest.remove(slot);
      }
    },
  );
}
