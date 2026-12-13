import 'dart:async';

import '../application/checkin_progress.dart';
import '../application/contracts.dart';
import '../application/service_health.dart';
import '../src/rust/api/live/academic.dart' as live;
import '../src/rust/api/live/checkin.dart' as live;
import '../src/rust/api/mirror.dart' as rust;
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
  }) async {
    final owner = expectedAccount;
    if (offlineFastPath && !forceRefresh && owner != null && owner.isNotEmpty) {
      final cached = await OfflineCacheStore.shared.readSchedule(
        owner,
        termId: termId,
        week: week,
      );
      if (cached != null) return cached;
    }
    final result = await coalescedNativeRead(
      account: owner,
      key: 'schedule:${termId ?? ''}:${week ?? ''}',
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
    );
    if (owner != null && owner.isNotEmpty) {
      if (result.failure == null && result.termId.isNotEmpty) {
        unawaited(
          OfflineCacheStore.shared.saveSchedule(
            owner,
            result,
            requestedTermId: termId,
            requestedWeek: week,
          ),
        );
        unawaited(syncScheduleWeekWidget(result));
      } else if (result.failure != null && result.termId.isEmpty) {
        final cached = await OfflineCacheStore.shared.readSchedule(
          owner,
          termId: termId,
          week: week,
          attachFailure: result.failure,
        );
        if (cached != null) return cached;
      }
    }
    return result;
  }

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

  Future<TodayResponse> today({bool forceRefresh = false}) async {
    final owner = expectedAccount;
    if (offlineFastPath && !forceRefresh && owner != null && owner.isNotEmpty) {
      final cached = await OfflineCacheStore.shared.readToday(owner);
      if (cached != null) return cached;
    }
    final result = await coalescedNativeRead(
      account: owner,
      key: 'today',
      forceRefresh: forceRefresh,
      command: () => ServiceHealthTracker.shared.observe(
        ServiceEndpointId.today,
        () => boundedNativeRead(
          () => live.loadToday(forceRefresh: forceRefresh),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.fetchedAt != null,
      ),
    );
    if (owner != null && owner.isNotEmpty) {
      if (result.failure == null && result.date.isNotEmpty) {
        unawaited(OfflineCacheStore.shared.saveToday(owner, result));
        unawaited(syncTodayScheduleWidget(result));
      } else if (result.failure != null && result.fetchedAt == null) {
        final cached = await OfflineCacheStore.shared.readToday(
          owner,
          attachFailure: result.failure,
        );
        if (cached != null) return cached;
      }
    }
    return result;
  }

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
