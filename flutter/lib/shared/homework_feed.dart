import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/failure_message.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';

/// Today and Homework observe the same successful snapshot and refresh queue.
/// Page-specific searches and filters stay in the individual widgets.
class HomeworkFeed extends RefreshSection<HomeworkResponse> {
  HomeworkFeed(this.service, {this.onUnused});
  final AcademicGateway service;
  final void Function(HomeworkFeed)? onUnused;

  void detach(VoidCallback listener) {
    removeListener(listener);
    if (!hasListeners) {
      onUnused?.call(this);
      dispose();
    }
  }

  Future<void> load(
    BuildContext context, {
    bool force = false,
    bool markRead = false,
  }) async {
    // A lazy tab can mount while a sibling is already listening. Never mark
    // that sibling dirty in the middle of the current build.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      await Future<void>.value();
    }
    if (isDisposed || !context.mounted) return;
    final reminders = ReminderScope.read(context);
    HomeworkResponse? received;
    await refresh(
      () async {
        final result = await service.homework(forceRefresh: force);
        if (isDisposed) return const SectionResult<HomeworkResponse>();
        received = result;
        final usable =
            result.failure == null ||
            (value == null &&
                result.fetchedAt != null &&
                result.termCode.isNotEmpty);
        return SectionResult(
          value: usable ? result : null,
          error: result.failure == null
              ? null
              : failureMessage(result.failure, detail: result.failureDetail),
          failure: result.failure,
        );
      },
      fallbackError: failureMessage(null),
      force: force,
    );
    if (isDisposed || reminders == null || reminders.isDisposed) return;
    // Only the owner of the accepted read updates plans. Joined callers do
    // not duplicate reconciliations, and expired reads never publish plans.
    final accepted = received;
    final updated =
        accepted != null &&
        accepted.failure == null &&
        identical(accepted, value);
    if (updated) reminders.updateHomework(accepted);
    if (markRead && context.mounted && error == null) {
      reminders.markRead('homework');
    }
    if (updated) unawaited(reminders.reconcile());
  }
}
