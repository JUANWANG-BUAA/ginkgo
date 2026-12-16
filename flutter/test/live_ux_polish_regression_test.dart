import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/features/academic/academic_hub_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_detail_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_filter_section.dart';
import 'package:ginkgo_mirror/features/classroom/classroom_sections.dart';
import 'package:ginkgo_mirror/features/finance/finance_visuals.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_credit_map_widgets.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_page.dart';
import 'package:ginkgo_mirror/features/network_account/network_account_visuals.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_export_and_custom_sheets.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_grid_course_block.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_widgets.dart';
import 'package:ginkgo_mirror/features/undergraduate/undergraduate_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

import 'mirror_widget_test.dart' show ControlledService;

class _LongTermsEmptyGradesService extends ControlledService {
  @override
  bool get isDemo => false;

  @override
  Future<GradeTermsResponse> gradeTerms() async => GradeTermsResponse(
    terms: [
      for (var i = 0; i < 10; i++)
        ScheduleTerm(
          id: 't-$i',
          name: '202${i ~/ 3}-202${i ~/ 3 + 1}学年 第${i % 3 + 1}学期',
          selected: i == 0,
        ),
    ],
  );

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async => GradeResponse(
    termId: termCode ?? 't-0',
    courses: const [],
    summary: const GradeSummary(courseCount: 0, creditTotal: 0),
    fetchedAt: '2026-12-04T10:00:00+08:00',
  );
}

void main() {
  test('finance presentation helpers clean titles and format compact grouped currency', () {
    expect(cleanFinanceTitle('奖学金*'), '奖学金');
    expect(cleanFinanceTitle('  *助学金* '), '助学金');
    expect(cleanFinanceTitle('***'), '发放记录');
    expect(formatCnyCompact(1104225), '¥11,042.25');
    expect(formatCnyCompact(36800), '¥368.00');
    expect(formatCnyCompact(15000000), '¥150,000.00');
  });

  test('normalizeBykcCampuses deduplicates ALL and 全部校区', () {
    expect(normalizeBykcCampuses(['ALL', '全部校区']), ['全部校区']);
    expect(normalizeBykcCampuses(['all', '学院路校区', 'ALL']), ['全部校区', '学院路校区']);

    final course = const BykcCourse(
      id: 1,
      name: '合成讲座',
      details: BykcCourseDetails(campuses: ['ALL', '全部校区']),
    );
    expect(extractBykcCampuses([course]), ['全部', '全部校区']);
    expect(
      filterBykcCourses(
        [course],
        filter: const BykcFilterState(campus: '全部校区'),
        query: '',
        nowBeijing: DateTime.utc(2026, 12, 4, 10),
      ),
      hasLength(1),
    );
  });

  testWidgets('BykcDetailPage renders deduplicated campus without ALL prefix', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: BykcDetailPage(
          course: BykcCourse(
            id: 2,
            name: '合成博雅',
            details: BykcCourseDetails(campuses: ['ALL', '全部校区']),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('全部校区'), findsOneWidget);
    expect(find.textContaining('ALL'), findsNothing);
  });

  testWidgets('BykcFilterSection stays compact in a single horizontal bar', (
    tester,
  ) async {
    var current = const BykcFilterState();
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: StatefulBuilder(
            builder: (context, setState) => BykcFilterSection(
              filter: current,
              categories: const ['全部', '博雅课程'],
              campuses: const ['全部', 'ALL', '全部校区', '学院路校区'],
              onChanged: (next) => setState(() => current = next),
              onReset: () => setState(() => current = const BykcFilterState()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.getSize(find.byType(BykcFilterSection));
    expect(box.height, lessThan(80));
    expect(find.byKey(const Key('bykc-filter-status')), findsOneWidget);
    expect(find.byKey(const Key('bykc-filter-category')), findsOneWidget);
    expect(find.byKey(const Key('bykc-filter-campus')), findsOneWidget);
    expect(find.byKey(const Key('bykc-filter-sign')), findsOneWidget);
  });

  testWidgets(
    'GradesPage uses wheel picker for >6 terms and hides summary card on empty term',
    (tester) async {
      await tester.pumpWidget(
        CupertinoApp(home: GradesPage(service: _LongTermsEmptyGradesService())),
      );
      await tester.pumpAndSettle();

      final picker = tester.widget<ApplePickerTile<String>>(
        find.byType(ApplePickerTile<String>),
      );
      expect(picker.useWheel, isTrue);
      expect(find.byKey(const Key('grades-instrument-card')), findsNothing);
      expect(find.text('本学期暂无成绩'), findsOneWidget);
    },
  );

  testWidgets('ScheduleGridCourseBlock renders room cleanly without @ prefix', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 48,
            height: 112,
            child: ScheduleGridCourseBlock(
              course: const ScheduleCourse(
                id: 'c1',
                name: '机器学习',
                day: 1,
                startSection: 1,
                endSection: 2,
                place: '(三)409',
              ),
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('(三)409'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
  });

  testWidgets('Schedule export sheet supports one-tap toggle all/none', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => CupertinoPageScaffold(
            child: CupertinoButton(
              onPressed: () => showScheduleExportSheet(
                context,
                weekNumber: 13,
                courses: const [
                  ScheduleCourse(
                    id: 'c1',
                    name: '课程一',
                    day: 1,
                    startSection: 1,
                    endSection: 2,
                  ),
                  ScheduleCourse(
                    id: 'c2',
                    name: '课程二',
                    day: 2,
                    startSection: 3,
                    endSection: 4,
                  ),
                ],
              ),
              child: const Text('打开导出'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开导出'));
    await tester.pumpAndSettle();
    expect(find.text('全不选'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-export-toggle-all')));
    await tester.pumpAndSettle();
    expect(find.text('全选'), findsOneWidget);
    expect(find.text('导出已选 0 门为 .ics'), findsOneWidget);
  });

  testWidgets('ClassroomFooterNote hides shared rules example button on real accounts', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: ClassroomFooterNote(isDemo: false, onOpenRules: () {}),
        ),
      ),
    );
    expect(find.text('查看共享规则示例'), findsNothing);
  });

  test('NetworkTrafficProjection computes free-quota ratio without paid dilution', () {
    final normal = NetworkTrafficProjection.fromProduct(
      const NetworkTrafficProduct(
        productName: '学生',
        usedText: '4.652G',
        freeRemainingText: '130.348G',
        paidRemainingText: '137.000G',
        packageCount: 4,
      ),
    )!;
    expect(normal.inPaidStage, isFalse);
    expect(normal.remainingRatio!, closeTo(130.348 / 135.0, 0.001));
    expect(normal.usedRatio!, closeTo(4.652 / 135.0, 0.001));

    final paidStage = NetworkTrafficProjection.fromProduct(
      const NetworkTrafficProduct(
        productName: '学生',
        usedText: '140G',
        freeRemainingText: '0G',
        paidRemainingText: '60G',
        packageCount: 1,
      ),
    )!;
    expect(paidStage.inPaidStage, isTrue);
    expect(paidStage.remainingRatio!, closeTo(60 / 200, 0.001));
    expect(paidStage.usedRatio!, closeTo(140 / 200, 0.001));
  });

  testWidgets('GraduateCreditMapNodeCard collapses details and strips duplicate/semicolon rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: SingleChildScrollView(
            child: GraduateCreditMapNodeCard(
              collapsible: true,
              node: GraduateCreditNode(
                sourceIndex: 1,
                title: '专业实践',
                progress: const GraduateCreditMetrics(
                  state: GraduateCreditState.incomplete,
                  requiredCredits: 3,
                  earned: 0,
                  pending: 0,
                  remaining: 3,
                  ratio: 0,
                ),
                rows: [
                  GraduateCreditRow(
                    title: '类别要求与进度',
                    detail: '要求 3.0 · 已获 0.0 · 待考核 0.0 学分',
                    isCourse: false,
                  ),
                  GraduateCreditRow(
                    title: '合并组说明',
                    detail: '; 所属合并组: 综合实践, 最低学分要求: 8.0',
                    isCourse: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('专业实践'), findsOneWidget);
    // Collapsed by default: detail row hidden.
    expect(find.text('合并组说明'), findsNothing);
    // Expand card.
    await tester.tap(find.text('专业实践'));
    await tester.pumpAndSettle();
    expect(find.text('合并组说明'), findsOneWidget);
    expect(find.text('所属合并组: 综合实践, 最低学分要求: 8.0'), findsOneWidget);
    // Redundant progress row filtered out.
    expect(find.text('类别要求与进度'), findsNothing);
  });

  testWidgets('GraduatePage exposes quick academic hub and deduplicates credit map', (
    tester,
  ) async {
    final opened = <String>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: GraduatePage(
          service: const DemoMirrorService(),
          creditMapGateway: const DemoMirrorService(),
          onOpenFeature: opened.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('graduate-quick-hub')), findsOneWidget);
    expect(find.text('详细学分地图'), findsNothing);
    await tester.tap(find.byKey(const Key('graduate-quick-grades')));
    expect(opened, ['grades']);
  });

  test('resolveAcademicIdentity separates BUAA graduate and undergraduate IDs', () {
    expect(resolveAcademicIdentity('SY2501001'), AcademicIdentity.graduate);
    expect(resolveAcademicIdentity('zy2603201'), AcademicIdentity.graduate);
    expect(resolveAcademicIdentity('BY2401001'), AcademicIdentity.graduate);
    expect(resolveAcademicIdentity('22371001'), AcademicIdentity.undergraduate);
  });

  testWidgets('AcademicHubPage auto-selects portal by student ID', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: AcademicHubPage(
          service: DemoMirrorService(),
          creditMapGateway: DemoMirrorService(),
          accountId: '22371001',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(UndergraduatePage), findsOneWidget);
    expect(find.byType(GraduatePage), findsNothing);

    await tester.pumpWidget(
      const CupertinoApp(
        home: AcademicHubPage(
          service: DemoMirrorService(),
          creditMapGateway: DemoMirrorService(),
          accountId: 'SY2501001',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GraduatePage), findsOneWidget);
    expect(find.byType(UndergraduatePage), findsNothing);
  });

  testWidgets('SchedulePage keeps 考试 tab visible even when exams list is empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: SchedulePage(
          service: _EmptyExamScheduleService(),
          initialViewMode: ScheduleViewMode.exam,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('考试'), findsOneWidget);
    expect(find.text('考试安排'), findsAtLeastNWidgets(1));
    expect(find.text('暂无考试安排'), findsOneWidget);
    expect(find.byKey(const Key('schedule-week-picker')), findsNothing);
  });
}

class _EmptyExamScheduleService extends ControlledService {
  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async => const ScheduleResponse(
    terms: [ScheduleTerm(id: '20261', name: '2026秋季', selected: true)],
    weeks: [
      ScheduleWeek(
        number: 1,
        current: true,
        startDate: '2026-09-07',
        endDate: '2026-09-13',
      ),
    ],
    termId: '20261',
    weekNumber: 1,
    courses: [],
    exams: [],
    fetchedAt: '2026-12-04T10:00:00+08:00',
  );
}
