import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';

import 'mirror_widget_test.dart' show ControlledService;
import 'platform_actions_fake.dart';

const _items = [
  HomeworkItem(
    id: 'live',
    courseName: '机器人学',
    title: '路径规划',
    dueAt: '2026-12-22 10:00:15',
    status: HomeworkStatus.pending,
  ),
  HomeworkItem(
    id: 'date',
    courseName: '数值分析',
    title: '插值实验',
    dueAt: '2026-12-22',
    status: HomeworkStatus.pending,
  ),
  HomeworkItem(
    id: 'submitted',
    courseName: '矩阵分析',
    teacherName: '合成教师',
    title: '分解报告',
    status: HomeworkStatus.submitted,
  ),
  HomeworkItem(
    id: 'teaching',
    courseName: '矩阵分析',
    teacherName: '合成教师',
    title: '助教材料',
    courseRole: 'assistant',
    status: HomeworkStatus.submitted,
  ),
];

class _Service extends ControlledService {
  int reads = 0;
  int details = 0;

  @override
  Future<HomeworkDetailResponse> homeworkDetail(
    String assignmentId, {
    bool forceRefresh = false,
  }) async {
    details++;
    return const HomeworkDetailResponse(
      status: '未提交',
      stale: false,
      dueAt: '2026-12-22 10:00:15',
    );
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async {
    reads++;
    return const HomeworkResponse(
      termCode: '2026-20271',
      termName: '合成学期',
      rolesComplete: true,
      items: _items,
    );
  }
}

// Drive the existing wall clock input without rebuilding the page.
class _TimedPage extends HomeworkPage {
  const _TimedPage({required super.service, required this.readTime})
    : super(fileActions: platformActions);

  final DateTime Function() readTime;
  @override
  DateTime get now => readTime();
}

void main() {
  late _Service service;
  late DateTime wall;

  setUp(() {
    service = _Service();
    wall = DateTime.utc(2026, 12, 22, 9, 59, 57);
  });

  Future<void> showList(WidgetTester tester, {bool visible = true}) async {
    tester.view.physicalSize = const Size(410, 1350);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ginkgoApp(
        home: TickerMode(
          enabled: visible,
          child: _TimedPage(service: service, readTime: () => wall),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'search reaches matching history without losing the query or including teaching by default',
    (tester) async {
      await showList(tester);
      final field = find.byKey(const Key('homework-search'));
      await tester.enterText(field, '合成教师');
      await tester.pumpAndSettle();
      expect(find.text('没有匹配的作业'), findsNothing);
      expect(find.text('0 项作业'), findsNothing);
      final match = find.text('查看全部 1 项匹配作业');
      expect(
        tester.getBottomLeft(match).dy - tester.getBottomLeft(field).dy,
        lessThan(150),
      );
      await tester.tap(match);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoSearchTextField>(field).controller!.text,
        '合成教师',
      );
      expect(find.text('分解报告'), findsOneWidget);
      expect(find.text('助教材料'), findsNothing);
      expect(find.text('路径规划'), findsNothing);
      await tester.tap(find.text('重置筛选'));
      await tester.pumpAndSettle();
      expect(find.text('路径规划'), findsOneWidget);
      expect(
        tester.widget<CupertinoSearchTextField>(field).controller!.text,
        isEmpty,
      );
      expect(service.reads, 1);
    },
  );

  testWidgets(
    'second-level cutoff reclassifies the current search without polling',
    (tester) async {
      await showList(tester);
      await tester.enterText(find.byKey(const Key('homework-search')), '路径');
      await tester.pumpAndSettle();
      expect(find.text('待提交 2'), findsOneWidget);
      wall = DateTime.utc(2026, 12, 22, 10);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('路径规划'), findsOneWidget);
      wall = wall.add(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('待提交 1'), findsOneWidget);
      expect(find.text('已截止 1'), findsOneWidget);
      expect(find.text('路径规划'), findsNothing);
      await tester.tap(find.text('查看全部 1 项匹配作业'));
      await tester.pumpAndSettle();
      expect(find.text('路径规划'), findsOneWidget);
      expect(find.text('已截止（未交）'), findsOneWidget);
      expect(service.reads, 1);
    },
  );

  testWidgets(
    'resuming from background updates dates and keeps the selected segment',
    (tester) async {
      await showList(tester);
      await tester.tap(find.byKey(const Key('homework-filter-overdue')));
      await tester.pumpAndSettle();
      final binding = tester.binding;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      wall = DateTime.utc(2026, 12, 23);
      await tester.pump(const Duration(minutes: 2));
      expect(find.text('已截止 0'), findsOneWidget);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('已截止 2'), findsOneWidget);
      expect(find.text('插值实验'), findsOneWidget);
      expect(service.reads, 1);
    },
  );

  testWidgets('hidden tabs suspend countdowns and catch up on return', (
    tester,
  ) async {
    await showList(tester);
    await showList(tester, visible: false);
    wall = DateTime.utc(2026, 12, 23);
    await tester.pump(const Duration(minutes: 2));
    expect(find.text('待提交 2'), findsOneWidget);
    await showList(tester);
    expect(find.text('待提交 0'), findsOneWidget);
    expect(service.reads, 1);
  });

  testWidgets(
    'detail uses its own exact cutoff and never reloads the submission panel on a tick',
    (tester) async {
      wall = DateTime.utc(2026, 12, 22, 10);
      await tester.pumpWidget(
        ginkgoApp(
          home: HomeworkDetailPage(
            service: service,
            item: _items[1],
            fileActions: platformActions,
            now: () => wall.subtract(const Duration(hours: 8)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('12月22日 10:00:15'), findsOneWidget);
      expect(find.text('待提交'), findsOneWidget);
      wall = wall.add(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('已截止 · 未提交'), findsOneWidget);
      expect(find.text('待提交'), findsNothing);
      expect(service.details, 1);
    },
  );

  test(
    'the final hour of a date-only deadline never shows zero hours left',
    () {
      final last = DateTime.utc(2026, 12, 22, 23, 48);
      expect(homeworkRelativeDeadline('2026-12-22', last), contains('12 分钟'));
      expect(homeworkCompactDeadline('2026-12-22', last), contains('12 分钟'));
      expect(homeworkCountdownBadge('2026-12-22', last), contains('12 分钟'));
      expect(
        homeworkCountdownBadge(
          '2026-12-22',
          last.add(const Duration(minutes: 11, seconds: 40)),
        ),
        '不足 1 分钟',
      );
    },
  );

  test('deadline summaries preserve midnight and meaningful seconds', () {
    expect(
      homeworkDueSummary('2026-12-22T16:00:00Z', wall),
      contains('23日 周三 00:00'),
    );
    expect(
      homeworkDueSummary('2026-12-23 00:00:30', wall),
      contains('00:00:30'),
    );
    expect(
      homeworkCompactDeadline('2026-12-23 00:00:30', wall),
      contains('00:00:30'),
    );
  });
}
