import 'dart:async';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/diagnostic_log.dart';
import 'package:ginkgo_mirror/application/read_deadline.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// A presentation result, including a usable stale value when refresh failed.
class SectionResult<T> {
  const SectionResult({this.value, this.error, this.failure});
  final T? value;
  final String? error;

  /// The typed code behind [error]. A page must not reverse-engineer localized
  /// copy to tell an offline device from a school outage; both read as "failed"
  /// but only one is fixed by waiting.
  final FailureCode? failure;
}

/// Independent section refreshes preserve content and join overlapping reads.
/// Disposing a section prevents a previous provider's late response resurfacing.
class RefreshSection<T> extends SafeChangeNotifier {
  RefreshSection({this.stallDeadline = const Duration(minutes: 3)});

  /// How long a read may stay in flight before the section stops waiting.
  ///
  /// A read that never settles would otherwise leave [loading] set forever and
  /// keep the slot occupied, so every later refresh joins a future that never
  /// completes. Reaching the deadline discards the late response the same way
  /// [invalidate] does, reports a stall, and reopens the slot.
  final Duration stallDeadline;

  T? value;
  String? error;

  /// Typed code behind [error]; `null` for a local exception or a stall.
  FailureCode? failure;
  bool loading = false;
  Future<void>? _task;
  Future<void>? _forcedRun;
  int _generation = 0;
  ReadDeadline<SectionResult<T>>? _deadline;

  /// Drops every in-flight read at its next await: call when the account or
  /// service generation behind [read] changes, so a late response from the
  /// previous context never lands. Follow with a forced refresh.
  void invalidate() {
    _generation++;
    loading = false;
    _deadline?.discard();
    _deadline = null;
  }

  /// A plain refresh joins the in-flight read. A forced refresh is never
  /// merged away: when one arrives while a (typically cached) read runs, it
  /// re-runs once that read settles and occupies the slot while doing so.
  Future<void> refresh(
    Future<SectionResult<T>> Function() read, {
    required String fallbackError,
    bool force = false,
  }) {
    final inFlight = _task;
    // Invalidated and stalled slots belong to an abandoned context. They must
    // not capture a new read, and their completion must not clear the new slot.
    if (inFlight == null || _taskGeneration != _generation) {
      _forcedRun = null;
      return _start(read, fallbackError);
    }
    if (!force) return inFlight;
    return _forcedRun ??= _chainForced(read, fallbackError, inFlight);
  }

  int _taskGeneration = 0;

  Future<void> _start(
    Future<SectionResult<T>> Function() read,
    String fallbackError,
  ) {
    _taskGeneration = _generation;
    // Publish the slot before notifying listeners. Both a listener and the
    // loader itself can synchronously join or replace this read.
    final completion = Completer<void>();
    final task = _task = completion.future;
    completion.complete(
      _refresh(read, fallbackError).whenComplete(() {
        // A callback already awaiting this task may run before _chainForced.
        if (identical(_task, task)) _task = _forcedRun;
      }),
    );
    return task;
  }

  Future<void> _chainForced(
    Future<SectionResult<T>> Function() read,
    String fallbackError,
    Future<void> inFlight,
  ) {
    final epoch = _generation;
    late final Future<void> run;
    run = inFlight
        .then((_) async {
          if (isDisposed || epoch != _generation) return;
          _task = run;
          await _refresh(read, fallbackError);
        })
        .whenComplete(() {
          if (identical(_forcedRun, run)) _forcedRun = null;
          if (identical(_task, run)) _task = null;
        });
    return run;
  }

  Future<void> _refresh(
    Future<SectionResult<T>> Function() read,
    String fallbackError,
  ) async {
    if (isDisposed) return;
    final epoch = _generation;
    loading = true;
    error = null;
    failure = null;
    notifyListeners();
    if (isDisposed || epoch != _generation) return;
    final deadline = ReadDeadline<SectionResult<T>>(
      Future.sync(read),
      stallDeadline,
    );
    if (isDisposed || epoch != _generation) {
      deadline.discard();
    } else {
      _deadline = deadline;
    }
    try {
      final result = await deadline.result;
      if (isDisposed || epoch != _generation) return;
      if (result.value != null) value = result.value;
      error = result.error;
      failure = result.failure;
    } catch (_) {
      if (isDisposed || epoch != _generation) return;
      DiagnosticLog.shared.record(null, showHint: false);
      error = fallbackError;
    } finally {
      deadline.stopTimer();
      if (identical(_deadline, deadline)) _deadline = null;
      if (!isDisposed && epoch == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _deadline?.discard();
    _deadline = null;
    super.dispose();
  }
}
