import 'package:ginkgo_mirror/application/local_tasks_read.dart';
import 'package:ginkgo_mirror/src/rust/api/live.dart' show MutationResponse;
import 'package:ginkgo_mirror/src/rust/api/live/library.dart'
    show LibraryHistoryResponse;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:ginkgo_mirror/src/rust/api/live/homework.dart'
    show HomeworkDetailResponse;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_grid.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/src/rust/api/live.dart'
    show RouteChoice, SessionResponse, SessionState;
import 'package:ginkgo_mirror/src/rust/api/live/academic.dart'
    show GradeTermsResponse;
import 'package:ginkgo_mirror/src/rust/api/mirror.dart';
import 'package:ginkgo_mirror/application/library_stats.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

const empty = ClassroomResponse(
  buildings: [],
  roomCount: 0,
  buildingCount: 0,
  freeSlotCount: 0,
  fromCache: false,
);
const failure = ClassroomResponse(
  buildings: [],
  roomCount: 0,
  buildingCount: 0,
  freeSlotCount: 0,
  fromCache: false,
  failure: FailureCode.changedResponse,
);
final examples = RuleExamples(
  localDate: '2026-10-19',
  minutesSinceMidnight: 30,
  timeZone: 'Asia/Shanghai',
  cachedWeeks: Int32List.fromList([4, 5, 6]),
  selectedWeek: 5,
  courseNames: ['缓存第5周'],
);
final scheduleFixture = ScheduleResponse(
  terms: const [
    ScheduleTerm(id: '2026-2027-1', name: '2026-2027学年第1学期', selected: true),
    ScheduleTerm(id: '2025-2026-2', name: '2025-2026学年第2学期', selected: false),
  ],
  weeks: const [
    ScheduleWeek(
      number: 2,
      startDate: '2026-09-07',
      endDate: '2026-09-13',
      current: true,
    ),
    ScheduleWeek(
      number: 3,
      startDate: '2026-09-14',
      endDate: '2026-09-20',
      current: false,
    ),
  ],
  termId: '2026-2027-1',
  weekNumber: 2,
  courses: const [
    ScheduleCourse(
      id: 'u-0-1-1',
      name: '算法设计与分析',
      day: 1,
      startSection: 1,
      endSection: 2,
      startTime: '08:00',
      endTime: '09:35',
      place: '新主楼A101',
      teacher: '1-16周 张三',
      color: '#4A90D9',
    ),
  ],
  exams: const [
    ScheduleExam(
      id: 'exam-1',
      courseName: '算法设计与分析',
      examDate: '2026-11-16',
      startTime: '08:00',
      endTime: '10:00',
      examPlace: '主楼A101',
      examSeatNo: '12',
    ),
  ],
);
final gradesFixture = GradeResponse(
  termId: '2026-2027-1',
  summary: const GradeSummary(
    courseCount: 2,
    creditTotal: 7,
    weightedAverage: 90.2857,
    gradePointAverage: 3.8157,
  ),
  courses: const [
    GradeCourse(id: 'b', name: '操作系统', credit: 3, score: '88', scoreValue: 88),
    GradeCourse(
      id: 'a',
      name: '算法设计与分析',
      code: 'CS101',
      credit: 4,
      score: '92',
      scoreValue: 92,
      scoreType: '百分制',
      courseType: '必修',
    ),
  ],
);
final todayFixture = TodayResponse(
  date: '2026-10-20',
  courses: const [
    TodayCourse(
      name: '算法设计与分析',
      place: '新主楼A101',
      time: '08:00-09:35',
      shortName: '算法',
    ),
  ],
);
final checkInFixture = CheckInResponse(
  date: '2026-10-20',
  courses: const [
    CheckInCourse(
      id: '501',
      courseName: '高等数学',
      beginsAt: '2026-10-20 08:00:00',
      endsAt: '2026-10-20 09:35:00',
      status: CheckInStatus.notSigned,
      teacherName: '张老师',
      classroomName: '主楼A101',
      mergedRecordCount: 1,
      conflicting: false,
    ),
    CheckInCourse(
      id: '502',
      courseName: '大学物理',
      beginsAt: '10:00',
      endsAt: '11:35',
      status: CheckInStatus.signed,
      teacherName: '李老师',
      classroomName: '主楼B202',
      mergedRecordCount: 2,
      conflicting: false,
    ),
    CheckInCourse(
      id: '503',
      courseName: '数据结构',
      beginsAt: '14:00',
      endsAt: '15:35',
      status: CheckInStatus.unknown,
      mergedRecordCount: 2,
      conflicting: true,
    ),
  ],
  fetchedAt: '2026-10-20T15:30:00+08:00',
  fromCache: false,
  stale: false,
);

const emptyCheckIn = CheckInResponse(
  date: '2026-10-20',
  courses: [],
  fromCache: false,
  stale: false,
);

final libraryVenuesFixture = LibraryVenuesResponse(
  venues: const [
    LibraryVenue(id: 'v1', name: '学院路馆', free: 12, total: 30),
    LibraryVenue(id: 'v2', name: '沙河馆', free: 0, total: 8),
  ],
  fetchedAt: '2026-10-20T15:30:00+08:00',
  fromCache: false,
  stale: false,
);

const libraryBookingsFixture = LibraryBookingsResponse(
  bookings: [
    LibraryBooking(
      id: 'b1',
      title: '学院路馆 · A区 · 12号',
      areaName: 'A区',
      seatNumber: '12',
      day: '2026-10-20',
      startTime: '08:00',
      endTime: '12:00',
      statusName: '使用中',
    ),
  ],
  fromCache: false,
  stale: false,
);

const libraryAreasFixture = LibraryAreasResponse(
  areas: [LibraryArea(id: 'a1', name: 'A区', free: 4, total: 20)],
);

const librarySlotsFixture = LibrarySlotsResponse(
  slots: [
    LibrarySlot(
      id: '2026-10-20/t1',
      day: '2026-10-20',
      start: '08:00',
      end: '10:00',
    ),
  ],
);

const librarySeatsFixture = LibrarySeatsResponse(
  seats: [
    LibrarySeat(id: 's1', name: 'A-01', statusName: '空闲', available: true),
    LibrarySeat(id: 's2', name: 'A-02', statusName: '已占用', available: false),
  ],
);

final homeworkFixture = HomeworkResponse(
  termName: '2026-2027学年第1学期',
  termCode: '2026-2027-1',
  items: const [
    HomeworkItem(
      id: 'spoc:a',
      courseName: '软件工程',
      teacherName: '张三',
      title: '作业一',
      status: HomeworkStatus.submitted,
      score: '100',
    ),
    HomeworkItem(
      id: 'spoc:b',
      courseName: 'SPOC 课程',
      title: '作业二',
      status: HomeworkStatus.pending,
    ),
  ],
);

/// Standalone widget shells still resolve the shared ApplicationSupport/tasks
/// root. Replace that platform lookup; no native plugin or user directory is used.
void mockLocalTaskSupportDirectory() {
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'getApplicationSupportDirectory') {
      return '/synthetic/ginkgo-widget-support';
    }
    throw MissingPluginException('Unexpected path lookup: ${call.method}');
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

class ControlledService extends Fake implements MirrorService {
  @override
  Future<LocalTasksRead> editTasks({
    required String root,
    required String action,
    String? id,
    String? title,
    String? due,
    bool? completed,
  }) async {
    if (action != 'load') {
      throw UnimplementedError('Unexpected task write: $action');
    }
    return const LocalTasksRead(data: []);
  }

  /// Public notices are a workbench source; the fake answers with an empty
  /// but successful read so no section reports a failure.
  @override
  Future<NoticesRead> notices({bool forceRefresh = false}) async =>
      const NoticesRead(data: []);

  String? requestedScheduleTerm;
  final requests = <Completer<ClassroomResponse>>[];
  final checkinRequests = <Completer<CheckInResponse>>[];
  LibraryVenuesResponse libraryVenuesResult = libraryVenuesFixture;
  LibraryBookingsResponse libraryBookingsResult = libraryBookingsFixture;
  LibraryAreasResponse libraryAreasResult = libraryAreasFixture;
  LibrarySlotsResponse librarySlotsResult = librarySlotsFixture;
  LibrarySeatsResponse librarySeatsResult = librarySeatsFixture;
  @override
  Future<MutationResponse> reserveLibrarySeat({
    required String areaId,
    required String seatId,
    required LibrarySlot slot,
  }) async => const MutationResponse(state: 'notSubmitted', message: '合成测试未提交');
  @override
  Future<MutationResponse> performLibraryAction(
    String bookingId,
    String action,
  ) async => const MutationResponse(state: 'notSubmitted', message: '合成测试未提交');
  @override
  Future<CheckInQrResponse> prepareCheckinQr(
    String courseId, {
    bool revalidateCourse = true,
    int offsetMs = 0,
  }) async => CheckInQrResponse(
    courseId: courseId,
    refreshSeconds: 4,
    matrixSize: 21,
    modules: List<bool>.filled(21 * 21, false),
    demo: true,
  );
  @override
  bool get isDemo => true;
  @override
  Future<SessionResponse> restoreSession() async =>
      const SessionResponse(state: SessionState.signedOut, remembered: false);
  @override
  Future<SessionResponse> login({
    required String account,
    required String password,
    String? captcha,
    required bool remember,
  }) async =>
      const SessionResponse(state: SessionState.signedIn, remembered: false);
  @override
  Future<SessionResponse> setRoute(RouteChoice route) async =>
      const SessionResponse(state: SessionState.signedOut, remembered: false);
  @override
  Future<bool> clearCache() async => true;
  @override
  Future<SessionResponse> signOut() async =>
      const SessionResponse(state: SessionState.signedOut, remembered: false);
  @override
  Future<QueryDates> dates(String instant) async =>
      const QueryDates(today: '2026-10-20', tomorrow: '2026-10-21');
  @override
  Future<ClassroomResponse> classrooms(DemoScope scope, ClassroomQuery query) {
    final completer = Completer<ClassroomResponse>();
    requests.add(completer);
    return completer.future;
  }

  @override
  Future<RuleExamples> rules() async => examples;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async {
    requestedScheduleTerm = termId;
    return ScheduleResponse(
      terms: scheduleFixture.terms,
      weeks: scheduleFixture.weeks,
      termId: termId ?? scheduleFixture.termId,
      weekNumber: scheduleFixture.weekNumber,
      courses: scheduleFixture.courses,
      exams: scheduleFixture.exams,
      fetchedAt: '2026-10-21T03:10:33.396123Z',
    );
  }

  @override
  Future<GradeTermsResponse> gradeTerms() async => const GradeTermsResponse(
    terms: [
      ScheduleTerm(id: '2026-2027-1', name: '2026-2027学年第1学期', selected: true),
    ],
  );

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async => gradesFixture;

  @override
  Future<TodayResponse> today({bool forceRefresh = false}) async =>
      todayFixture;

  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) {
    final completer = Completer<CheckInResponse>();
    checkinRequests.add(completer);
    return completer.future;
  }

  final historyDates = <String>[];
  @override
  Future<CheckInResponse> checkinOnDate(
    String date, {
    bool forceRefresh = false,
  }) {
    historyDates.add(date);
    return checkin(forceRefresh: forceRefresh);
  }

  @override
  Future<LibraryVenuesResponse> libraryVenues({
    bool forceRefresh = false,
  }) async => libraryVenuesResult;
  @override
  Future<LibraryAreasResponse> libraryAreas(String libraryId) async =>
      libraryAreasResult;
  @override
  Future<LibrarySlotsResponse> librarySlots(String areaId) async =>
      librarySlotsResult;
  @override
  Future<LibrarySeatsResponse> librarySeats({
    required String areaId,
    required LibrarySlot slot,
  }) async => librarySeatsResult;
  @override
  Future<LibraryBookingsResponse> libraryBookings({
    bool forceRefresh = false,
  }) async => libraryBookingsResult;

  @override
  Future<HomeworkDetailResponse> homeworkDetail(
    String assignmentId, {
    bool forceRefresh = false,
  }) async => const HomeworkDetailResponse(
    content: '合成作业说明',
    status: '已提交',
    stale: false,
  );
  final historyPages = <int>[];
  final historyRequests = <Completer<LibraryHistoryResponse>>[];
  @override
  Future<LibraryStatsRead> libraryStats({bool forceRefresh = false}) async =>
      const LibraryStatsRead();
  @override
  Future<LibraryHistoryResponse> libraryHistory(
    int page, {
    bool forceRefresh = false,
  }) {
    historyPages.add(page);
    final request = Completer<LibraryHistoryResponse>();
    historyRequests.add(request);
    return request.future;
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async =>
      homeworkFixture;
}

/// Open a feature from the "更多" surface, the way a user reaches every
/// feature that is not a primary tab.
Future<void> openMore(WidgetTester tester, String label) async {
  await tester.tap(find.text('更多').first);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

Future<void> start(WidgetTester tester, ControlledService service) async {
  tester.view.physicalSize = const Size(430, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(GinkgoApp(service: service));
  await tester.pumpAndSettle();
  await openMore(tester, '空教室');
  await tester.tap(find.text('查询空教室'));
  await tester.pump();
}

/// Complete every pending sign-in read.
///
/// The workbench keeps its own sign-in section, so the app may hold more than
/// one outstanding request. The page under test is asserted by its own
/// scroll area, never by a global text match.
void completeCheckin(ControlledService service, CheckInResponse response) {
  for (final request in service.checkinRequests) {
    if (!request.isCompleted) request.complete(response);
  }
}

Future<void> openCheckin(WidgetTester tester, ControlledService service) async {
  tester.view.physicalSize = const Size(430, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(GinkgoApp(service: service));
  await tester.pumpAndSettle();
  // The workbench reads the day's check-in state itself. Answer that read so
  // the module read below is the one these tests drive.
  for (final pending in service.checkinRequests) {
    if (!pending.isCompleted) pending.complete(checkInFixture);
  }
  await tester.pumpAndSettle();
  await tester.tap(find.text('更多').first);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('课程签到').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('课程签到').first);
  // The page starts loading immediately; a repeating spinner would make
  // pumpAndSettle time out, so drive the route transition explicitly.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(mockLocalTaskSupportDirectory);
  testWidgets('latest query wins when native responses finish out of order', (
    tester,
  ) async {
    final service = ControlledService();
    await start(tester, service);
    service.requests[0].complete(empty);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoSearchTextField), '101');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.enterText(find.byType(CupertinoSearchTextField), '不存在');
    await tester.pump(const Duration(milliseconds: 260));
    service.requests.last.complete(empty);
    await tester.pumpAndSettle();
    service.requests[1].complete(failure);
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的空教室'), findsOneWidget);
    expect(find.text('数据格式无法识别，请重试'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('domain error is visible and retry can recover', (tester) async {
    final service = ControlledService();
    await start(tester, service);
    service.requests.single.complete(failure);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('重试'));
    await tester.tap(find.text('重试'));
    await tester.pump();
    service.requests.last.complete(empty);
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的空教室'), findsOneWidget);
    expect(find.text('数据格式无法识别，请重试'), findsNothing);
  });
  testWidgets('disposed page ignores an in-flight result', (tester) async {
    final service = ControlledService();
    await start(tester, service);
    service.requests.single.complete(empty);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoSearchTextField), '101');
    await tester.pump(const Duration(milliseconds: 260));
    // A scope change is allowed after a pending filter result is superseded by
    // another interaction; refresh completion after disposal must also be safe.
    await tester.pumpWidget(const CupertinoApp(home: Text('其他页面')));
    service.requests.last.complete(failure);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('wide layout groups services and opens schedule lazily', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: ControlledService()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('desktop-sidebar-schedule')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-search-toggle')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'workspace exposes settings before scrolling and returns to its tab',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(GinkgoApp(service: ControlledService()));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('更多'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('more-account-settings')), findsOneWidget);
      final entry = find.byKey(const Key('more-account-settings'));
      expect(tester.getRect(entry).top, lessThan(300));
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text('网络路线'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('更多').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('课程签到').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('课程签到').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('checkin-scroll')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overlapping timetable courses stack into a full-width card with conflict badge',
    (tester) async {
      const first = ScheduleCourse(
        id: 'overlap-a',
        name: '示例课程甲',
        day: 1,
        startSection: 1,
        endSection: 3,
        startTime: '08:00',
        endTime: '10:45',
      );
      const second = ScheduleCourse(
        id: 'overlap-b',
        name: '示例课程乙',
        day: 1,
        startSection: 2,
        endSection: 4,
        startTime: '08:55',
        endTime: '11:40',
      );
      List<ScheduleCourse>? tappedCluster;
      await tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: SingleChildScrollView(
              child: ScheduleGrid(
                courses: const [first, second],
                onCourseTap: (_) {},
                onConflictTap: (cluster) => tappedCluster = cluster,
              ),
            ),
          ),
        ),
      );
      final card = find.byKey(const Key('schedule-grid-course-overlap-a'));
      expect(card, findsOneWidget);
      expect(tester.getRect(card).width, greaterThan(45));
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('08:00'), findsWidgets);
      await tester.tap(card);
      await tester.pump();
      expect(tappedCluster?.map((c) => c.id).toList(), [
        'overlap-a',
        'overlap-b',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('floating campus menu remains accessible and applies selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: ControlledService()));
    await tester.pumpAndSettle();
    await openMore(tester, '空教室');
    await tester.tap(find.text('校区'));
    await tester.pumpAndSettle();
    expect(find.text('沙河'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('沙河'));
    await tester.pumpAndSettle();
    expect(find.text('沙河'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('custom typography survives Cupertino navigation transitions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: ControlledService()));
    await tester.pumpAndSettle();
    await openMore(tester, '空教室');
    final rules = find.text('查看共享规则示例');
    await tester.ensureVisible(rules);
    await tester.tap(rules);
    await tester.pumpAndSettle();
    expect(find.text('共享规则示例'), findsWidgets);
    expect(find.byType(GinkgoLoadingView), findsNothing);
    expect(find.byType(GinkgoActivity), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('large text in dark mode has no layout overflow', (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final preferences = AppPreferences(writer: (_) async {});
    addTearDown(preferences.dispose);
    await tester.pumpWidget(
      GinkgoApp(
        service: ControlledService(),
        brightness: Brightness.dark,
        preferences: preferences,
      ),
    );
    await tester.pumpAndSettle();
    await preferences.update(textSize: 1.8);
    await tester.pumpAndSettle();
    final context = tester.element(find.text('今天').first);
    expect(CupertinoTheme.brightnessOf(context), Brightness.dark);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    for (final title in ['课表', '作业', '更多']) {
      await tester.tap(find.text(title).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: title);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'schedule term switching, detail and unavailable week preserve courses',
    (tester) async {
      final service = ControlledService();
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(GinkgoApp(service: service));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('课表'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('更新于 10月21日 11:10'), findsOneWidget);
      expect(find.textContaining('03:10:33.396'), findsNothing);
      await tester.tap(find.text('每日清单'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('schedule-course-u-0-1-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('schedule-course-u-0-1-1')));
      await tester.pumpAndSettle();
      expect(find.text('课程详情'), findsOneWidget);
      expect(find.text('08:00'), findsOneWidget);
      await tester.tap(find.byType(CupertinoNavigationBarBackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026-2027学年第1学期'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025-2026学年第2学期'));
      await tester.pumpAndSettle();
      expect(service.requestedScheduleTerm, '2025-2026-2');
      expect(find.text('2025-2026学年第2学期'), findsOneWidget);
      await tester.tap(find.byKey(const Key('schedule-week-3')));
      await tester.pumpAndSettle();
      expect(find.textContaining('第 3 周尚未缓存'), findsOneWidget);
      expect(find.byKey(const Key('schedule-course-u-0-1-1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'schedule search matches teacher/place and has a clear empty state',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = AppPreferences(writer: (_) async {});
      addTearDown(preferences.dispose);
      await tester.pumpWidget(
        GinkgoApp(service: ControlledService(), preferences: preferences),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('课表'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule-search-toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('schedule-search')), '张三');
      await tester.pumpAndSettle();
      expect(find.text('算法设计与分析'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('schedule-search')), '不存在');
      await tester.pumpAndSettle();
      expect(find.text('没有匹配的课程'), findsOneWidget);
      expect(find.text('算法设计与分析'), findsNothing);
      await tester.enterText(find.byKey(const Key('schedule-search')), '');
      await preferences.update(textSize: 1.8);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('today tab shows date and today courses', (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: ControlledService()));
    await tester.pumpAndSettle();

    expect(find.text('2026年10月20日 · 周二'), findsOneWidget);
    expect(find.byKey(const Key('today-course-0-算法设计与分析')), findsNothing);
    await tester.tap(find.byKey(const Key('today-toggle-courses')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('today-course-0-算法设计与分析')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grades tab shows summary and course scores', (tester) async {
    final service = ControlledService();
    tester.view.physicalSize = const Size(430, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: service));
    await tester.pumpAndSettle();
    await openMore(tester, '成绩');

    expect(find.text('加权平均'), findsOneWidget);
    expect(find.text('90.3'), findsOneWidget);
    expect(find.text('平均绩点'), findsOneWidget);
    expect(find.text('3.82'), findsOneWidget);
    expect(find.text('总学分'), findsOneWidget);
    expect(find.byKey(const Key('grade-course-a')), findsOneWidget);
    expect(find.byKey(const Key('grade-course-b')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('homework tab filters pending and submitted items', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: ControlledService()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('作业'));
    await tester.pumpAndSettle();

    expect(find.text('待提交 1'), findsOneWidget);
    expect(find.text('已提交 1'), findsOneWidget);
    // Default view focuses on active pending work (`作业二`), not submitted items.
    expect(find.text('作业二'), findsOneWidget);
    expect(find.text('作业一'), findsNothing);
    expect(find.text('教师 · 张三'), findsNothing);

    await tester.tap(find.byKey(const Key('homework-filter-all')));
    await tester.pumpAndSettle();
    expect(find.text('作业一'), findsOneWidget);
    expect(find.text('作业二'), findsOneWidget);
    expect(find.text('已提交 · 截止'), findsNothing);
    // The summary and the submitted row use the same status vocabulary.
    expect(
      find.descendant(
        of: find.byKey(const Key('homework-spoc:a')),
        matching: find.text('已提交'),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('homework-search')), '张三');
    await tester.pumpAndSettle();
    expect(find.text('作业一'), findsOneWidget);
    expect(find.text('作业二'), findsNothing);
    await tester.enterText(find.byKey(const Key('homework-search')), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('homework-spoc:a')));
    await tester.pumpAndSettle();
    expect(find.text('作业详情'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('授课教师'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('授课教师'), findsOneWidget);
    expect(find.text('张三'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('合成作业说明'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('合成作业说明'), findsOneWidget);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('homework-filter-pending')));
    await tester.pumpAndSettle();
    expect(find.text('作业二'), findsOneWidget);
    expect(find.text('作业一'), findsNothing);
    await tester.enterText(find.byKey(const Key('homework-search')), '不存在');
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的作业'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library tab shows current bookings and venues', (tester) async {
    final service = ControlledService();
    tester.view.physicalSize = const Size(430, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: service));
    await tester.pumpAndSettle();
    // The library is a primary tab; the former resource hub is gone.
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('图书馆'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('当前预约'), findsOneWidget);
    expect(find.text('学院路馆 · A区 · 12号'), findsOneWidget);
    expect(find.text('使用中'), findsOneWidget);
    expect(find.byKey(const Key('library-find-seats')), findsOneWidget);
    expect(find.byKey(const Key('library-books')), findsOneWidget);
    expect(find.byKey(const Key('library-loans-entry')), findsOneWidget);
    expect(find.text('选择场馆'), findsNothing);
    await tester.tap(find.byKey(const Key('library-find-seats')));
    await tester.pumpAndSettle();
    expect(find.text('选择场馆'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('座可用 · 共 30 座'), findsOneWidget);
    expect(find.byKey(const Key('library-public-stats')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library separates ended and unrecognized booking states', (
    tester,
  ) async {
    final service = ControlledService()
      ..libraryBookingsResult = const LibraryBookingsResponse(
        bookings: [
          LibraryBooking(
            id: 'current',
            title: '当前合成预约',
            areaName: 'A区',
            seatNumber: '12',
            day: '2026-10-31',
            startTime: '08:00',
            endTime: '12:00',
            statusName: '使用中',
          ),
          LibraryBooking(
            id: 'ended',
            title: '已取消合成预约',
            areaName: 'B区',
            seatNumber: '03',
            day: '2026-10-30',
            startTime: '08:00',
            endTime: '12:00',
            statusName: '已取消',
          ),
          LibraryBooking(
            id: 'unknown',
            title: '未知状态合成预约',
            areaName: 'C区',
            seatNumber: '08',
            day: '2026-11-01',
            startTime: '08:00',
            endTime: '12:00',
            statusName: '尚未结束（状态待核实）',
            actions: ['cancel'],
          ),
        ],
        fromCache: false,
        stale: false,
      );
    tester.view.physicalSize = const Size(430, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: service));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('图书馆'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-booking-current')), findsOneWidget);
    expect(find.byKey(const Key('library-booking-ended')), findsNothing);
    expect(find.byKey(const Key('library-booking-unknown')), findsOneWidget);
    expect(find.text('待核实状态'), findsOneWidget);
    expect(
      find.byKey(const Key('library-action-unknown-cancel')),
      findsOneWidget,
    );
    expect(find.text('已取消合成预约'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'library booking with active leave/checkout flags and slash path renders cleanly under current bookings',
    (tester) async {
      final service = ControlledService()
        ..libraryBookingsResult = const LibraryBookingsResponse(
          bookings: [
            LibraryBooking(
              id: 'active-live',
              title: '学院路校区图书馆/四楼/四层中文借阅室东区',
              areaName: '四层中文借阅室东区',
              seatNumber: '',
              day: '2026-11-26',
              startTime: '10:06',
              endTime: '23:00',
              statusName: '',
              actions: ['leave', 'checkout'],
            ),
          ],
          fromCache: false,
          stale: false,
        );
      tester.view.physicalSize = const Size(430, 1300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(GinkgoApp(service: service));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('图书馆'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('四层中文借阅室东区'), findsOneWidget);
      expect(find.text('学院路校区图书馆 · 四楼'), findsOneWidget);
      expect(find.text('使用中'), findsOneWidget);
      expect(find.text('暂离'), findsOneWidget);
      expect(find.text('离馆'), findsOneWidget);
      expect(find.text('待核实状态'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('library drills from venue to area, slot and seats', (
    tester,
  ) async {
    final service = ControlledService();
    tester.view.physicalSize = const Size(430, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: service));
    await tester.pumpAndSettle();
    // The library is a primary tab; the former resource hub is gone.
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('图书馆'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('library-find-seats')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-venue-v1')));
    await tester.pumpAndSettle();
    expect(find.text('区域'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('座可用 · 共 20 座'), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-area-a1')));
    await tester.pumpAndSettle();
    // Single-slot areas skip the redundant slot picker and open seats directly.
    expect(find.byKey(const Key('library-seat-s1')), findsOneWidget);
    expect(find.text('A-01'), findsOneWidget);
    expect(find.text('空闲'), findsOneWidget);
    expect(find.text('已占用'), findsOneWidget);
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    expect(find.text('A-02'), findsNothing);
    await tester.enterText(find.byKey(const Key('library-seat-search')), '不存在');
    await tester.pumpAndSettle();
    expect(find.text('没有符合条件的座位'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'library history retains the previous page on failure and retries the requested page',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = ControlledService();
      await tester.pumpWidget(GinkgoApp(service: service));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoTabBar),
          matching: find.text('图书馆'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-history')));
      await tester.pump();
      service.historyRequests.last.complete(
        LibraryHistoryResponse(
          bookings: libraryBookingsFixture.bookings,
          page: 1,
          pageSize: 40,
          total: 42,
          hasNext: true,
          fromCache: false,
          stale: false,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-history-next')));
      await tester.pump();
      service.historyRequests.last.complete(
        const LibraryHistoryResponse(
          bookings: [],
          page: 2,
          pageSize: 40,
          hasNext: false,
          fromCache: false,
          stale: false,
          failure: FailureCode.serviceUnavailable,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('第 1 页'), findsOneWidget);
      expect(find.textContaining('保留上次读取的第 1 页'), findsOneWidget);
      await tester.tap(find.text('重试'));
      await tester.pump();
      expect(service.historyPages, [1, 2, 2]);
      service.historyRequests.last.complete(
        const LibraryHistoryResponse(
          bookings: [],
          page: 2,
          pageSize: 40,
          hasNext: false,
          fromCache: false,
          stale: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('本页没有预约记录'), findsOneWidget);
      expect(
        tester
            .widget<CupertinoButton>(
              find.byKey(const Key('library-history-next')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('library empty state is explicit, not an error', (tester) async {
    final service = ControlledService()
      ..libraryVenuesResult = const LibraryVenuesResponse(
        venues: [],
        fromCache: false,
        stale: false,
      )
      ..libraryBookingsResult = const LibraryBookingsResponse(
        bookings: [],
        fromCache: false,
        stale: false,
      );
    tester.view.physicalSize = const Size(430, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GinkgoApp(service: service));
    await tester.pumpAndSettle();
    // The library is a primary tab; the former resource hub is gone.
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('图书馆'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('当前没有进行中的预约'), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-find-seats')));
    await tester.pumpAndSettle();
    expect(find.text('暂无可用场馆'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'checkin history ignores old requests and retains the actual date on failure',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = ControlledService();
      await openCheckin(tester, service);
      service.checkinRequests.last.complete(checkInFixture);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin-history')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final first = service.historyDates.last;
      await tester.tap(find.byKey(const Key('checkin-previous-day')));
      await tester.pump();
      final selected = service.historyDates.last;
      service.checkinRequests.last.complete(
        CheckInResponse(
          date: selected,
          courses: checkInFixture.courses,
          fromCache: false,
          stale: false,
        ),
      );
      await tester.pumpAndSettle();
      // The older history-mode read must never replace the selected day.
      service.checkinRequests[service.checkinRequests.length - 2].complete(
        CheckInResponse(
          date: first,
          courses: [],
          fromCache: false,
          stale: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('当天 3 节课'), findsOneWidget);
      await tester.tap(find.byKey(const Key('checkin-previous-day')));
      await tester.pump();
      service.checkinRequests.last.complete(
        const CheckInResponse(
          date: '',
          courses: [],
          fromCache: false,
          stale: false,
          failure: FailureCode.serviceUnavailable,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('checkin-scroll')),
          matching: find.text('正在保留 $selected 的结果'),
        ),
        findsOneWidget,
      );
      expect(find.text('当天 3 节课'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('checkin shows the day, statuses and read-only boundary', (
    tester,
  ) async {
    final service = ControlledService();
    await openCheckin(tester, service);
    completeCheckin(service, checkInFixture);
    await tester.pumpAndSettle();

    expect(find.text('2026年10月20日 · 周二'), findsOneWidget);
    expect(find.text('今天 3 节课'), findsOneWidget);
    expect(find.text('已签到 1 · 未签到 1 · 待确认 1'), findsOneWidget);
    expect(find.text('核对 15:30'), findsOneWidget);
    expect(find.text('08:00–09:35 · 主楼A101 · 张老师'), findsOneWidget);
    expect(find.textContaining('2026-10-20 08:00:00'), findsNothing);
    expect(find.text('高等数学'), findsOneWidget);
    // The workbench keeps its own sign-in section behind this page, so the
    // status words are asserted inside the sign-in page only.
    final checkinPage = find.byKey(const Key('checkin-scroll'));
    expect(
      find.descendant(of: checkinPage, matching: find.text('未签到')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: checkinPage, matching: find.text('已签到')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: checkinPage, matching: find.text('待确认')),
      findsOneWidget,
    );
    expect(find.textContaining('合并 2 条'), findsWidgets);
    expect(find.textContaining('记录不一致'), findsWidgets);
    expect(find.textContaining('演示模式仅展示合成签到码'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkin empty day is an empty state, not an error', (
    tester,
  ) async {
    final service = ControlledService();
    await openCheckin(tester, service);
    completeCheckin(service, emptyCheckIn);
    await tester.pumpAndSettle();

    expect(find.text('今天没有课程'), findsWidgets);
    expect(find.textContaining('演示模式仅展示合成签到码'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkin failure is visible and retry can recover', (
    tester,
  ) async {
    final service = ControlledService();
    await openCheckin(tester, service);
    completeCheckin(
      service,
      const CheckInResponse(
        date: '2026-10-20',
        courses: [],
        fromCache: false,
        stale: false,
        failure: FailureCode.changedResponse,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('checkin-scroll')),
        matching: find.text('数据格式无法识别，请重试'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('重试'));
    await tester.tap(find.text('重试'));
    await tester.pump();
    service.checkinRequests.last.complete(checkInFixture);
    await tester.pumpAndSettle();
    expect(find.text('高等数学'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('checkin keeps the last snapshot when a refresh fails', (
    tester,
  ) async {
    final service = ControlledService();
    await openCheckin(tester, service);
    completeCheckin(service, checkInFixture);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.refresh));
    await tester.pump();
    service.checkinRequests.last.complete(
      CheckInResponse(
        date: '2026-10-20',
        courses: checkInFixture.courses,
        fetchedAt: checkInFixture.fetchedAt,
        fromCache: true,
        stale: true,
        failure: FailureCode.serviceUnavailable,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('正在显示上次结果'), findsOneWidget);
    expect(find.text('高等数学'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('checkin-scroll')),
        matching: find.text('待确认'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
