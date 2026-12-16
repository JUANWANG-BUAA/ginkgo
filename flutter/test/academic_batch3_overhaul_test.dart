import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_page.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_presentation.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

import 'graduate_fixture.dart';
import 'mirror_widget_test.dart' show ControlledService;

class _PassFailGradesService extends ControlledService {
  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async => const GradeResponse(
    termId: '2026-1',
    courses: [
      GradeCourse(
        id: 'pf-1',
        name: '科研学术道德与规范',
        credit: 1.0,
        courseType: '学院开课',
        score: '通过',
        scoreType: '通过制',
      ),
      GradeCourse(
        id: 'pf-2',
        name: '文献综述与选题报告',
        credit: 2.0,
        courseType: '培养环节',
        score: '通过',
        scoreType: '通过制',
      ),
    ],
    summary: GradeSummary(courseCount: 2, creditTotal: 3.0),
    fetchedAt: '2026-12-16T08:00:00+08:00',
  );
}

class _NumericGradesService extends ControlledService {
  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) async => const GradeResponse(
    termId: '2026-1',
    courses: [
      GradeCourse(
        id: 'n-95',
        name: '矩阵理论',
        credit: 3.0,
        courseType: '基础核心课',
        score: '95',
        scoreValue: 95.0,
        scoreType: '百分制',
      ),
      GradeCourse(
        id: 'n-84',
        name: '数值分析',
        credit: 2.0,
        courseType: '专业核心课',
        score: '84',
        scoreValue: 84.0,
        scoreType: '百分制',
      ),
      GradeCourse(
        id: 'n-55',
        name: '专题研讨',
        credit: 1.0,
        courseType: '选修课',
        score: '55',
        scoreValue: 55.0,
        scoreType: '百分制',
      ),
    ],
    summary: GradeSummary(
      courseCount: 3,
      creditTotal: 6.0,
      weightedAverage: 84.7,
      gradePointAverage: 3.35,
    ),
    fetchedAt: '2026-12-16T08:00:00+08:00',
  );
}

class _StructuredCreditMapGateway implements GraduateCreditMapGateway {
  @override
  Future<GraduateCreditMapRead> graduateCreditMap({
    bool forceRefresh = false,
  }) async => GraduateCreditMapRead(
    data: GraduateCreditMap(
      nodes: [
        GraduateCreditNode(
          sourceIndex: 0,
          title: '思想政治理论课',
          progress: const GraduateCreditMetrics(
            state: GraduateCreditState.incomplete,
            requiredCredits: 3,
            earned: 1,
            pending: 2,
            remaining: 2,
            ratio: 0.33,
          ),
        ),
        GraduateCreditNode(
          sourceIndex: 1,
          title: '思想政治理论课 · 中国特色社会主义理论与实践研究',
          progress: const GraduateCreditMetrics(
            state: GraduateCreditState.incomplete,
            requiredCredits: 2,
            earned: 0,
            pending: 2,
            remaining: 2,
            ratio: 0.0,
          ),
          rows: const [
            GraduateCreditRow(
              title: '中国式现代化',
              detail: '2 学分 · 在修中',
              isCourse: true,
              completed: false,
            ),
          ],
        ),
        GraduateCreditNode(
          sourceIndex: 2,
          title: '公共必修课 · 第一外国语',
          progress: const GraduateCreditMetrics(
            state: GraduateCreditState.requirementMet,
            requiredCredits: 2,
            earned: 2,
            pending: 0,
            remaining: 0,
            ratio: 1.0,
          ),
        ),
      ],
    ),
  );
}

void main() {
  test('graduate presentation helpers split codes, mask asterisks, and compact terms', () {
    final major = splitLeadingAcademicCode('085406 控制工程');
    expect(major.code, '085406');
    expect(major.name, '控制工程');

    final plain = splitLeadingAcademicCode('控制工程');
    expect(plain.code, isNull);
    expect(plain.name, '控制工程');

    expect(isUpstreamMasked('***'), isTrue);
    expect(isUpstreamMasked('  ***  '), isTrue);
    expect(isUpstreamMasked('在籍'), isFalse);

    expect(formatGraduateSemester('2026-2027学年 第一学期'), '2026 秋');
    expect(formatGraduateSemester('2026-2027学年 第二学期'), '2026 春');
    expect(formatGraduateSemester('合成学期'), '合成学期');
  });

  testWidgets('GradesPage renders dedicated pass/fail hero without 未提供 and aligns trailing status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ginkgoApp(home: GradesPage(service: _PassFailGradesService())),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MetricHeroCard), findsOneWidget);
    expect(find.text('本学期已获学分'), findsOneWidget);
    expect(find.text('通过制成绩'), findsOneWidget);
    expect(find.text('未提供'), findsNothing);
    expect(find.text('已通过'), findsOneWidget);
    expect(find.byType(SoftStatusTag), findsAtLeastNWidgets(2));
    expect(find.byType(CupertinoListTileChevron), findsAtLeastNWidgets(2));
    expect(find.byType(CompactDistributionBar), findsNothing);
    expect(find.byKey(const Key('grades-simulator-toggle')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GradesPage renders numeric distribution bars and toggles integrated simulator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ginkgoApp(home: GradesPage(service: _NumericGradesService())),
    );
    await tester.pumpAndSettle();

    expect(find.text('84.7'), findsOneWidget);
    expect(find.text('3.35'), findsOneWidget);
    expect(find.byType(CompactDistributionBar), findsNWidgets(4));
    expect(find.text('90+ 占比 33%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('grades-simulator-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('退出均分 / GPA 本地试算'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GraduatePage renders 2-level credit map, bottom raw report, grouped courses, and clean profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<GraduateRead> loader({
      required bool report,
      required bool forceRefresh,
    }) async => graduateRead({
      'sections': report
          ? [
              {
                'title': '培养方案执行报告',
                'progress': {'required': 32, 'earned': 1, 'pending': 2},
                'rows': [
                  {'title': '总学分要求', 'detail': '32'},
                ],
              },
              {
                'title': '思想政治理论课 · 中国特色社会主义理论与实践研究',
                'rows': [
                  {
                    'title': '中国式现代化',
                    'detail': '2 学分 · 在修中',
                    'isCourse': true,
                    'completed': false,
                    'credit': 2,
                    'semester': '2026-2027学年 第一学期',
                  },
                ],
              },
              {
                'title': '公共必修课 · 第一外国语',
                'rows': [
                  {
                    'title': '硕士英语',
                    'detail': '2 学分 · 已完成',
                    'isCourse': true,
                    'completed': true,
                    'credit': 2,
                    'semester': '2026-2027学年 第二学期',
                  },
                ],
              },
            ]
          : [
              {
                'title': '学籍信息',
                'rows': [
                  {'title': '学院', 'detail': '03 合成工程学院'},
                  {'title': '专业', 'detail': '085406 合成工程'},
                  {'title': '培养层次', 'detail': '硕士'},
                  {'title': '学习方式', 'detail': '全日制'},
                  {'title': '年级', 'detail': '2026级'},
                  {'title': '校区', 'detail': '学院路校区'},
                  {'title': '班级', 'detail': 'SYN-2601'},
                  {'title': '学籍状态', 'detail': '***'},
                ],
              },
            ],
    });

    await tester.pumpWidget(
      ginkgoApp(
        home: GraduatePage(
          loader: loader,
          creditMapGateway: _StructuredCreditMapGateway(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 学分地图 tab: stripped code on identity banner + 3-dot legend + grouped short subgroup + hidden pending 0.
    expect(find.text('合成工程学院'), findsOneWidget);
    expect(find.text('03 合成工程学院'), findsNothing);
    expect(find.text('已认定'), findsOneWidget);
    expect(find.text('待考核/在修'), findsOneWidget);
    expect(find.text('尚需'), findsOneWidget);
    expect(find.text('中国特色社会主义理论与实践研究'), findsOneWidget);
    expect(find.text('待考核 0'), findsNothing);
    expect(
      find.text('思想政治理论课 · 中国特色社会主义理论与实践研究'),
      findsNothing,
    );
    expect(find.text('报告原始数据'), findsOneWidget);
    // 报告原始数据 sits below credit map nodes.
    expect(
      tester.getTopLeft(find.text('报告原始数据')).dy,
      greaterThan(tester.getTopLeft(find.text('思想政治理论课')).dy),
    );

    // 课程 tab: parent groups + compacted semester chips + zero dangling middots.
    await tester.tap(find.text('课程'));
    await tester.pumpAndSettle();
    expect(find.text('思想政治理论课'), findsOneWidget);
    expect(find.text('公共必修课'), findsOneWidget);
    expect(find.text('2026 秋'), findsOneWidget);
    expect(find.text('2026 春'), findsOneWidget);
    expect(find.text('2 学分'), findsNWidgets(2));
    expect(find.textContaining(' · 2026-2027'), findsNothing);

    // 学籍 tab: deduplicated hero + code extraction + 系统已脱敏 instead of raw ***.
    await tester.tap(find.text('学籍'));
    await tester.pumpAndSettle();
    expect(find.text('合成工程'), findsOneWidget);
    expect(find.text('合成工程学院'), findsOneWidget);
    expect(find.text('硕士 · 全日制'), findsOneWidget);
    expect(find.text('2026级'), findsOneWidget);
    expect(find.text('学院路校区'), findsOneWidget);
    expect(find.text('专业代码'), findsOneWidget);
    expect(find.text('085406'), findsOneWidget);
    expect(find.text('学院代码'), findsOneWidget);
    expect(find.text('03'), findsOneWidget);
    expect(find.text('SYN-2601'), findsOneWidget);
    expect(find.text('系统已脱敏'), findsOneWidget);
    expect(find.text('***'), findsNothing);
    expect(find.textContaining('标有“系统已脱敏”'), findsOneWidget);
    expect(find.byType(SpocMetadataRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
