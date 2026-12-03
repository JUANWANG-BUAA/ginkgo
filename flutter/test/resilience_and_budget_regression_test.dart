import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/library/library_controller.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';
import 'package:ginkgo_mirror/main.dart';

import 'mirror_widget_test.dart' show ControlledService;

class _ResilientLibraryGateway extends ControlledService {
  int venuesCalls = 0;
  int bookingsCalls = 0;
  int actionCalls = 0;

  Future<LibraryVenuesResponse> Function(bool forceRefresh)? onVenues;
  Future<LibraryBookingsResponse> Function(bool forceRefresh)? onBookings;
  Future<MutationResponse> Function(String bookingId, String action)? onAction;

  @override
  Future<LibraryVenuesResponse> libraryVenues({
    bool forceRefresh = false,
  }) async {
    venuesCalls++;
    if (onVenues != null) return onVenues!(forceRefresh);
    return super.libraryVenues(forceRefresh: forceRefresh);
  }

  @override
  Future<LibraryBookingsResponse> libraryBookings({
    bool forceRefresh = false,
  }) async {
    bookingsCalls++;
    if (onBookings != null) return onBookings!(forceRefresh);
    return super.libraryBookings(forceRefresh: forceRefresh);
  }

  @override
  Future<MutationResponse> performLibraryAction(
    String bookingId,
    String action,
  ) async {
    actionCalls++;
    if (onAction != null) return onAction!(bookingId, action);
    return super.performLibraryAction(bookingId, action);
  }
}

class _ResilientAcademicGateway extends ControlledService {
  Future<ScheduleResponse> Function(bool forceRefresh)? onSchedule;
  Future<GradeResponse> Function(bool forceRefresh)? onGrades;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async {
    if (onSchedule != null) return onSchedule!(forceRefresh);
    return super.schedule(termId: termId, week: week, forceRefresh: forceRefresh);
  }

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async {
    if (onGrades != null) return onGrades!(forceRefresh);
    return super.grades(termCode: termCode, forceRefresh: forceRefresh);
  }
}

void main() {
  tearDown(clearInFlightNativeReads);

  testWidgets(
    'boundedNativeRead expires at 120s before a 124s native read and coalesced slot recovers cleanly',
    (tester) async {
      final slowNative = Completer<String>();
      var calls = 0;
      Object? caught;

      // First call simulates a 124s three-stage Rust module read (> 120s Dart budget).
      unawaited(
        coalescedNativeRead<String>(
          account: 'sy2501001',
          key: 'library:bookings',
          forceRefresh: false,
          command: () {
            calls++;
            return boundedNativeRead(() => slowNative.future);
          },
        ).then(
          (_) {},
          onError: (Object error) => caught = error,
        ),
      );

      await tester.pump(const Duration(seconds: 119));
      expect(caught, isNull);

      // At 120s Dart times out even though Rust has not answered yet.
      await tester.pump(const Duration(seconds: 2));
      expect(caught, isA<TimeoutException>());
      expect(calls, 1);

      // Slot is cleared; a fresh read starts cleanly and is unaffected when
      // the old 124s native future eventually completes.
      String? freshResult;
      unawaited(
        coalescedNativeRead<String>(
          account: 'sy2501001',
          key: 'library:bookings',
          forceRefresh: false,
          command: () async {
            calls++;
            return 'fresh-snapshot';
          },
        ).then((value) => freshResult = value),
      );
      await tester.pump();
      expect(calls, 2);
      expect(freshResult, 'fresh-snapshot');

      // Late completion at 124s causes no error and does not replace anything.
      await tester.pump(const Duration(seconds: 4));
      slowNative.complete('stale-124s-result');
      await tester.pump();
      expect(freshResult, 'fresh-snapshot');
    },
  );

  test(
    'coalescedNativeRead isolates accounts and never merges forceRefresh with an in-flight read',
    () async {
      final first = Completer<String>();
      final otherAccount = Completer<String>();
      final forced = Completer<String>();
      var calls = 0;

      final f1 = coalescedNativeRead<String>(
        account: 'sy2501001',
        key: 'schedule',
        forceRefresh: false,
        command: () {
          calls++;
          return first.future;
        },
      );
      final f1Joined = coalescedNativeRead<String>(
        account: 'sy2501001',
        key: 'schedule',
        forceRefresh: false,
        command: () {
          calls++;
          return Future.value('should-not-run');
        },
      );
      final f2 = coalescedNativeRead<String>(
        account: 'sy2501002',
        key: 'schedule',
        forceRefresh: false,
        command: () {
          calls++;
          return otherAccount.future;
        },
      );
      final fForced = coalescedNativeRead<String>(
        account: 'sy2501001',
        key: 'schedule',
        forceRefresh: true,
        command: () {
          calls++;
          return forced.future;
        },
      );

      expect(calls, 3);
      first.complete('a1');
      otherAccount.complete('a2');
      forced.complete('a1-forced');
      expect(await f1, 'a1');
      expect(await f1Joined, 'a1');
      expect(await f2, 'a2');
      expect(await fForced, 'a1-forced');
    },
  );

  test(
    'RefreshSection preserves old snapshot across offline/auth/timeout failures and drops late responses',
    () async {
      final section = RefreshSection<({String data, String fetchedAt})>(
        stallDeadline: const Duration(milliseconds: 40),
      );
      addTearDown(section.dispose);

      // Initial valid snapshot.
      await section.refresh(
        () async => const SectionResult(
          value: (data: 'snapshot-v1', fetchedAt: '2026-12-03T08:00:00+08:00'),
        ),
        fallbackError: '读取失败',
      );
      expect(section.value?.data, 'snapshot-v1');
      expect(section.value?.fetchedAt, '2026-12-03T08:00:00+08:00');
      expect(section.error, isNull);

      // Controlled offline, sessionExpired, and moduleAuthRequired failures
      // keep the previous snapshot and original fetchedAt intact.
      for (final code in [
        FailureCode.networkUnreachable,
        FailureCode.sessionExpired,
        FailureCode.moduleAuthRequired,
      ]) {
        await section.refresh(
          () async => SectionResult(error: '失败:$code', failure: code),
          fallbackError: '读取失败',
          force: true,
        );
        expect(section.value?.data, 'snapshot-v1');
        expect(section.value?.fetchedAt, '2026-12-03T08:00:00+08:00');
        expect(section.failure, code);
      }

      // Controlled TimeoutException preserves snapshot and reports fallback error.
      await section.refresh(
        () => Future<SectionResult<({String data, String fetchedAt})>>.error(
          TimeoutException('native 120s timeout'),
        ),
        fallbackError: '读取超时',
        force: true,
      );
      expect(section.value?.data, 'snapshot-v1');
      expect(section.value?.fetchedAt, '2026-12-03T08:00:00+08:00');
      expect(section.error, '读取超时');

      // Controlled stall deadline: old snapshot survives, slot reopens, and
      // late completion from the stalled request is strictly discarded.
      final stalled = Completer<SectionResult<({String data, String fetchedAt})>>();
      await section.refresh(
        () => stalled.future,
        fallbackError: '等待超时',
        force: true,
      );
      expect(section.loading, isFalse);
      expect(section.value?.data, 'snapshot-v1');
      expect(section.error, '等待超时');

      // New request lands v2 before stalled finishes.
      await section.refresh(
        () async => const SectionResult(
          value: (data: 'snapshot-v2', fetchedAt: '2026-12-03T09:00:00+08:00'),
        ),
        fallbackError: '读取失败',
        force: true,
      );
      expect(section.value?.data, 'snapshot-v2');

      // Stalled v0 arrives late -> must NOT overwrite v2.
      stalled.complete(
        const SectionResult(
          value: (data: 'late-stale', fetchedAt: '2026-12-03T07:00:00+08:00'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(section.value?.data, 'snapshot-v2');
      expect(section.value?.fetchedAt, '2026-12-03T09:00:00+08:00');

      // Account switch via invalidate() drops in-flight response.
      final switched = Completer<SectionResult<({String data, String fetchedAt})>>();
      final inFlight = section.refresh(
        () => switched.future,
        fallbackError: '读取失败',
        force: true,
      );
      section.invalidate();
      switched.complete(
        const SectionResult(
          value: (data: 'old-account-data', fetchedAt: '2026-12-03T09:05:00+08:00'),
        ),
      );
      await inFlight;
      expect(section.value?.data, 'snapshot-v2');
    },
  );

  test(
    'LibraryController retains snapshots on offline/auth/timeout and never replays timed-out writes',
    () async {
      final gateway = _ResilientLibraryGateway();
      const booking = LibraryBooking(
        id: 'bk-1',
        title: '学院路主馆',
        areaName: '三层东区',
        seatNumber: '301',
        day: '2026-12-03',
        startTime: '08:00',
        endTime: '12:00',
        statusName: '已预约',
        actions: ['cancel'],
      );
      final initialBookings = const LibraryBookingsResponse(
        bookings: [booking],
        fetchedAt: '2026-12-03T08:00:00+08:00',
        fromCache: false,
        stale: false,
      );
      gateway.onBookings = (_) async => initialBookings;

      final controller = LibraryController(gateway);
      addTearDown(controller.dispose);

      await controller.loadBookings();
      expect(controller.bookings?.bookings.length, 1);
      expect(controller.bookings?.fetchedAt, '2026-12-03T08:00:00+08:00');

      // Offline / auth failure / TimeoutException keep previous bookings and original fetchedAt.
      for (final failure in [
        FailureCode.networkUnreachable,
        FailureCode.sessionExpired,
        FailureCode.moduleAuthRequired,
      ]) {
        gateway.onBookings = (_) async => LibraryBookingsResponse(
          bookings: const [],
          fromCache: false,
          stale: false,
          failure: failure,
        );
        await controller.loadBookings(force: true);
        expect(controller.bookings?.bookings.single.id, 'bk-1');
        expect(controller.bookings?.fetchedAt, '2026-12-03T08:00:00+08:00');
        expect(controller.bookingError, isNotNull);
      }

      gateway.onBookings = (_) => Future<LibraryBookingsResponse>.error(
        TimeoutException('read timeout'),
      );
      await controller.loadBookings(force: true);
      expect(controller.bookings?.bookings.single.id, 'bk-1');
      expect(controller.bookings?.fetchedAt, '2026-12-03T08:00:00+08:00');

      // Write throws TimeoutException: executed ONCE, marked uncertain, never replayed.
      gateway.onBookings = (_) async => initialBookings;
      gateway.onAction = (_, _) =>
          Future<MutationResponse>.error(TimeoutException('write timeout'));
      await controller.perform(booking, 'cancel');
      expect(gateway.actionCalls, 1);
      expect(controller.submitting, isFalse);
      expect(controller.uncertainActions, contains('bk-1/cancel'));
      expect(controller.mutationNotice, contains('待核实'));

      // Re-invoking the same uncertain write must be blocked (never replayed).
      await controller.perform(booking, 'cancel');
      expect(gateway.actionCalls, 1);
    },
  );

  testWidgets(
    'SchedulePage and GradesPage retain old snapshots on offline, auth failure, and timeout refreshes',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _ResilientAcademicGateway();
      const validSchedule = ScheduleResponse(
        termId: '2026-1',
        weekNumber: 10,
        courses: [
          ScheduleCourse(
            id: 'c1',
            name: '高等工程数学',
            teacher: '张老师',
            place: '主M201',
            day: 1,
            startSection: 1,
            endSection: 2,
          ),
        ],
        exams: [],
        terms: [ScheduleTerm(id: '2026-1', name: '2026秋', selected: true)],
        weeks: [
          ScheduleWeek(
            number: 10,
            startDate: '2026-11-30',
            endDate: '2026-12-06',
            current: true,
          ),
        ],
        fetchedAt: '2026-12-03T08:00:00+08:00',
      );
      service.onSchedule = (_) async => validSchedule;

      await tester.pumpWidget(ginkgoApp(home: SchedulePage(service: service)));
      await tester.pumpAndSettle();
      expect(find.text('高等工程数学'), findsWidgets);

      // Refresh fails with offline, sessionExpired, then TimeoutException ->
      // existing course stays rendered rather than being wiped to empty.
      for (final next in <Future<ScheduleResponse> Function(bool)>[
        (_) async => const ScheduleResponse(
          termId: '2026-1',
          weekNumber: 10,
          courses: [],
          exams: [],
          terms: [],
          weeks: [],
          failure: FailureCode.networkUnreachable,
        ),
        (_) async => const ScheduleResponse(
          termId: '2026-1',
          weekNumber: 10,
          courses: [],
          exams: [],
          terms: [],
          weeks: [],
          failure: FailureCode.sessionExpired,
        ),
        (_) => Future<ScheduleResponse>.error(TimeoutException('120s timeout')),
      ]) {
        service.onSchedule = next;
        await tester.tap(find.bySemanticsLabel('刷新课表').first);
        await tester.pumpAndSettle();
        expect(find.text('高等工程数学'), findsWidgets);
      }

      // Now verify GradesPage retains previous grades on failure.
      const validGrades = GradeResponse(
        termId: '2026-1',
        courses: [
          GradeCourse(
            id: 'g1',
            name: '随机过程',
            score: '92',
            scoreValue: 92.0,
            credit: 3.0,
            courseType: '学位课',
          ),
        ],
        summary: GradeSummary(
          courseCount: 1,
          creditTotal: 3.0,
          weightedAverage: 92.0,
          gradePointAverage: 3.8,
        ),
        fetchedAt: '2026-12-03T08:00:00+08:00',
      );
      service.onGrades = (_) async => validGrades;

      await tester.pumpWidget(ginkgoApp(home: GradesPage(service: service)));
      await tester.pumpAndSettle();
      expect(find.text('随机过程'), findsOneWidget);

      service.onGrades = (_) =>
          Future<GradeResponse>.error(TimeoutException('grades timeout'));
      await tester.tap(find.bySemanticsLabel('刷新成绩').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('正在保留'), findsOneWidget);
      expect(find.text('随机过程'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
