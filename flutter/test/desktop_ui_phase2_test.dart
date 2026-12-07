import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/features/grades/grades_desktop_table.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_controls.dart';
import 'package:ginkgo_mirror/features/today/today_course_section.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService;

class _Phase2Service extends WorkspaceService {
  @override
  Future<NoticesRead> notices({bool forceRefresh = false}) async =>
      const NoticesRead(
        data: [
          Notice(
            title: '关于2026年秋季学期选课通知',
            publishedAt: '2026-09-01',
            url: 'https://example.edu.cn/notice/1',
            summary: '第一轮选课将于本周五开启，请按培养方案及时确认。',
          ),
          Notice(
            title: '图书馆秋季开放时间调整',
            publishedAt: '2026-09-03',
            url: 'https://example.edu.cn/notice/2',
            summary: '学院路与沙河校区图书馆每日开放至 22:30。',
          ),
        ],
      );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(mockLocalTaskSupportDirectory);

  testWidgets(
    'TodayPage renders two-column Bento dashboard at 1280x800 and 1600x960',
    (tester) async {
      for (final size in [const Size(1280, 800), const Size(1600, 960)]) {
        _setViewport(tester, size);
        await tester.pumpWidget(
          GinkgoApp(
            key: ValueKey('today-bento-${size.width.toInt()}'),
            service: _Phase2Service(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('today-desktop-quickbar')), findsOneWidget);
        expect(find.byKey(const Key('today-quick-schedule')), findsOneWidget);
        expect(find.byKey(const Key('today-quick-homework')), findsOneWidget);
        expect(find.byKey(const Key('today-quick-grades')), findsOneWidget);
        expect(find.byKey(const Key('today-quick-classroom')), findsOneWidget);

        final courseRect = tester.getRect(find.byType(TodayCourseSection));
        final sideRect = tester.getRect(
          find.byKey(const Key('today-service-library')),
        );
        expect(courseRect.right, lessThanOrEqualTo(sideRect.left + 32));
        expect(sideRect.left, greaterThan(courseRect.left + 300));
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.byKey(const Key('today-quick-grades')));
      await tester.pumpAndSettle();
      expect(find.byType(GradesDesktopTable), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'SchedulePage uses desktop toolbar and inline course inspector drawer',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(GinkgoApp(service: _Phase2Service()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('desktop-sidebar')),
          matching: find.text('课表'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ScheduleControls), findsOneWidget);
      expect(find.byKey(const Key('schedule-prev-week')), findsOneWidget);
      expect(find.byKey(const Key('schedule-next-week')), findsOneWidget);
      expect(find.text('学期'), findsOneWidget);

      await tester.tap(find.byKey(const Key('schedule-next-week')));
      await tester.pumpAndSettle();
      expect(find.text('第 3 周'), findsWidgets);

      await tester.tap(find.text('算法设计与分析').first);
      await tester.pumpAndSettle();
      final inspector = find.byKey(const Key('schedule-desktop-inspector'));
      expect(inspector, findsOneWidget);
      expect(find.text('课程详情'), findsOneWidget);
      expect(tester.getRect(inspector).width, 320);

      await tester.tap(find.byKey(const Key('schedule-inspector-close')));
      await tester.pumpAndSettle();
      expect(inspector, findsNothing);

      await tester.tap(find.text('算法设计与分析').first);
      await tester.pumpAndSettle();
      expect(inspector, findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(inspector, findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'HomeworkPage uses Master-Detail split pane without leaving list',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(GinkgoApp(service: _Phase2Service()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('desktop-sidebar')),
          matching: find.text('学校作业'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DesktopSplitPane), findsOneWidget);
      expect(find.text('选择一项作业'), findsOneWidget);

      await tester.tap(find.byKey(const Key('homework-spoc:b')));
      await tester.pumpAndSettle();
      expect(find.text('作业详情'), findsOneWidget);
      expect(find.byKey(const Key('homework-spoc:b')), findsOneWidget);

      await tester.tap(find.byKey(const Key('homework-detail-close')));
      await tester.pumpAndSettle();
      expect(find.text('作业详情'), findsNothing);
      expect(find.text('选择一项作业'), findsOneWidget);

      await tester.tap(find.byKey(const Key('homework-spoc:b')));
      await tester.pumpAndSettle();
      expect(find.text('作业详情'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('作业详情'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'NoticesPage uses Master-Detail split pane and updates right pane',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(GinkgoApp(service: _Phase2Service()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('desktop-sidebar-command-trigger')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('desktop-command-palette-input')),
        '校园通知',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('command-palette-notices')));
      await tester.pumpAndSettle();

      expect(find.byType(DesktopSplitPane), findsOneWidget);
      expect(find.text('选择一条校园通知'), findsOneWidget);

      await tester.tap(find.byKey(const Key('notice-item-0')));
      await tester.pumpAndSettle();
      expect(find.text('通知详情'), findsOneWidget);
      expect(
        find.text('第一轮选课将于本周五开启，请按培养方案及时确认。'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('notice-item-1')));
      await tester.pumpAndSettle();
      expect(
        find.text('学院路与沙河校区图书馆每日开放至 22:30。'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('notice-detail-close')));
      await tester.pumpAndSettle();
      expect(find.text('选择一条校园通知'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'GradesPage renders compact sortable desktop table and inline detail',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));
      await tester.pumpWidget(GinkgoApp(service: _Phase2Service()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('desktop-sidebar')),
          matching: find.text('成绩'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GradesDesktopTable), findsOneWidget);
      expect(find.text('课程代码'), findsOneWidget);

      final defaultBTop =
          tester.getRect(find.byKey(const Key('grade-course-b'))).top;
      final defaultATop =
          tester.getRect(find.byKey(const Key('grade-course-a'))).top;
      expect(defaultBTop, lessThan(defaultATop));

      await tester.tap(find.byKey(const Key('grades-sort-score')));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('grade-course-a'))).top,
        lessThan(tester.getRect(find.byKey(const Key('grade-course-b'))).top),
      );

      await tester.tap(find.byKey(const Key('grades-sort-credit')));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('grade-course-a'))).top,
        lessThan(tester.getRect(find.byKey(const Key('grade-course-b'))).top),
      );

      await tester.tap(find.byKey(const Key('grade-course-a')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('grades-desktop-detail')), findsOneWidget);

      await tester.tap(find.byKey(const Key('grades-detail-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('grades-desktop-detail')), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
