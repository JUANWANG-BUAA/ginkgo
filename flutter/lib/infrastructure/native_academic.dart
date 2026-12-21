import 'dart:async';

import '../application/checkin_progress.dart';
import '../application/contracts.dart';
import '../application/service_health.dart';
import '../src/rust/api/live/academic.dart' as live;
import '../src/rust/api/live/checkin.dart' as live;
import '../src/rust/api/mirror.dart' as rust;
import 'daily_snapshot_read.dart';
import 'native_command.dart';
import 'offline_cache_store.dart';
import 'widget_sync.dart';

/// Academic reads & check-in telemetry: schedule, grades, today, check-in, and rules.
mixin NativeAcademic {
  String? get expectedAccount;
  bool get offlineFastPath;

  Future<QueryDates> dates(String instant) =>
      boundedNativeRead(() => rust.loadQueryDates(instant: instant));

  Future<RuleExamples> rules() =>
      boundedNativeRead(() => rust.loadRuleExamples());

  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) => readDailySnapshot<ScheduleResponse>(
    account: expectedAccount,
    key: 'schedule:${termId ?? ''}:${week ?? ''}',
    offlineFastPath: offlineFastPath,
    forceRefresh: forceRefresh,
    command: () => ServiceHealthTracker.shared.observe(
      ServiceEndpointId.schedule,
      () => boundedNativeRead(
        () => live.loadSchedule(
          termId: termId,
          week: week,
          forceRefresh: forceRefresh,
        ),
      ),
      failureOf: (r) => r.failure,
      staleOf: (r) => r.failure != null && r.fetchedAt != null,
    ),
    read: (owner, failure) => OfflineCacheStore.shared.readSchedule(
      owner,
      termId: termId,
      week: week,
      attachFailure: failure,
    ),
    fallbackFailure: (result) => result.termId.isEmpty ? result.failure : null,
    publish: (owner, result) {
      if (result.failure != null || result.termId.isEmpty) return;
      unawaited(
        OfflineCacheStore.shared.saveSchedule(
          owner,
          result,
          requestedTermId: termId,
          requestedWeek: week,
        ),
      );
      unawaited(syncScheduleWeekWidget(result));
    },
  );

  Future<GradeTermsResponse> gradeTerms() =>
      boundedNativeRead(() => live.loadGradeTerms());

  Future<GradeResponse> grades({String? termCode, bool forceRefresh = false}) =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.grades,
        () => boundedNativeRead(
          () => live.loadGrades(termCode: termCode, forceRefresh: forceRefresh),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.fetchedAt != null,
      );

  Future<TodayResponse> today({bool forceRefresh = false}) =>
      readDailySnapshot<TodayResponse>(
        account: expectedAccount,
        key: 'today',
        offlineFastPath: offlineFastPath,
        forceRefresh: forceRefresh,
        command: () => ServiceHealthTracker.shared.observe(
          ServiceEndpointId.today,
          () => boundedNativeRead(
            () => live.loadToday(forceRefresh: forceRefresh),
          ),
          failureOf: (r) => r.failure,
          staleOf: (r) => r.failure != null && r.fetchedAt != null,
        ),
        read: (owner, failure) =>
            OfflineCacheStore.shared.readToday(owner, attachFailure: failure),
        fallbackFailure: (result) =>
            result.fetchedAt == null ? result.failure : null,
        publish: (owner, result) {
          if (result.failure != null || result.date.isEmpty) return;
          unawaited(OfflineCacheStore.shared.saveToday(owner, result));
          unawaited(syncTodayScheduleWidget(result));
        },
      );

  Future<CheckInResponse> checkin({bool forceRefresh = false}) =>
      coalescedNativeRead(
        account: expectedAccount,
        key: 'checkin:today',
        forceRefresh: forceRefresh,
        command: () => ServiceHealthTracker.shared.observe(
          ServiceEndpointId.checkin,
          () => boundedNativeRead(
            () => live.loadCheckinToday(forceRefresh: forceRefresh),
          ),
          failureOf: (r) => r.failure,
          staleOf: (r) => r.stale,
          cachedOf: (r) => r.fromCache,
        ),
      );

  Future<CheckInResponse> checkinOnDate(
    String date, {
    bool forceRefresh = false,
  }) => ServiceHealthTracker.shared.observe(
    ServiceEndpointId.checkin,
    () => boundedNativeRead(
      () => live.loadCheckinOnDate(date: date, forceRefresh: forceRefresh),
    ),
    failureOf: (r) => r.failure,
    staleOf: (r) => r.stale,
    cachedOf: (r) => r.fromCache,
  );

  Future<CheckinProgressRead> checkinProgress() async {
    final response = await boundedNativeRead(() => live.checkinLoadProgress());
    final data = response.data;
    return CheckinProgressRead(
      data: data == null
          ? null
          : CheckinProgressTelemetry(
              phase: data.phase,
              elapsedSeconds: ((data.elapsedMs ?? 0) / 1000).floor(),
            ),
      failure: response.failure,
    );
  }

  Future<CheckInQrResponse> prepareCheckinQr(
    String courseId, {
    bool revalidateCourse = true,
    int offsetMs = 0,
  }) => ServiceHealthTracker.shared.observe(
    ServiceEndpointId.checkin,
    () => boundedNativeRead(
      () => live.prepareCheckinQr(
        courseId: courseId,
        revalidateCourse: revalidateCourse,
        offsetMs: offsetMs,
      ),
    ),
    failureOf: (r) => r.failure,
  );
}
