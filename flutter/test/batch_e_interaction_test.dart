import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/grade_simulator.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/task_storage_scope.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_detail_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_page.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/today/today_grade_notice_banner.dart';

// Valid 1x1 transparent PNG.
const _kOneByOnePngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

class _FakeAcademicService implements AcademicGateway {
  _FakeAcademicService({
    this.scheduleResponse,
    List<GradeResponse>? gradeSequence,
  }) : _gradeSequence = gradeSequence ?? const [];

  final ScheduleResponse? scheduleResponse;
  final List<GradeResponse> _gradeSequence;
  int _gradeCalls = 0;

  @override
  bool get isDemo => false;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async =>
      scheduleResponse ??
      const ScheduleResponse(
        termId: '20261',
        weekNumber: 14,
        terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
        weeks: [
          ScheduleWeek(
            number: 14,
            startDate: '2026-11-30',
            endDate: '2026-12-06',
            current: true,
          ),
        ],
        courses: [],
        exams: [],
        fetchedAt: '2026-12-03T10:00:00+08:00',
      );

  @override
  Future<GradeTermsResponse> gradeTerms() async => const GradeTermsResponse(
    terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
  );

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async {
    final idx = _gradeCalls < _gradeSequence.length
        ? _gradeCalls
        : _gradeSequence.length - 1;
    _gradeCalls++;
    return _gradeSequence[idx];
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async =>
      throw UnimplementedError();

  @override
  Future<HomeworkDetailResponse> homeworkDetail(
    String id, {
    bool forceRefresh = false,
  }) async => throw UnimplementedError();

  @override
  Future<TodayResponse> today({bool forceRefresh = false}) async =>
      throw UnimplementedError();

  @override
  Future<ClassroomResponse> classrooms(DemoScope scope, ClassroomQuery query) async =>
      throw UnimplementedError();

  @override
  Future<QueryDates> dates(String instant) async => throw UnimplementedError();

  @override
  Future<RuleExamples> rules() async => throw UnimplementedError();
}

class _FakeLocalTaskService implements LocalTaskGateway {
  final List<({String action, String? title, String? due})> calls = [];

  @override
  bool get isDemo => false;

  @override
  Future<LocalTasksRead> editTasks({
    required String root,
    required String action,
    String? id,
    String? title,
    String? due,
    bool? completed,
  }) async {
    calls.add((action: action, title: title, due: due));
    return const LocalTasksRead(data: []);
  }
}

void main() {
  testWidgets('E2: BYKC detail previews inline image and saves with unique filename', (
    tester,
  ) async {
    String? savedName;
    Uint8List? savedBytes;
    const course = BykcCourse(
      id: 42,
      name: '艺术与设计讲座',
      category: '美育',
      details: BykcCourseDetails(
        summary: '请扫码加入课程群。',
        summaryImages: ['data:image/png;base64,$_kOneByOnePngBase64'],
      ),
    );

    await tester.pumpWidget(
      CupertinoApp(
        home: BykcDetailPage(
          course: course,
          imageSaver: (bytes, {required fileName, required isCurrent}) async {
            savedName = fileName;
            savedBytes = bytes;
            return GalleryImageSaveStatus.savedToGallery;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final thumb = find.byKey(const Key('bykc-detail-image-0'));
    await tester.scrollUntilVisible(
      thumb,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(thumb);
    await tester.pumpAndSettle();

    expect(find.text('课程图片 1'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(savedName, 'ginkgo_bykc_42_1.png');
    expect(savedBytes, isNotNull);
    expect(savedBytes!.length, greaterThan(8));
    expect(find.text('已保存到系统相册'), findsOneWidget);
  });

  testWidgets('E3: BYKC shows schedule conflict badge, persists filter, and guards duplicate reminder', (
    tester,
  ) async {
    final store = MemoryLocalFeatureStore();
    await store.write(
      'sy2501001',
      kBykcFilterStoreNamespace,
      const BykcFilterState(signMode: BykcSignFilter.selfSignOnly).encode(),
    );

    final tasks = _FakeLocalTaskService();
    final academic = _FakeAcademicService(
      scheduleResponse: const ScheduleResponse(
        termId: '20261',
        weekNumber: 14,
        terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
        weeks: [
          ScheduleWeek(
            number: 14,
            startDate: '2026-11-30',
            endDate: '2026-12-06',
            current: true,
          ),
        ],
        courses: [
          ScheduleCourse(
            id: 'c1',
            name: '软件体系结构',
            day: 4, // 2026-12-03
            startSection: 6,
            endSection: 7,
            startTime: '14:00',
            endTime: '15:35',
          ),
        ],
        exams: [],
      ),
    );

    const matchingCourse = BykcCourse(
      id: 101,
      name: '音乐鉴赏',
      category: '美育',
      details: BykcCourseDetails(
        start: '2026-12-03 14:30:00',
        end: '2026-12-03 16:30:00',
        selectStart: '2099-12-10 12:00:00',
        campuses: ['沙河'],
        hasSignConfig: true,
      ),
    );
    const filteredOutCourse = BykcCourse(
      id: 102,
      name: '无签到配置讲座',
      category: '美育',
      details: BykcCourseDetails(
        campuses: ['沙河'],
        hasSignConfig: false,
      ),
    );

    await tester.pumpWidget(
      TaskStorageScope(
        resolve: () async => '/tmp/test-tasks',
        child: CupertinoApp(
          home: BykcPage(
            accountId: 'sy2501001',
            localStore: store,
            scheduleService: academic,
            taskService: tasks,
            loader: ({required part, required forceRefresh}) async =>
                const BykcCatalogRead(
                  data: BykcCatalog(courses: [matchingCourse, filteredOutCourse]),
                ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Persisted selfSignOnly filter hides course 102 and keeps course 101.
    final courseTile = find.byKey(const Key('bykc-course-101'));
    await tester.scrollUntilVisible(
      courseTile,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('音乐鉴赏'), findsOneWidget);
    expect(find.text('无签到配置讲座'), findsNothing);
    expect(find.text('与《软件体系结构》冲突'), findsOneWidget);

    await tester.tap(courseTile);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('时间冲突提醒'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('时间冲突提醒'), findsOneWidget);
    expect(find.text('课表：软件体系结构'), findsOneWidget);

    final reminderBtn = find.byKey(const Key('bykc-select-reminder-button'));
    await tester.scrollUntilVisible(
      reminderBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(reminderBtn);
    await tester.pumpAndSettle();
    // Second tap must be ignored (no duplicate task).
    await tester.tap(reminderBtn);
    await tester.pumpAndSettle();

    expect(tasks.calls, hasLength(1));
    expect(tasks.calls.first.due, '2099-12-10T11:55:00+08:00');
    expect(find.text('已加入开抢前 5 分钟提醒'), findsOneWidget);
  });

  testWidgets('E5 + E7: GradesPage simulates GPA, detects new grade, and syncs Today banner', (
    tester,
  ) async {
    final store = MemoryLocalFeatureStore();
    final service = _FakeAcademicService(
      gradeSequence: const [
        GradeResponse(
          termId: '20261',
          courses: [
            GradeCourse(
              id: 'g1',
              name: '数据结构',
              credit: 4.0,
              score: '95',
              scoreValue: 95.0,
              courseType: '核心必修',
            ),
            GradeCourse(
              id: 'g2',
              name: '音乐鉴赏',
              credit: 2.0,
              score: '通过',
              scoreValue: null,
              courseType: '选修',
            ),
          ],
          summary: GradeSummary(courseCount: 2, creditTotal: 6.0),
          fetchedAt: '2026-12-03T10:00:00+08:00',
        ),
        GradeResponse(
          termId: '20261',
          courses: [
            GradeCourse(
              id: 'g1',
              name: '数据结构',
              credit: 4.0,
              score: '95',
              scoreValue: 95.0,
              courseType: '核心必修',
            ),
            GradeCourse(
              id: 'g2',
              name: '音乐鉴赏',
              credit: 2.0,
              score: '通过',
              scoreValue: null,
              courseType: '选修',
            ),
            GradeCourse(
              id: 'g3',
              name: '操作系统',
              credit: 3.0,
              score: '85',
              scoreValue: 85.0,
              courseType: '核心必修',
            ),
          ],
          summary: GradeSummary(courseCount: 3, creditTotal: 9.0),
          fetchedAt: '2026-12-03T11:00:00+08:00',
        ),
      ],
    );

    await tester.pumpWidget(
      CupertinoApp(
        home: GradesPage(
          service: service,
          accountId: 'sy2501001',
          localStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // First load builds baseline silently (no false-positive alert).
    expect(find.byKey(const Key('grades-new-banner')), findsNothing);

    // Refresh loads second response with newly published course g3.
    await tester.tap(find.bySemanticsLabel('刷新成绩'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grades-new-banner')), findsOneWidget);
    expect(find.text('检测到新发布 1 门成绩'), findsOneWidget);

    // Verify TodayGradeNoticeBanner picks up the privacy-safe count-only notice.
    var refreshToken = 0;
    late StateSetter setBannerState;
    await tester.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setBannerState = setState;
            return CupertinoPageScaffold(
              child: TodayGradeNoticeBanner(
                accountId: 'sy2501001',
                localStore: store,
                refreshToken: refreshToken,
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('新发布 1 门成绩'), findsOneWidget);
    expect(find.textContaining('操作系统'), findsNothing);
    expect(find.textContaining('85'), findsNothing);

    await tester.tap(find.text('忽略'));
    await tester.pumpAndSettle();
    expect(await store.read('sy2501001', kGradeNoticeNamespace), isNull);

    // Re-pump banner with bumped token to verify it stays empty.
    setBannerState(() => refreshToken++);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('today-grade-notice-banner')), findsNothing);

    // Also test E5 simulator toggle + live recalculation on GradesPage.
    await tester.pumpWidget(
      CupertinoApp(
        home: GradesPage(
          service: service,
          accountId: 'sy2501001',
          localStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grades-simulator-toggle')));
    await tester.pumpAndSettle();

    expect(find.text('90.71'), findsOneWidget); // (95*4 + 85*3)/7 = 90.71
    final g3Row = find.byKey(const Key('grade-sim-row-g3'));
    await tester.scrollUntilVisible(
      g3Row,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(g3Row);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('95.00'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('95.00'), findsOneWidget);
    expect(GradeBaseline.decode(await store.read('sy2501001', kGradeBaselineNamespace)), isNotNull);
    expect(GradeRulePreset.builtIn, isNotEmpty);
  });

  testWidgets('E6: SchedulePage adds custom course on empty week and exports WakeUp file', (
    tester,
  ) async {
    final store = MemoryLocalFeatureStore();
    LearningDownload? exported;
    final service = _FakeAcademicService();

    await tester.pumpWidget(
      CupertinoApp(
        home: SchedulePage(
          service: service,
          accountId: 'sy2501001',
          fileActions: PlatformActions(
            localFeatureStore: store,
            learningFileSaver: (download, isCurrent) async {
              exported = download;
              return LearningSavedFile(open: () async {});
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Empty official week: add button visible, export hidden until course exists.
    expect(find.byKey(const Key('schedule-add-custom')), findsOneWidget);
    expect(find.byKey(const Key('schedule-export-ics')), findsNothing);

    await tester.tap(find.byKey(const Key('schedule-add-custom')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('custom-course-name')), '课题组例会');
    await tester.enterText(find.byKey(const Key('custom-course-place')), '新主楼 G510');
    final saveBtn = find.byKey(const Key('custom-course-save'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // Custom course now renders and enables export button!
    expect(
      CustomScheduleCourse.decodeList(
        await store.read('sy2501001', kCustomScheduleNamespace),
      ),
      hasLength(1),
    );
    expect(find.byKey(const Key('schedule-export-ics')), findsOneWidget);

    await tester.tap(find.byKey(const Key('schedule-export-ics')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WakeUp 兼容'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-export-confirm')));
    await tester.pumpAndSettle();

    expect(exported, isNotNull);
    expect(exported!.name, endsWith('.wakeup_schedule'));
    final lines = utf8.decode(exported!.bytes).split('\n');
    expect(lines, hasLength(5));
    expect(lines[3], contains('课题组例会（自建）'));
  });
}
