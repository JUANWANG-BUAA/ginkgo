import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/features/today/today_status_strip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';

import 'platform_actions_fake.dart';
import 'today_v2_widget_test.dart'
    show TodayFake, emptyCourses, host, oneCourseToday, page, size;

CheckInCourse _session(
  String id, {
  String name = '合成课程',
  String start = '14:00',
  CheckInStatus status = CheckInStatus.notSigned,
}) => CheckInCourse(
  id: id,
  courseName: name,
  beginsAt: start,
  endsAt: '15:00',
  status: status,
  mergedRecordCount: 1,
  conflicting: false,
);

CheckInResponse _checkIns(
  List<CheckInCourse> courses, {
  String date = '2026-10-22',
  bool stale = false,
  FailureCode? failure,
}) => CheckInResponse(
  date: date,
  courses: courses,
  fromCache: stale,
  stale: stale,
  failure: failure,
);

Future<void> _load(WidgetTester tester, TodayFake service) async {
  size(tester);
  await tester.pumpWidget(host(page(service)));
  await tester.pumpAndSettle();
  expect(service.checkinReads, 0);
  await tester.tap(find.text('查看课程签到'));
  await tester.pumpAndSettle();
  expect(service.checkinReads, 1);
}

Future<void> _refresh(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('刷新今天').first);
  await tester.pumpAndSettle();
}

class _VerifiedRoute extends Fake implements VerifiedRouteGateway {
  @override
  Future<RouteChoice?> lastVerifiedRoute() async => RouteChoice.direct;
}

class _DelayedCheckInService extends TodayFake {
  Completer<CheckInResponse>? pending;

  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) {
    final delayed = pending;
    if (delayed == null) return super.checkin(forceRefresh: forceRefresh);
    checkinReads++;
    return delayed.future;
  }
}

void main() {
  testWidgets('a retained timetable cannot filter out a newly added check-in', (
    tester,
  ) async {
    final service = TodayFake()
      ..todayCourses = oneCourseToday
      ..checkinResult = _checkIns([_session('old')]);
    await _load(tester, service);
    service.todayCourses = const TodayResponse(
      date: '2026-10-22',
      courses: [],
      fetchedAt: '2026-10-22T00:05:00Z',
      failure: FailureCode.serviceUnavailable,
    );
    service.checkinResult = _checkIns([_session('added', name: '新增课程')]);
    await _refresh(tester);
    expect(find.text('合成课程'), findsOneWidget);
    expect(find.byKey(const Key('today-checkin-added')), findsOneWidget);
    expect(find.text('新增课程'), findsOneWidget);
    expect((service.checkinReads, service.courseReads), (2, 2));
  });

  testWidgets(
    'narrow alerts wrap the full message and keep both actions reachable',
    (tester) async {
      size(tester, const Size(320, 800));
      var diagnostics = 0;
      var switches = 0;
      await tester.pumpWidget(
        host(
          SessionReauthScope(
            onReauthenticate: ({reason, targetRoute, accountHint}) async {
              switches++;
            },
            child: Center(
              child: TodayStatusStrip(
                demo: false,
                loadingLabels: const [],
                readySections: 2,
                errorSections: 1,
                routeRevision: 0,
                verifiedRoute: _VerifiedRoute(),
                onOpenDiagnostics: () => diagnostics++,
              ),
            ),
          ),
          scale: 1.6,
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['2 项可用 · 1 项接口异常', '最近确认：直连', '接口状态']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      }
      final alternate = find.byKey(const Key('today-switch-route-action'));
      expect(tester.getSize(alternate).height, greaterThanOrEqualTo(48));
      await tester.tap(alternate);
      await tester.tap(find.text('接口状态'));
      await tester.pumpAndSettle();
      expect((diagnostics, switches), (1, 1));
    },
  );

  testWidgets(
    'failed empty fallback keeps the last course and original sync time until success',
    (tester) async {
      size(tester);
      final service = TodayFake()
        ..todayCourses = const TodayResponse(
          date: '2026-10-22',
          courses: [TodayCourse(name: '合成课程', time: '14:00-15:00')],
          fetchedAt: '2026-10-22T00:30:00Z',
        );
      await tester.pumpWidget(host(page(service)));
      await tester.pumpAndSettle();
      service.todayCourses = const TodayResponse(
        date: '2026-10-22',
        courses: [],
        fetchedAt: '2026-10-22T00:05:00Z',
        failure: FailureCode.serviceUnavailable,
      );
      await _refresh(tester);
      expect(find.text('合成课程'), findsOneWidget);
      expect(find.textContaining('上次课表'), findsOneWidget);
      expect(find.textContaining('08:30'), findsOneWidget);
      expect(find.textContaining('08:05'), findsNothing);
      service.todayCourses = emptyCourses;
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('today-courses')),
          matching: find.text('重试'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('today-courses')), findsNothing);
      expect(service.courseReads, 3);
      expect(service.checkinReads, 1);
    },
  );

  for (final date in ['2026-10-21', '2026-10-22']) {
    testWidgets(
      'unconfirmed check-in snapshot $date never certifies the active course',
      (tester) async {
        final service = TodayFake()
          ..todayCourses = oneCourseToday
          ..checkinResult = _checkIns(
            [_session('old', status: CheckInStatus.signed)],
            date: date,
            stale: date == '2026-10-22',
          );
        await _load(tester, service);
        expect(find.text('已签到'), findsNothing);
        expect(find.text('签到日期待更新'), findsOneWidget);
        expect(find.text('上次读取：1/1 场已签到'), findsOneWidget);
        service.checkinResult = _checkIns([_session('fresh')]);
        await tester.tap(find.text('签到日期待更新'));
        await tester.pumpAndSettle();
        expect(find.text('未签到 · 去签到'), findsOneWidget);
        expect(find.text('签到日期待更新'), findsNothing);
        expect((service.checkinReads, service.courseReads), (2, 1));
      },
    );
  }

  testWidgets(
    'a failed check-in refresh keeps the last read, labelled as old and retryable once',
    (tester) async {
      final service = _DelayedCheckInService()
        ..todayCourses = oneCourseToday
        ..checkinResult = _checkIns([_session('initial')]);
      await _load(tester, service);
      service.checkinResult = _checkIns(
        [],
        stale: true,
        failure: FailureCode.serviceUnavailable,
      );
      await _refresh(tester);
      expect(find.text('未签到 · 去签到'), findsNothing);
      final section = find.byKey(const Key('today-checkin'));
      expect(section, findsOneWidget);
      expect(find.byKey(const Key('today-checkin-initial')), findsOneWidget);
      expect(find.text('上次未签到'), findsOneWidget);
      final pending = service.pending = Completer<CheckInResponse>();
      await tester.tap(find.descendant(of: section, matching: find.text('重试')));
      await tester.pump();
      expect(find.text('未签到 · 去签到'), findsNothing);
      expect(find.text('上次未签到'), findsOneWidget);
      pending.complete(_checkIns([]));
      await tester.pumpAndSettle();
      expect(find.text('上次未签到'), findsNothing);
      expect(section, findsNothing);
      expect((service.checkinReads, service.courseReads), (3, 2));
    },
  );

  testWidgets(
    'only check-ins actually visible in the course card are removed from the pending list',
    (tester) async {
      final service = TodayFake()
        ..todayCourses = const TodayResponse(
          date: '2026-10-22',
          courses: [
            TodayCourse(name: '合成课程', time: '14:00-15:00'),
            TodayCourse(name: '合成课程', time: '10:00-11:00'),
          ],
        )
        ..checkinResult = _checkIns([_session('afternoon')]);
      await _load(tester, service);
      final section = find.byKey(const Key('today-checkin'));
      expect(find.text('未签到 · 去签到'), findsNothing);
      expect(
        find.descendant(of: section, matching: find.text('未签到')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('today-toggle-courses')));
      await tester.pumpAndSettle();
      expect(section, findsNothing);
      final row = find.byKey(const Key('today-course-0-合成课程'));
      expect(
        find.descendant(of: row, matching: find.text('未签到')),
        findsOneWidget,
      );
      expect(find.text('未签到'), findsOneWidget);
      expect(service.checkinReads, 1);
    },
  );

  testWidgets('ambiguous, partial-name or wrong-day sessions stay distinct', (
    tester,
  ) async {
    final service = TodayFake()
      ..todayCourses = oneCourseToday
      ..checkinResult = _checkIns([_session('a'), _session('b')]);
    await _load(tester, service);
    expect(find.text('未签到 · 去签到'), findsNothing);
    expect(find.text('未签到'), findsNWidgets(2));
    service.checkinResult = _checkIns([
      _session('date', start: '2026-10-21 14:00:00'),
      _session('name', name: '合成课程实验'),
    ]);
    await _refresh(tester);
    expect(find.text('未签到 · 去签到'), findsNothing);
    expect(find.text('未签到'), findsNWidgets(2));
  });

  testWidgets(
    'the check-in action is a separate 48dp button from the timetable',
    (tester) async {
      size(tester, const Size(320, 2000));
      final service = TodayFake()
        ..todayCourses = oneCourseToday
        ..checkinResult = _checkIns([
          _session('one', start: '2026-10-22T06:00:00Z'),
        ]);
      final opened = <String>[];
      await tester.pumpWidget(
        host(
          TodayPage(
            service: service,
            fileActions: platformActions,
            storageRoot: '/synthetic/tasks',
            now: () => DateTime.utc(2026, 10, 22, 1),
            onOpenFeature: opened.add,
          ),
          scale: 1.6,
          brightness: Brightness.dark,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看课程签到'));
      await tester.pumpAndSettle();
      final checkin = find.byKey(const Key('today-checkin-one'));
      expect(tester.getSize(checkin).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(find.bySemanticsLabel('未签到 · 去签到')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await tester.tap(checkin);
      await tester.pumpAndSettle();
      await tester.tap(find.text('合成课程'));
      await tester.pumpAndSettle();
      expect(opened, ['checkin', 'schedule']);
      expect(service.checkinReads, 1);
    },
  );
}
