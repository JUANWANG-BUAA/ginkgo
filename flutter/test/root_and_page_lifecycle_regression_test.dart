import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/grade_simulator.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/learning_context.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart'
    show BykcPart, CgyyBookingGateway;
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_page.dart';
import 'package:ginkgo_mirror/features/cgyy/cgyy_booking_page.dart';
import 'package:ginkgo_mirror/features/checkin/checkin_page.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/features/learning/learning_course_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_widgets.dart'
    show ScheduleViewMode;
import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/platform/update_gate.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

import 'cgyy_booking_safety_test.dart' show SafetyGateway;
import 'mirror_widget_test.dart' show ControlledService;
import 'session_widget_test.dart' show FakeService, signedIn, signedOut;

class _DelayedMemoryStore implements LocalFeatureStore {
  final Map<String, String> _data = {};

  String _key(String account, String namespace) => '$account::$namespace';

  void seed(String account, String namespace, String value) {
    _data[_key(account, namespace)] = value;
  }

  @override
  Future<String?> read(String account, String namespace) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return _data[_key(account, namespace)];
  }

  @override
  Future<void> write(String account, String namespace, String content) async {
    _data[_key(account, namespace)] = content;
  }

  @override
  Future<void> delete(String account, String namespace) async {
    _data.remove(_key(account, namespace));
  }
}

class _RaceRestoreService extends FakeService {
  _RaceRestoreService(this.restoreCompleter)
    : super(restoreResponse: signedOut, loginResponse: signedIn);

  final Completer<SessionResponse> restoreCompleter;

  @override
  Future<SessionResponse> restoreSession() => restoreCompleter.future;
}

class _GradesAndScheduleService extends ControlledService {
  @override
  bool get isDemo => false;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async => const ScheduleResponse(
    terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
    weeks: [
      ScheduleWeek(
        number: 5,
        startDate: '2026-10-12',
        endDate: '2026-10-18',
        current: true,
      ),
    ],
    termId: '20261',
    weekNumber: 5,
    courses: [
      ScheduleCourse(
        id: 'off-1',
        name: '编译原理',
        day: 1,
        startSection: 1,
        endSection: 2,
      ),
    ],
    exams: [],
    fetchedAt: '2026-10-12T08:00:00+08:00',
  );

  @override
  Future<GradeTermsResponse> gradeTerms() async => const GradeTermsResponse(
    terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
  );

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async => const GradeResponse(
    termId: '20261',
    courses: [
      GradeCourse(
        id: 'g-1',
        name: '编译原理',
        score: '92',
        credit: 3.0,
        courseType: '必修',
      ),
    ],
    summary: GradeSummary(
      courseCount: 1,
      creditTotal: 3.0,
      weightedAverage: 92.0,
      gradePointAverage: 3.9,
    ),
    fetchedAt: '2026-10-12T08:00:00+08:00',
  );
}

class _DelayedColumnsLearningService implements CourseLearningContextGateway {
  final columnsCompleter = Completer<LearningRead<List<LearningColumn>>>();
  int announcementCalls = 0;

  @override
  Future<LearningRead<List<LearningColumn>>> learningColumns(
    String course, {
    bool forceRefresh = false,
  }) => columnsCompleter.future;

  @override
  Future<LearningCapabilities> learningCapabilities(String course) async =>
      const LearningCapabilities();

  @override
  Future<LearningRead<List<CourseAnnouncement>>> courseAnnouncementsIn(
    String course,
    String column, {
    bool forceRefresh = false,
  }) async {
    announcementCalls++;
    return LearningRead([
      const CourseAnnouncement('ann-1', '期中考试通知', '2026-10-20'),
    ]);
  }

  @override
  Future<CourseAnnouncementDetail> courseAnnouncementDetailIn(
    String course,
    String column,
    String id,
  ) async => CourseAnnouncementDetail(
    id: 'ann-1',
    title: '期中考试通知',
    content: '正文',
    attachments: const [],
  );

  @override
  Future<LearningRead<List<CourseAssessment>>> courseAssessmentsIn(
    String course,
    String column, {
    bool forceRefresh = false,
  }) async => LearningRead(const []);

  @override
  Future<LearningRead<CourseResourcePage>> courseResourcesAt(
    String course, {
    List<String> path = const [],
    int page = 1,
    bool forceRefresh = false,
  }) async {
    if (path.isEmpty) {
      return LearningRead(
        CourseResourcePage(
          const [
            CourseResource(
              id: 'folder-1',
              name: '课件目录',
              folder: true,
              downloadable: false,
            ),
          ],
          1,
          false,
        ),
      );
    }
    return LearningRead(CourseResourcePage(const [], 1, false));
  }

  @override
  Future<LearningDownload> courseResourceDownloadAt(
    String course,
    String id, {
    List<String> path = const [],
    int page = 1,
  }) => throw UnimplementedError();

  @override
  Future<LearningDownload> courseAnnouncementAttachmentIn(
    String course,
    String column,
    String id,
    String file,
  ) => throw UnimplementedError();
}

void main() {
  setUp(SessionMemoryCache.shared.clearAll);

  testWidgets(
    'GinkgoRoot discards late restoreSession completion after user signs out',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final restoreCompleter = Completer<SessionResponse>();
      final service = _RaceRestoreService(restoreCompleter);

      await tester.pumpWidget(
        GinkgoRoot(
          liveService: service,
          preferences: prefs,
          initialSessionHint: const OfflineSessionHint(
            account: 'sy2501001',
            name: '李文',
          ),
        ),
      );
      await tester.pump();

      // Open settings from desktop sidebar and sign out while cached startup
      // restoreSession is still pending.
      await tester.tap(find.byKey(const Key('desktop-sidebar-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-sign-out')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-submit')), findsOneWidget);

      // Late restoreSession from before sign-out completes with signedIn; must be ignored.
      restoreCompleter.complete(signedIn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
      expect(prefs.explicitSignOut, isTrue);
    },
  );

  testWidgets(
    'SchedulePage restores saved custom courses even while initial load runs concurrently',
    (tester) async {
      final store = _DelayedMemoryStore();
      store.seed(
        'sy2501001',
        kCustomScheduleNamespace,
        CustomScheduleCourse.encodeList(const [
          CustomScheduleCourse(
            id: '${kCustomCourseIdPrefix}1',
            name: '课题组例会',
            day: 1,
            startSection: 3,
            endSection: 4,
            startWeek: 1,
            endWeek: 16,
          ),
        ]),
      );

      await tester.pumpWidget(
        ginkgoApp(
          home: SchedulePage(
            service: _GradesAndScheduleService(),
            accountId: 'sy2501001',
            fileActions: PlatformActions(localFeatureStore: store),
            initialViewMode: ScheduleViewMode.dayList,
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 50));

      expect(find.textContaining('课题组例会'), findsOneWidget);
    },
  );

  testWidgets(
    'GradesPage restores saved custom GPA presets even while initial load runs concurrently',
    (tester) async {
      final store = _DelayedMemoryStore();
      store.seed(
        'sy2501001',
        kGradeSimPresetsNamespace,
        GradeRulePreset.encodeList(const [
          GradeRulePreset(
            name: '自定义核心试算',
            includeCourseTypes: ['必修'],
          ),
        ]),
      );

      await tester.pumpWidget(
        ginkgoApp(
          home: GradesPage(
            service: _GradesAndScheduleService(),
            accountId: 'sy2501001',
            localStore: store,
          ),
        ),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 50));

      await tester.tap(find.byKey(const Key('grades-simulator-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grade-sim-preset-picker')));
      await tester.pumpAndSettle();

      expect(find.text('自定义核心试算'), findsOneWidget);
    },
  );

  testWidgets(
    'CgyyBookingPage isolates drafts per gateway and clears them on sign-out cache clear',
    (tester) async {
      final gatewayA = SafetyGateway();
      final gatewayB = SafetyGateway();

      await tester.pumpWidget(
        ginkgoApp(
          home: CgyyBookingPage(
            key: const ValueKey('acct-a'),
            gateway: gatewayA,
            siteId: 1,
            siteName: '合成场馆',
            date: '2026-10-25',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final phoneField = find.byWidgetPredicate(
        (w) => w is CupertinoTextField && w.placeholder == '手机号（11 位）',
      );
      await tester.scrollUntilVisible(
        phoneField,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(phoneField, '13800000000');
      await tester.pump();

      // Dispose Account A's page to save draft, then open Account B's page.
      await tester.pumpWidget(
        ginkgoApp(
          home: CgyyBookingPage(
            key: const ValueKey('acct-b'),
            gateway: gatewayB,
            siteId: 1,
            siteName: '合成场馆',
            date: '2026-10-25',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('13800000000'), findsNothing);

      // Re-opening Account A's gateway restores draft until SessionMemoryCache.clearAll().
      await tester.pumpWidget(
        ginkgoApp(
          home: CgyyBookingPage(
            key: const ValueKey('acct-a-reopen'),
            gateway: gatewayA,
            siteId: 1,
            siteName: '合成场馆',
            date: '2026-10-25',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('13800000000'), findsOneWidget);

      SessionMemoryCache.shared.clearAll();
      await tester.pumpWidget(
        ginkgoApp(
          home: CgyyBookingPage(
            key: const ValueKey('acct-a-after-signout'),
            gateway: gatewayA,
            siteId: 1,
            siteName: '合成场馆',
            date: '2026-10-25',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('13800000000'), findsNothing);
    },
  );

  testWidgets(
    'LearningCoursePage retains in-flight column discovery across resource folder navigation',
    (tester) async {
      final service = _DelayedColumnsLearningService();
      await tester.pumpWidget(
        ginkgoApp(
          home: LearningCoursePage(
            course: const LearningCourse(
              id: 'course-1',
              name: '分布式系统',
              sourceUrl: 'https://example.invalid/course/1',
            ),
            service: service,
            accountId: 'sy2501001',
            saveFile: null,
          ),
        ),
      );
      await tester.pump();

      // Navigate into a resource folder BEFORE learningColumns resolves.
      await tester.tap(find.text('课件目录'));
      await tester.pump();

      // Now complete learningColumns with a single announcement column.
      service.columnsCompleter.complete(
        LearningRead(const [
          LearningColumn(
            id: 'col-ann',
            name: '课程公告',
            kind: 'announcement',
          ),
        ]),
      );
      await tester.pumpAndSettle();

      // Switching to Announcements tab should auto-load from the discovered column.
      await tester.tap(find.text('公告'));
      await tester.pumpAndSettle();

      expect(service.announcementCalls, 1);
      expect(find.text('期中考试通知'), findsOneWidget);
    },
  );

  testWidgets(
    'CourseVisibilityScope.read does not subscribe and account change replaces controller',
    (tester) async {
      final created = <CourseVisibility>[];
      var reads = 0;

      Widget buildTree(String account) => ginkgoApp(
        home: CourseVisibilityScope(
          account: account,
          controllerFactory: (acct) {
            final c = CourseVisibility(acct);
            created.add(c);
            return c;
          },
          child: Builder(
            builder: (context) {
              reads++;
              final v = CourseVisibilityScope.read(context);
              return Text(v?.account ?? 'none');
            },
          ),
        ),
      );

      await tester.pumpWidget(buildTree('sy2501001'));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(created.single.isDisposed, isFalse);

      // Mutating CourseVisibility must not rebuild a widget that only used .read().
      await created.single.setHidden('spoc', 'c1', true);
      await tester.pump();
      expect(reads, 1);

      // Switching account disposes the old controller and creates a new isolated one.
      await tester.pumpWidget(buildTree('sy2501002'));
      await tester.pumpAndSettle();
      expect(created, hasLength(2));
      expect(created.first.isDisposed, isTrue);
      expect(created.last.isDisposed, isFalse);
      expect(created.last.hidden('spoc', 'c1'), isFalse);
      expect(find.text('sy2501002'), findsOneWidget);
    },
  );

  testWidgets(
    'SensitiveBalanceToolbar and AdaptiveGroupedPageScaffold support mobile and desktop',
    (tester) async {
      var toggled = 0;
      var refreshed = 0;

      for (final width in [390.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ginkgoApp(
            home: AdaptiveGroupedPageScaffold(
              title: '余额总览',
              section: '校园',
              subtitle: '测试页面',
              icon: CupertinoIcons.creditcard,
              trailingBuilder: (desktop) => SensitiveBalanceToolbar(
                desktop: desktop,
                busy: false,
                refreshKey: const Key('test-refresh'),
                refreshLabel: '刷新',
                onRefresh: () => refreshed++,
                showToggle: true,
                revealed: true,
                toggleKey: const Key('test-toggle'),
                onToggleVisibility: () => toggled++,
              ),
              children: const [Text('内容区域')],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('内容区域'), findsOneWidget);
        await tester.tap(find.byKey(const Key('test-toggle')));
        await tester.tap(find.byKey(const Key('test-refresh')));
        await tester.pump();
      }

      expect(toggled, 2);
      expect(refreshed, 2);
    },
  );

  testWidgets(
    'GinkgoRoot UpdateGate resolution does not disturb signed-in workspace state',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateCompleter = Completer<UpdateGate?>();
      final service = FakeService(
        restoreResponse: signedIn,
        loginResponse: signedIn,
      );

      await tester.pumpWidget(
        GinkgoRoot(
          liveService: service,
          preferences: prefs,
          loadUpdateGate: () => gateCompleter.future,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('今天'), findsWidgets);

      gateCompleter.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('今天'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CgyyBookingPage survives non-numeric draft participant count without throwing during build',
    (tester) async {
      final gateway = SafetyGateway();
      SessionMemoryCache.shared.writeCgyyDraft(
        gateway,
        '1:2026-10-25',
        const CgyyDraftSnapshot(
          phone: '13800000000',
          theme: '合成主题',
          count: '',
          content: '合成内容',
          joiners: '合成人员',
        ),
      );

      await tester.pumpWidget(
        ginkgoApp(
          home: CgyyBookingPage(
            gateway: gateway,
            siteId: 1,
            siteName: '合成场馆',
            date: '2026-10-25',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('合成主题'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeworkPage clears stale search and item counters when service switches',
    (tester) async {
      final first = _HomeworkOneItemService('作业 A');
      final second = _HomeworkPendingService();

      await tester.pumpWidget(
        ginkgoApp(
          home: HomeworkPage(
            service: first,
            fileActions: const PlatformActions(),
            now: DateTime(2026, 10, 12, 10),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('作业 A'), findsOneWidget);

      await tester.pumpWidget(
        ginkgoApp(
          home: HomeworkPage(
            service: second,
            fileActions: const PlatformActions(),
            now: DateTime(2026, 10, 12, 10),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('作业 A'), findsNothing);
      second.completer.complete(
        const HomeworkResponse(termName: '2026 秋', termCode: '20261', items: []),
      );
      await tester.pumpAndSettle();
      expect(find.text('作业 A'), findsNothing);
    },
  );

  testWidgets(
    'CgyyBookingPage in-place didUpdateWidget keeps dirty false and drops stale prepare confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final gatewayA = SafetyGateway();
      final gatewayB = SafetyGateway();
      final activeGateway = ValueNotifier<CgyyBookingGateway>(gatewayA);
      addTearDown(activeGateway.dispose);

      Widget host() => ginkgoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            child: const Text('进入预约'),
            onPressed: () => Navigator.of(context).push<void>(
              CupertinoPageRoute(
                builder: (_) => ValueListenableBuilder<CgyyBookingGateway>(
                  valueListenable: activeGateway,
                  builder: (_, gateway, _) => CgyyBookingPage(
                    gateway: gateway,
                    siteId: 1,
                    siteName: '合成场馆',
                    date: '2026-10-25',
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      Future<void> enterDraft(WidgetTester tester) async {
        await tester.tap(find.text('时段 1'));
        await tester.pump();
        for (final (label, value) in [
          ('手机号（11 位）', '13800000000'),
          ('活动主题', '旧账号主题'),
          ('活动内容', '旧账号内容'),
          ('参与人说明', '旧账号人员'),
        ]) {
          final field = find.byWidgetPredicate(
            (w) => w is CupertinoTextField && w.placeholder == label,
          );
          await tester.enterText(field, value);
        }
        tester.testTextInput.hide();
        await tester.pumpAndSettle();
      }

      // Part A: in-place switch must not flip dirty=true when restoring an empty draft.
      await tester.pumpWidget(host());
      await tester.tap(find.text('进入预约'));
      await tester.pumpAndSettle();
      await enterDraft(tester);

      activeGateway.value = gatewayB;
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('cgyy-booking-back')));
      await tester.pumpAndSettle();
      expect(find.text('放弃未保存的预约？'), findsNothing);
      expect(find.text('进入预约'), findsOneWidget);
      expect(
        SessionMemoryCache.shared.readCgyyDraft(gatewayB, '1:2026-10-25'),
        isNull,
      );

      // Part B: in-place switch while confirm dialog is open must abort prepare().
      activeGateway.value = gatewayA;
      await tester.tap(find.text('进入预约'));
      await tester.pumpAndSettle();
      await enterDraft(tester);

      await tester.scrollUntilVisible(
        find.text('确认信息并验证'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认信息并验证'));
      await tester.pumpAndSettle();
      expect(find.text('确认预约信息'), findsOneWidget);

      activeGateway.value = gatewayB;
      await tester.pump();
      await tester.tap(find.text('继续验证'));
      await tester.pumpAndSettle();

      expect(gatewayA.calls('prepare'), 0);
      expect(gatewayB.calls('prepare'), 0);
    },
  );

  testWidgets(
    'GinkgoRoot reauthenticate wipes SessionMemoryCache and hands signedIn a fresh NativeMirrorService',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateCompleter = Completer<UpdateGate?>();

      await tester.pumpWidget(
        GinkgoRoot(
          liveService: NativeMirrorService(),
          preferences: prefs,
          initialSessionHint: const OfflineSessionHint(
            account: 'sy2501001',
            name: '李文',
            route: RouteChoice.automatic,
          ),
          loadUpdateGate: () => gateCompleter.future,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Trigger reauthenticate from cached workspace -> LoginPage.
      final initialApp = tester.widget<GinkgoApp>(find.byType(GinkgoApp));
      await initialApp.onReauthenticate!(reason: '会话已过期');
      await tester.pump();

      // First online sign-in yields NativeMirrorService #1.
      final login1 = tester.widget<LoginPage>(find.byType(LoginPage));
      login1.onSignedIn(signedIn);
      await tester.pump();
      final app1 = tester.widget<GinkgoApp>(find.byType(GinkgoApp));
      final svc1 = app1.service;
      expect(svc1, isA<NativeMirrorService>());

      // Seed session memory cache on svc1, then reauthenticate for the same account.
      SessionMemoryCache.shared.writeCgyyDraft(
        svc1,
        '1:2026-10-25',
        const CgyyDraftSnapshot(
          phone: '13800000000',
          theme: '旧会话草稿',
          count: '2',
          content: '内容',
          joiners: '人员',
        ),
      );
      await app1.onReauthenticate!(reason: '再次过期');
      await tester.pump();
      expect(
        SessionMemoryCache.shared.readCgyyDraft(svc1, '1:2026-10-25'),
        isNull,
      );

      // Re-signing in as the same account must yield a fresh service identity,
      // while a subsequent UpdateGate rebuild must preserve that new identity.
      final login2 = tester.widget<LoginPage>(find.byType(LoginPage));
      login2.onSignedIn(signedIn);
      await tester.pump();
      final svc2 = tester.widget<GinkgoApp>(find.byType(GinkgoApp)).service;
      expect(svc2, isA<NativeMirrorService>());
      expect(identical(svc1, svc2), isFalse);

      gateCompleter.complete(null);
      await tester.pump();
      expect(
        identical(
          tester.widget<GinkgoApp>(find.byType(GinkgoApp)).service,
          svc2,
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BykcPage coalesces multiple forced refreshes queued during an active load',
    (tester) async {
      final firstCompleter = Completer<BykcPartRead>();
      final forcedCompleter = Completer<BykcPartRead>();
      var calls = 0;
      var forcedCalls = 0;

      Future<BykcPartRead> loader({
        required BykcPart part,
        required bool forceRefresh,
      }) {
        calls++;
        if (forceRefresh) {
          forcedCalls++;
          return forcedCompleter.future;
        }
        return firstCompleter.future;
      }

      await tester.pumpWidget(ginkgoApp(home: BykcPage(loader: loader)));
      await tester.pump();
      expect(calls, 1);

      final refresh = tester
          .widget<CupertinoSliverRefreshControl>(
            find.byType(CupertinoSliverRefreshControl, skipOffstage: false),
          )
          .onRefresh!;
      final f1 = refresh();
      final f2 = refresh();
      final f3 = refresh();

      firstCompleter.complete(
        const BykcCatalogRead(
          data: BykcCatalog(courses: [BykcCourse(id: 1, name: '初始课程')]),
        ),
      );
      await tester.pump();
      expect(forcedCalls, 1);

      forcedCompleter.complete(
        const BykcCatalogRead(
          data: BykcCatalog(courses: [BykcCourse(id: 2, name: '刷新后课程')]),
        ),
      );
      await Future.wait([f1, f2, f3]);
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(forcedCalls, 1);
      expect(find.text('刷新后课程'), findsOneWidget);
    },
  );

  testWidgets(
    'CheckInPage periodic timer safely skips rebuilds when TickerMode is disabled',
    (tester) async {
      await tester.pumpWidget(
        ginkgoApp(
          home: TickerMode(
            enabled: false,
            child: CheckInPage(service: ControlledService()),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 16));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}

class _HomeworkOneItemService extends ControlledService {
  _HomeworkOneItemService(this.title);
  final String title;

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async =>
      HomeworkResponse(
        termName: '2026 秋',
        termCode: '20261',
        fetchedAt: '2026-10-12T08:00:00+08:00',
        items: [
          HomeworkItem(
            id: 'hw-1',
            courseId: 'c-1',
            courseName: '编译原理',
            title: title,
            dueAt: '2026-10-20 23:59',
            status: HomeworkStatus.pending,
          ),
        ],
      );
}

class _HomeworkPendingService extends ControlledService {
  final completer = Completer<HomeworkResponse>();

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) =>
      completer.future;
}
