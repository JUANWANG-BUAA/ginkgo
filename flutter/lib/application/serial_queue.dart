import 'dart:async';

/// Serializes async operations so each step waits for the previous one to
/// settle, while isolating errors so a failed operation never poisons the queue.
class SerialTaskQueue {
  Future<void> _tail = Future<void>.value();

  /// Runs [action] after all previously enqueued operations settle.
  ///
  /// Errors thrown by [action] propagate to the caller's returned [Future]
  /// without stalling subsequent operations.
  Future<T> run<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final next = _tail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    _tail = next;
    return completer.future;
  }
}

/// Manages per-key [SerialTaskQueue] chains and evicts keys once their queue
/// drains so idle keys do not accumulate unboundedly in memory.
class KeyedSerialTaskQueue {
  final Map<String, Future<void>> _tails = <String, Future<void>>{};

  /// Runs [action] serialized with other operations sharing [key].
  Future<T> run<T>(String key, Future<T> Function() action) {
    final previous = _tails[key] ?? Future<void>.value();
    final completer = Completer<T>();
    late final Future<void> next;
    next = previous
        .then((_) async {
          try {
            completer.complete(await action());
          } catch (error, stack) {
            completer.completeError(error, stack);
          }
        })
        .whenComplete(() {
          if (identical(_tails[key], next)) {
            _tails.remove(key);
          }
        });
    _tails[key] = next;
    return completer.future;
  }

  /// Number of keys currently with pending or in-flight work.
  int get activeKeyCount => _tails.length;
}
