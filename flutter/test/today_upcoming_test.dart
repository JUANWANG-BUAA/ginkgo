import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/today/today_course_focus.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';

import 'platform_actions_fake.dart';
import 'today_v2_widget_test.dart' show TodayFake;

const _courses = TodayResponse(
  date: '2026-12-22',
  courses: [
    TodayCourse(name: '下午实验', time: '14:00-15:35', place: '实验楼'),
    TodayCourse(name: '矩阵分析', time: '10:00-11:35', place: '主楼 201'),
    TodayCourse(name: '机器人学', time: '08:00-09:35', place: '教学楼 102'),
  ],
);

void main() {
  testWidgets(
    '320dp large text wraps the course, room preview and assignment title',
    (tester) async {
      tester.view.physicalSize = const Size(320, 2100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const title = '移动机器人路径规划与定位导航实验';
      const place = '教学楼一层阶梯教室 102';
      const homework = '移动机器人第五次作业与实验报告';
      final service = TodayFake()
        ..todayCourses = const TodayResponse(
          date: '2026-12-22',
          courses: [
            TodayCourse(name: title, time: '08:00-09:35', place: place),
            TodayCourse(name: '矩阵分析与应用', time: '10:00-11:35', place: '主楼 201'),
          ],
        )
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: '2026-20271',
          rolesComplete: true,
          items: [
            HomeworkItem(
              id: 'a',
              title: homework,
              courseName: '机器人学',
              status: HomeworkStatus.pending,
            ),
          ],
        );
      await tester.pumpWidget(
        CupertinoApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 2100),
              textScaler: TextScaler.linear(1.65),
            ),
            child: TodayPage(
              service: service,
              fileActions: platformActions,
              storageRoot: '/synthetic/tasks',
              now: () => DateTime.utc(2026, 12, 22, 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final text in [
        title,
        place,
        '下节 10:00 · 主楼 201 · 矩阵分析与应用',
        homework,
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      }
    },
  );

  testWidgets(
    'Today follows the minute boundary and shows the next room while in class without another read',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var now = DateTime.utc(2026, 12, 21, 23, 59, 56);
      final service = TodayFake()
        ..todayCourses = _courses
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: '2026-20271',
          rolesComplete: true,
          items: [
            HomeworkItem(
              id: 'one',
              title: '插值报告',
              courseName: '数值分析',
              dueAt: '2026-12-22 08:00:15',
              status: HomeworkStatus.pending,
            ),
          ],
        );
      await tester.pumpWidget(
        CupertinoApp(
          home: TodayPage(
            service: service,
            fileActions: platformActions,
            storageRoot: '/synthetic/tasks',
            now: () => now,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('下一节课'), findsOneWidget);
      expect(find.textContaining('主楼 201'), findsNothing);
      now = now.add(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 4));
      expect(find.textContaining('正在上课'), findsOneWidget);
      expect(find.textContaining('下节 10:00 · 主楼 201 · 矩阵分析'), findsOneWidget);
      expect(find.text('插值报告'), findsOneWidget);
      now = now.add(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('插值报告'), findsNothing);
      await tester.tap(find.byKey(const Key('today-toggle-courses')));
      await tester.pumpAndSettle();
      expect(find.text('矩阵分析'), findsOneWidget);
      expect(find.textContaining('下节 10:00'), findsNothing);
      expect(service.courseReads, 1);
      expect(service.homeworkReads, 1);
      expect(service.checkinReads, 0);
    },
  );

  testWidgets(
    'overlapping classes are identified and stale or undated rows do not predict a room',
    (tester) async {
      Future<void> show({bool stale = false}) => tester.pumpWidget(
        CupertinoApp(
          home: SingleChildScrollView(
            child: TodayCourseFocus(
              data: const TodayResponse(
                date: '2026-12-22',
                courses: [
                  TodayCourse(name: '实验', time: '08:30-10:00', place: '实验楼'),
                  TodayCourse(name: '数学', time: '08:00-09:00'),
                  TodayCourse(name: '讨论课', place: '逸夫楼'),
                ],
              ),
              now: DateTime.utc(2026, 12, 22, 8, 40),
              stale: stale,
            ),
          ),
        ),
      );
      await show();
      expect(find.textContaining('时间重叠'), findsOneWidget);
      expect(find.textContaining('实验楼'), findsOneWidget);
      expect(find.textContaining('逸夫楼'), findsNothing);
      await show(stale: true);
      expect(find.textContaining('时间重叠'), findsNothing);
      expect(find.textContaining('上次课表'), findsOneWidget);
    },
  );
}
