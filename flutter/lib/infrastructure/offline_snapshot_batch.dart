/// Adjacent edits on one account, committed as a single atomic snapshot.
class OfflineSnapshotBatch {
  OfflineSnapshotBatch(this.digest, void Function(Map<String, Object?>) update)
    : updates = [update];
  final String digest;
  final List<void Function(Map<String, Object?>)> updates;
  late final Future<void> done;

  Map<String, Object?>? merge(Map<String, Object?>? previous) {
    final root = <String, Object?>{'v': 1, ...?previous};
    for (final apply in updates) {
      apply(root);
    }
    return _sameSnapshot(root, previous) ? null : root;
  }
}

// Unchanged sections share references. Preserve insertion order because the
// weekly schedule uses it to evict the least recently saved week.
bool _sameSnapshot(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map && a.length == b.length) {
    final keys = b.keys.iterator;
    for (final key in a.keys) {
      if (!keys.moveNext() ||
          key != keys.current ||
          !_sameSnapshot(a[key], b[key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List && b is List && a.length == b.length) {
    for (var i = 0; i < a.length; i++) {
      if (!_sameSnapshot(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
