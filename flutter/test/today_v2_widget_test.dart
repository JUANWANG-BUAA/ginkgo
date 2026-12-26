import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/features/tasks/tasks_page.dart';
import 'package:ginkgo_mirror/features/today/today_action_row.dart';
import 'package:ginkgo_mirror/features/today/today_course_focus.dart';
import 'package:ginkgo_mirror/features/today/today_course_section.dart';
import 'package:ginkgo_mirror/features/today/today_checkin_section.dart';
import 'package:ginkgo_mirror/features/today/today_homework_section.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/features/today/today_tasks_section.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

import 'local_tasks_read_fixture.dart';
import 'platform_actions_fake.dart';

final clock = DateTime.utc(2026, 10, 22, 9);
const oneCourseToday = TodayResponse(
  date: '2026-10-22',
  courses: [TodayCourse(name: '合成课程', time: '14:00-15:00', place: '合成教学楼')],
);
const emptyCourses = TodayResponse(date: '2026-10-22', courses: []);
const emptyHomework = HomeworkResponse(
  termName: '合成学期',
  termCode: 'synthetic',
  items: [],
);
const oneHomework = HomeworkResponse(
  termName: '合成学期',
  termCode: 'synthetic',
  items: [
    HomeworkItem(
      id: 'spoc:assignment-one',
      courseName: '合成课程',
      title: '合成报告',
      dueAt: '2026-10-22T12:00:00+08:00',
      status: HomeworkStatus.pending,
    ),
  ],
);
Map<String, Object> task(
  String id, {
  String due = '',
  bool completed = false,
}) => {'id': id, 'title': '事项$id', 'due': due, 'completed': completed};
LocalTaskRecord record(String id, {String due = '', bool completed = false}) =>
    LocalTaskRecord(id: id, title: '事项$id', due: due, completed: completed);
LocalTasksRead tasksPayload(List<Map<String, dynamic>> tasks) =>
    tasksRead(tasks);

/// This fake owns only Today capabilities. Any eager unrelated module call fails.
class TodayFake extends Fake implements MirrorService {
  int courseReads = 0, homeworkReads = 0, taskReads = 0, checkinReads = 0;
  final roots = <String>[];
  final details = <String>[];
  final courseRequests = <Completer<TodayResponse>>[];
  final homeworkRequests = <Completer<HomeworkResponse>>[];
  final taskRequests = <Completer<LocalTasksRead>>[];
  bool holdCourses = false, holdHomework = false, holdTasks = false;
  TodayResponse todayCourses = emptyCourses;
  CheckInResponse checkinResult = const CheckInResponse(
    date: '2026-10-22',
    courses: [],
    fromCache: true,
    stale: false,
  );
  HomeworkResponse assignments = emptyHomework;
  LocalTasksRead local = tasksPayload([]);
  @override
  bool get isDemo => true;
  @override
  Future<TodayResponse> today({bool forceRefresh = false}) {
    courseReads++;
    if (!holdCourses) return Future.value(todayCourses);
    final c = Completer<TodayResponse>();
    courseRequests.add(c);
    return c.future;
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) {
    homeworkReads++;
    if (!holdHomework) return Future.value(assignments);
    final c = Completer<HomeworkResponse>();
    homeworkRequests.add(c);
    return c.future;
  }

  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) async {
    checkinReads++;
    return checkinResult;
  }

  @override
  Future<LocalTasksRead> editTasks({
    required String root,
    required String action,
    String? id,
    String? title,
    String? due,
    bool? completed,
  }) {
    expect(action, 'load'); // Today must never write or auto-complete a task.
    roots.add(root);
    taskReads++;
    if (!holdTasks) return Future.value(local);
    final c = Completer<LocalTasksRead>();
    taskRequests.add(c);
    return c.future;
  }

  @override
  Future<HomeworkDetailResponse> homeworkDetail(
    String assignmentId, {
    bool forceRefresh = false,
  }) async {
    details.add(assignmentId);
    return const HomeworkDetailResponse(
      status: '待完成',
      stale: false,
      content: '合成内容',
    );
  }
}

class _ReminderPlatform implements ReminderPlatform {
  @override
  Future<void> replace(List<Map<String, Object>> plans) async {}
}

class ReminderSpy extends ReminderController {
  ReminderSpy(MirrorService service)
    : super(
        service: service,
        account: 'synthetic',
        visibility: null,
        persist: false,
        platform: _ReminderPlatform(),
      );
  final updates = <HomeworkResponse>[];
  @override
  Future<void> restore() async {}
  @override
  Future<void> refresh({bool includeHomework = true}) async {}
  @override
  Future<void> reconcile() async {}
  @override
  Future<void> stop() async {}
  @override
  void updateHomework(HomeworkResponse data) {
    updates.add(data);
  }
}

Widget host(
  Widget child, {
  double scale = 1,
  Brightness brightness = Brightness.light,
}) => CupertinoApp(
  theme: CupertinoThemeData(brightness: brightness),
  home: MediaQuery(
    data: MediaQueryData(
      textScaler: TextScaler.linear(scale),
      disableAnimations: true,
    ),
    child: child,
  ),
);
Widget page(TodayFake service, {String account = 'a'}) => TodayPage(
  fileActions: platformActions,
  service: service,
  storageRoot: '/synthetic/tasks',
  accountName: '同名用户',
  accountId: account,
  now: () => DateTime.utc(2026, 10, 22, 1),
);
void size(WidgetTester tester, [Size value = const Size(430, 2200)]) {
  tester.view.physicalSize = value;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> clear(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

class _QuietTodayFake extends TodayFake {
  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async => const ScheduleResponse(
    terms: [],
    weeks: [],
    termId: 'synthetic',
    weekNumber: 1,
    courses: [],
    exams: [],
  );
}

void main() {
  testWidgets(
    'quiet day hides empty course and checkin cards and shows clean all-clear state',
    (tester) async {
      size(tester);
      final service = _QuietTodayFake()
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: 'synthetic',
          items: [],
          rolesComplete: true,
        );
      await tester.pumpWidget(host(page(service)));
      await tester.pumpAndSettle();
      expect(service.checkinReads, 0);
      expect(find.byKey(const Key('today-courses')), findsNothing);
      expect(find.byKey(const Key('today-checkin')), findsNothing);
      expect(find.byKey(const Key('today-homework')), findsNothing);
      expect(find.byKey(const Key('today-tasks')), findsNothing);
      expect(find.byKey(const Key('today-open-diagnostics')), findsNothing);
      expect(find.byKey(const Key('today-all-clear')), findsOneWidget);
      expect(find.text('今天暂无安排'), findsOneWidget);

      // Tapping refresh on a quiet day must NOT flash empty legacy cards or
      // pop open the status banner while requests are in flight.
      service
        ..holdCourses = true
        ..holdHomework = true;
      await tester.tap(find.bySemanticsLabel('刷新今天').first);
      await tester.pump();
      expect(find.byKey(const Key('today-courses')), findsNothing);
      expect(find.byKey(const Key('today-checkin')), findsNothing);
      expect(find.byKey(const Key('today-open-diagnostics')), findsNothing);
      expect(find.text('今天没有课程'), findsNothing);
      expect(find.byKey(const Key('today-all-clear')), findsOneWidget);
      expect(find.text('今天暂无安排'), findsNothing);
      expect(find.text('正在更新今天的安排…'), findsOneWidget);
      service.courseRequests.single.complete(emptyCourses);
      service.homeworkRequests.single.complete(service.assignments);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('today-all-clear')), findsOneWidget);
    },
  );

  testWidgets('the dashboard reads checkin only after an explicit action', (
    tester,
  ) async {
    size(tester);
    final service = TodayFake()..todayCourses = oneCourseToday;
    await tester.pumpWidget(host(page(service)));
    await tester.pumpAndSettle();
    expect(service.checkinReads, 0);
    expect(find.byKey(const Key('today-checkin')), findsOneWidget);
    expect(find.byKey(const Key('today-checkin-entry')), findsNothing);
    await tester.tap(find.text('查看课程签到'));
    await tester.pumpAndSettle();
    expect(service.checkinReads, 1);
    expect(find.byKey(const Key('today-checkin')), findsNothing);
  });

  testWidgets('a check-in auth failure offers only a local read retry', (
    tester,
  ) async {
    size(tester);
    final service = TodayFake()
      ..todayCourses = oneCourseToday
      ..checkinResult = const CheckInResponse(
        date: '',
        courses: [],
        fromCache: false,
        stale: false,
        failure: FailureCode.moduleAuthRequired,
      );
    await tester.pumpWidget(host(page(service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看课程签到'));
    await tester.pumpAndSettle();
    final section = find.byKey(const Key('today-checkin'));
    expect(find.text('签到服务认证未完成'), findsOneWidget);
    expect(find.textContaining('重新登录'), findsNothing);
    expect(find.text('今天没有签到任务'), findsNothing);
    final before = (service.courseReads, service.homeworkReads, service.taskReads);
    service.checkinResult = const CheckInResponse(
      date: '2026-10-22',
      courses: [],
      fromCache: false,
      stale: false,
    );
    await tester.tap(find.descendant(of: section, matching: find.text('重试')));
    await tester.pumpAndSettle();
    expect(service.checkinReads, 2);
    expect((service.courseReads, service.homeworkReads, service.taskReads), before);
    expect(find.byKey(const Key('today-checkin')), findsNothing);
    expect(find.text('签到服务认证未完成'), findsNothing);
  });

  testWidgets('old empty check-in snapshot stays visible and can refresh', (
    tester,
  ) async {
    size(tester);
    var retries = 0;
    final section = RefreshSection<CheckInResponse>()
      ..value = const CheckInResponse(
        date: '2026-10-20',
        courses: [],
        fromCache: true,
        stale: true,
      );
    await tester.pumpWidget(
      host(
        TodayCheckInSection(
          section: section,
          now: clock,
          onRetry: () => retries++,
          onOpen: () {},
        ),
      ),
    );
    expect(find.text('签到日期待更新'), findsOneWidget);
    expect(find.textContaining('2026-10-20'), findsWidgets);
    expect(find.text('今天没有可签到的课程'), findsNothing);
    await tester.tap(find.text('签到日期待更新'));
    expect(retries, 1);
    await clear(tester);
    section.dispose();
  });

  testWidgets('confirmed empty dashboard sections collapse, errors remain', (
    tester,
  ) async {
    size(tester);
    final checkins = RefreshSection<CheckInResponse>()
      ..value = const CheckInResponse(
        date: '2026-10-22',
        courses: [],
        fromCache: false,
        stale: false,
      );
    await tester.pumpWidget(
      host(
        TodayCheckInSection(
          section: checkins,
          now: clock,
          onRetry: () {},
          onOpen: () {},
        ),
      ),
    );
    expect(find.byKey(const Key('today-checkin')), findsNothing);
    checkins.error = '合成签到读取失败';
    await tester.pumpWidget(
      host(
        TodayCheckInSection(
          section: checkins,
          now: clock,
          onRetry: () {},
          onOpen: () {},
        ),
      ),
    );
    expect(find.text('合成签到读取失败'), findsOneWidget);
    expect(find.text('上次读取没有签到记录'), findsOneWidget);
    expect(find.text('今天没有可签到的课程'), findsNothing);
    expect(find.text('今天没有签到任务'), findsNothing);
    checkins.dispose();

    final tasks = RefreshSection<TodayTasksSnapshot>()
      ..value = TodayTasksSnapshot([], clock);
    await tester.pumpWidget(
      host(
        TodayTasksSection(
          section: tasks,
          now: clock,
          onRetry: () {},
          onOpen: (_) {},
        ),
      ),
    );
    expect(find.byKey(const Key('today-tasks')), findsNothing);
    tasks.error = '合成本机待办读取失败';
    await tester.pumpWidget(
      host(
        TodayTasksSection(
          section: tasks,
          now: clock,
          onRetry: () {},
          onOpen: (_) {},
        ),
      ),
    );
    expect(find.text('合成本机待办读取失败'), findsOneWidget);
    tasks.dispose();
  });

  testWidgets('confirmed complete homework can collapse', (tester) async {
    size(tester);
    final homework = RefreshSection<HomeworkResponse>()
      ..value = const HomeworkResponse(
        termName: '合成学期',
        termCode: 'synthetic',
        items: [
          HomeworkItem(
            id: 'past',
            courseRole: 'student',
            courseName: '合成课程',
            title: '历史已截止作业',
            dueAt: '2026-10-01 23:59:00',
            status: HomeworkStatus.pending,
          ),
        ],
        rolesComplete: true,
      );
    await tester.pumpWidget(
      host(TodayHomeworkSection(section: homework, onRetry: () {}, now: clock)),
    );
    expect(find.byKey(const Key('today-homework')), findsNothing);
    expect(find.text('有已截止作业'), findsNothing);
    homework.dispose();
  });

  test('school clocks validate ranges, midnight and date-only deadlines', () {
    expect(todaySchoolNow(DateTime.utc(2026, 10, 21, 17)).day, 22);
    expect(todayDate('2026-02-30'), isNull);
    expect(TodayCourseWindow.parse('2026-10-22', '25:00-26:00'), isNull);
    expect(TodayCourseWindow.parse('2026-10-22', '08:00-08:00'), isNull);
    final cross = TodayCourseWindow.parse('2026-10-22', '23:30-00:20')!;
    expect(cross.ends.day, 23);
    expect(cross.status(DateTime.utc(2026, 10, 22, 23, 30)), '正在上课');
    expect(cross.status(DateTime.utc(2026, 10, 23, 0, 20)), '已结束');
    expect(todayDueLabel('2026-10-22', clock, localTask: true), '截止 今天（日期）');
    expect(
      todayDueLabel('2026-10-22', DateTime.utc(2026, 10, 23), localTask: true),
      '已截止 10月22日（日期）',
    );
    expect(todayDueLabel('2026-10-22T02:00:00Z', clock), '截止 今天 10:00');
    expect(
      todayCompareDue('2026-10-22T12:00:00+08:00', '2026-10-22'),
      lessThan(0),
    );
    expect(todayDueLabel('', clock, localTask: true), '无截止时间');
    expect(todayDueLabel(null, clock), '截止时间待确认');
    expect(todayDueLabel('invalid', clock), contains('待确认'));
  });

  testWidgets('focus selects ongoing before next and honors exact end', (
    tester,
  ) async {
    size(tester);
    const data = TodayResponse(
      date: '2026-10-22',
      courses: [
        TodayCourse(name: '下午课程', time: '14:00-15:00', place: '合成B楼'),
        TodayCourse(name: '上午课程', time: '08:00-09:00', place: '合成A楼'),
        TodayCourse(name: '未知课程'),
      ],
    );
    await tester.pumpWidget(
      host(
        TodayCourseFocus(
          data: data,
          now: DateTime.utc(2026, 10, 22, 8),
          onOpen: () {},
        ),
      ),
    );
    expect(find.text('上午课程'), findsOneWidget);
    expect(find.textContaining('正在上课'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('today-course-focus'))).height,
      greaterThanOrEqualTo(48),
    );
    await tester.pumpWidget(host(TodayCourseFocus(data: data, now: clock)));
    expect(find.text('下午课程'), findsOneWidget);
    expect(find.textContaining('下一节课'), findsOneWidget);
    await tester.pumpWidget(
      host(TodayCourseFocus(data: data, now: DateTime.utc(2026, 10, 22, 16))),
    );
    expect(find.text('部分课程时间待确认'), findsOneWidget);
    await tester.pumpWidget(
      host(TodayCourseFocus(data: data, now: DateTime.utc(2026, 10, 23))),
    );
    expect(find.text('课表日期待更新'), findsOneWidget);
  });

  testWidgets('an empty snapshot from yesterday is not today confirmed empty', (
    tester,
  ) async {
    size(tester);
    await tester.pumpWidget(
      host(
        TodayCourseSection(
          data: emptyCourses,
          now: DateTime.utc(2026, 10, 23),
          loading: false,
          error: null,
          expanded: false,
          onToggleExpanded: () {},
          onRetry: () {},
        ),
      ),
    );
    expect(find.text('今天没有课程'), findsNothing);
    expect(find.text('课表日期待更新'), findsOneWidget);
  });

  testWidgets(
    'homework sorts deadlines, opens exact item, never labels unknown empty',
    (tester) async {
      size(tester);
      final section = RefreshSection<HomeworkResponse>()
        ..value = const HomeworkResponse(
          termName: '',
          termCode: 'synthetic',
          items: [
            HomeworkItem(
              id: 'unknownDue',
              courseName: '课程',
              title: '无日期作业',
              status: HomeworkStatus.pending,
            ),
            HomeworkItem(
              id: 'late',
              courseName: '课程',
              title: '较晚作业',
              dueAt: '2026-10-23T12:00:00+08:00',
              status: HomeworkStatus.pending,
            ),
            HomeworkItem(
              id: 'soon',
              courseName: '课程',
              title: '近期作业',
              dueAt: '2026-10-22T12:00:00+08:00',
              status: HomeworkStatus.pending,
            ),
            HomeworkItem(
              id: 'assistant',
              courseRole: 'assistant',
              courseName: '课程',
              title: '助教作业',
              status: HomeworkStatus.pending,
            ),
          ],
        );
      HomeworkItem? opened;
      await tester.pumpWidget(
        host(
          TodayHomeworkSection(
            section: section,
            onRetry: () {},
            onOpenItem: (item) => opened = item,
            now: clock,
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.text('近期作业')).dy,
        lessThan(tester.getTopLeft(find.text('较晚作业')).dy),
      );
      expect(
        tester.getTopLeft(find.text('较晚作业')).dy,
        lessThan(tester.getTopLeft(find.text('无日期作业')).dy),
      );
      expect(find.text('助教作业'), findsNothing);
      expect(find.text('截止待确认'), findsOneWidget);
      await tester.tap(find.byKey(const Key('today-homework-item-soon')));
      expect(opened?.id, 'soon');
      section.value = const HomeworkResponse(
        termName: '',
        termCode: 's',
        items: [
          HomeworkItem(
            id: 'u',
            courseName: '课程',
            title: '未知',
            status: HomeworkStatus.unknown,
          ),
        ],
      );
      await tester.pumpWidget(
        host(
          TodayHomeworkSection(section: section, onRetry: () {}, now: clock),
        ),
      );
      expect(find.text('作业状态尚未确认'), findsOneWidget);
      expect(find.text('当前没有待处理作业'), findsNothing);
      section.dispose();
    },
  );

  testWidgets('homework shows the source snapshot time on a failed refresh', (
    tester,
  ) async {
    size(tester);
    final section = RefreshSection<HomeworkResponse>()
      ..value = const HomeworkResponse(
        termName: '合成学期',
        termCode: 'synthetic',
        items: [],
        fetchedAt: '2026-10-22T01:23:00Z',
      )
      ..error = '读取失败';
    await tester.pumpWidget(
      host(TodayHomeworkSection(section: section, onRetry: () {}, now: clock)),
    );
    expect(find.textContaining('作业同步：10月22日 09:23'), findsOneWidget);
    expect(find.text('读取失败'), findsOneWidget);
    expect(find.text('当前没有待处理作业'), findsNothing);
    section.dispose();
  });

  testWidgets('empty assignments still report incomplete course roles', (
    tester,
  ) async {
    size(tester);
    final section = RefreshSection<HomeworkResponse>()
      ..value = const HomeworkResponse(
        termName: '合成学期',
        termCode: 'synthetic',
        items: [],
        rolesComplete: false,
      );
    await tester.pumpWidget(
      host(TodayHomeworkSection(section: section, onRetry: () {}, now: clock)),
    );
    expect(find.text('作业结果不完整'), findsOneWidget);
    expect(find.textContaining('课程身份未能全部核对'), findsWidgets);
    expect(find.text('当前没有待处理作业'), findsNothing);
    section.dispose();
  });

  testWidgets(
    'tasks publish while school requests wait; missing payload is not zero',
    (tester) async {
      size(tester);
      final fake = TodayFake()
        ..holdCourses = true
        ..holdHomework = true
        ..local = tasksPayload([task('local', due: '2026-10-22')]);
      await tester.pumpWidget(host(page(fake)));
      await tester.pump();
      expect(find.text('事项local'), findsOneWidget);
      expect(find.text('正在读取今天课程…'), findsOneWidget);
      expect(find.text('正在检查学校作业…'), findsOneWidget);
      expect(fake.roots, ['/synthetic/tasks']);
      await clear(tester);
      final bad = TodayFake()
        ..local = const LocalTasksRead(failure: FailureCode.changedResponse);
      await tester.pumpWidget(host(page(bad)));
      await tester.pumpAndSettle();
      expect(find.text('当前没有未完成待办'), findsNothing);
      expect(find.text('无法读取个人待办，请重试。'), findsOneWidget);
      await clear(tester);
    },
  );

  testWidgets(
    'tasks separate undated and completed and preserve old content on failed refresh',
    (tester) async {
      size(tester);
      final section = RefreshSection<TodayTasksSnapshot>()
        ..value = TodayTasksSnapshot([
          record('date', due: '2026-10-22'),
          record('none'),
          record('done', completed: true),
        ], clock);
      String? opened;
      await tester.pumpWidget(
        host(
          TodayTasksSection(
            section: section,
            now: clock,
            onRetry: () {},
            onOpen: (id) => opened = id,
          ),
        ),
      );
      expect(find.text('事项done'), findsNothing);
      expect(find.text('已完成 1 项'), findsOneWidget);
      expect(find.text('无截止时间'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('事项none')).dy,
        greaterThan(tester.getTopLeft(find.text('事项date')).dy),
      );
      await tester.tap(find.byKey(const Key('today-task-date')));
      expect(opened, 'date');
      await section.refresh(
        () async => const SectionResult(error: '合成读取失败'),
        fallbackError: '失败',
      );
      await tester.pumpWidget(
        host(
          TodayTasksSection(
            section: section,
            now: clock,
            onRetry: () {},
            onOpen: (_) {},
          ),
        ),
      );
      expect(find.text('事项date'), findsOneWidget);
      expect(find.text('合成读取失败'), findsOneWidget);
      expect(find.text('显示上次读取结果，请重试确认。'), findsOneWidget);
      section.dispose();
    },
  );

  testWidgets(
    'linked tasks are hidden only when their homework row is visible',
    (tester) async {
      size(tester);
      LocalTaskRecord linked(String id, String assignment) => LocalTaskRecord(
        id: id,
        title: '本机$id',
        due: '',
        completed: false,
        sourceAssignmentId: assignment,
      );
      final section = RefreshSection<TodayTasksSnapshot>()
        ..value = TodayTasksSnapshot([
          linked('visible', 'assignment-visible'),
          linked('missing', 'assignment-missing'),
        ], clock);
      Widget view(Set<String> visible) => host(
        TodayTasksSection(
          section: section,
          now: clock,
          onRetry: () {},
          onOpen: (_) {},
          visibleHomeworkIds: visible,
        ),
      );
      await tester.pumpWidget(view({'assignment-visible'}));
      expect(find.text('本机visible'), findsNothing);
      expect(find.text('本机missing'), findsOneWidget);
      expect(find.text('已在学校作业区显示，不在此重复；可在待办页查看'), findsOneWidget);
      await tester.pumpWidget(view({}));
      expect(find.text('本机visible'), findsOneWidget);
      expect(find.text('本机missing'), findsOneWidget);
      expect(find.byKey(const Key('today-tasks-linked-note')), findsNothing);
      section.dispose();
    },
  );

  testWidgets(
    'same-name account switch discards late tasks and reminder side effects',
    (tester) async {
      size(tester);
      final fake = TodayFake()
        ..holdHomework = true
        ..holdTasks = true;
      final spy = ReminderSpy(fake);
      Widget scoped(String account) => host(
        ReminderScope(
          service: fake,
          account: 'synthetic',
          controllerFactory: (_, _, _) => spy,
          child: page(fake, account: account),
        ),
      );
      await tester.pumpWidget(scoped('a'));
      await tester.pump();
      await tester.pumpWidget(scoped('b'));
      await tester.pump();
      expect(fake.homeworkRequests.length, 2);
      expect(fake.taskRequests.length, 2);
      fake.homeworkRequests.first.complete(oneHomework);
      fake.taskRequests.first.complete(tasksPayload([task('old')]));
      await tester.pump();
      expect(spy.updates, isEmpty);
      expect(find.text('事项old'), findsNothing);
      fake.homeworkRequests.last.complete(emptyHomework);
      fake.taskRequests.last.complete(tasksPayload([task('new')]));
      await tester.pumpAndSettle();
      expect(spy.updates, [emptyHomework]);
      expect(find.text('事项new'), findsOneWidget);
      expect(find.text('事项old'), findsNothing);
      await clear(tester);
    },
  );

  testWidgets('tab reentry reloads only tasks, not school sections', (
    tester,
  ) async {
    size(tester);
    final fake = TodayFake();
    Widget tab(bool active) =>
        host(TickerMode(enabled: active, child: page(fake)));
    await tester.pumpWidget(tab(true));
    await tester.pumpAndSettle();
    expect(fake.taskReads, 1);
    await tester.pumpWidget(tab(false));
    await tester.pump();
    fake.local = tasksPayload([task('changed')]);
    await tester.pumpWidget(tab(true));
    await tester.pumpAndSettle();
    expect(fake.taskReads, 2);
    expect(fake.courseReads, 1);
    expect(fake.homeworkReads, 1);
    expect(find.text('事项changed'), findsOneWidget);
    await clear(tester);
  });

  testWidgets(
    'homework detail and targeted Tasks navigation reload tasks on return',
    (tester) async {
      size(tester);
      final fake = TodayFake()
        ..assignments = oneHomework
        ..local = tasksPayload([task('one')]);
      await tester.pumpWidget(host(page(fake)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('today-homework-item-spoc:assignment-one')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeworkDetailPage), findsOneWidget);
      expect(fake.details, ['assignment-one']);
      expect(
        tester
            .widget<HomeworkDetailPage>(find.byType(HomeworkDetailPage))
            .storageRoot,
        '/synthetic/tasks',
      );
      expect(fake.roots.every((root) => root == '/synthetic/tasks'), isTrue);
      final beforeReturn = fake.taskReads;
      fake.local = tasksPayload([task('one'), task('linked')]);
      Navigator.of(tester.element(find.byType(HomeworkDetailPage))).pop();
      await tester.pumpAndSettle();
      expect(fake.taskReads, beforeReturn + 1);
      expect(find.text('事项linked'), findsOneWidget);
      await tester.tap(find.byKey(const Key('today-task-one')));
      await tester.pumpAndSettle();
      final target = tester.widget<TasksPage>(find.byType(TasksPage));
      expect(target.initialTaskId, 'one');
      expect(target.storageRoot, '/synthetic/tasks');
      Navigator.of(tester.element(find.byType(TasksPage))).pop();
      await tester.pumpAndSettle();
      expect(fake.taskReads, beforeReturn + 3);
      expect(fake.courseReads, 1);
      expect(fake.homeworkReads, 1);
      await clear(tester);
    },
  );

  testWidgets(
    '320dp large text dark and Windows wide layout expose readable semantic actions',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        for (final viewport in [
          const Size(320, 2400),
          const Size(1280, 1400),
        ]) {
          size(tester, viewport);
          final fake = TodayFake()
            ..assignments = oneHomework
            ..local = tasksPayload([task('a', due: '2026-10-22')]);
          await tester.pumpWidget(
            host(page(fake), scale: 2, brightness: Brightness.dark),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byKey(const Key('today-task-a')));
          await tester.pumpAndSettle();
          final action = find.byKey(const Key('today-task-a'));
          expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
          expect(
            find.descendant(of: action, matching: find.byType(TodayActionRow)),
            findsNothing,
          );
          expect(find.text('事项a'), findsOneWidget);
          expect(find.bySemanticsLabel(RegExp('事项a')), findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp('截止.*事项a', dotAll: true)),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await clear(tester);
        }
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'TA and hidden iClass check-in courses never pop up on Today',
    (tester) async {
      size(tester);
      // 1. Quiet day (0 student courses today): refreshing Today must NOT pop
      // up a TA course returned by iClass.
      final quiet = _QuietTodayFake()
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: 'synthetic',
          items: [],
          rolesComplete: true,
        )
        ..checkinResult = const CheckInResponse(
          date: '2026-10-22',
          courses: [
            CheckInCourse(
              id: 'ta-session-1',
              courseId: 'ta-course-1',
              courseName: '助教实验课',
              beginsAt: '14:00',
              endsAt: '15:35',
              status: CheckInStatus.notSigned,
              mergedRecordCount: 1,
              conflicting: false,
            ),
          ],
          fromCache: false,
          stale: false,
        );
      await tester.pumpWidget(host(page(quiet)));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('刷新今天').first);
      await tester.pumpAndSettle();
      expect(quiet.checkinReads, 0);
      expect(find.byKey(const Key('today-checkin')), findsNothing);
      expect(find.text('助教实验课'), findsNothing);
      expect(find.byKey(const Key('today-all-clear')), findsOneWidget);

      // 2. Day with a student course + a TA course in iClass: only the
      // student's own scheduled course appears in TodayCheckInSection.
      final mixed = TodayFake()
        ..todayCourses = oneCourseToday
        ..checkinResult = const CheckInResponse(
          date: '2026-10-22',
          courses: [
            CheckInCourse(
              id: 'stu-session-1',
              courseId: 'stu-course-1',
              courseName: '合成课程',
              beginsAt: '14:00',
              endsAt: '15:00',
              status: CheckInStatus.notSigned,
              mergedRecordCount: 1,
              conflicting: false,
            ),
            CheckInCourse(
              id: 'ta-session-2',
              courseId: 'ta-course-2',
              courseName: '助教实验课',
              beginsAt: '16:00',
              endsAt: '17:35',
              status: CheckInStatus.notSigned,
              mergedRecordCount: 1,
              conflicting: false,
            ),
          ],
          fromCache: false,
          stale: false,
        );
      final visibility = CourseVisibility('a');
      await tester.pumpWidget(
        host(
          CourseVisibilityScope(
            account: 'a',
            controllerFactory: (_) => visibility,
            child: page(mixed),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看课程签到'));
      await tester.pumpAndSettle();
      // Header carries date context instead of decorative copy, and check-in
      // fuses directly into 今日课程 without rendering a duplicate 课程签到 card.
      expect(find.text('从今日课程开始安排一天'), findsNothing);
      expect(find.textContaining('10月22日 · 周四'), findsWidgets);
      expect(find.text('课程签到'), findsNothing);
      expect(find.text('未签到 · 去签到'), findsOneWidget);
      expect(find.byKey(const Key('today-checkin-stu-session-1')), findsOneWidget);
      expect(find.byKey(const Key('today-checkin-ta-session-2')), findsNothing);
      expect(find.text('助教实验课'), findsNothing);

      // 3. Hiding the student course in CourseVisibilityScope ('iclass') hides
      // its fused check-in pill from Today as well.
      await visibility.setHidden('iclass', 'stu-course-1', true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('today-checkin-stu-session-1')), findsNothing);
      expect(find.byKey(const Key('today-checkin')), findsNothing);

      // 4. Even without a confirmed timetable, SPOC-confirmed assistant courses
      // are filtered out of TodayCheckInSection.
      final section = RefreshSection<CheckInResponse>()
        ..value = mixed.checkinResult;
      await tester.pumpWidget(
        host(
          TodayCheckInSection(
            section: section,
            now: clock,
            homework: const HomeworkResponse(
              termName: '合成学期',
              termCode: 'synthetic',
              items: [
                HomeworkItem(
                  id: 'hw-ta',
                  courseId: 'spoc-ta',
                  courseName: '助教实验课',
                  title: '助教作业',
                  courseRole: 'assistant',
                  status: HomeworkStatus.pending,
                ),
              ],
              rolesComplete: true,
            ),
            onRetry: () {},
            onOpen: () {},
          ),
        ),
      );
      expect(find.byKey(const Key('today-checkin-stu-session-1')), findsOneWidget);
      expect(find.byKey(const Key('today-checkin-ta-session-2')), findsNothing);
      await clear(tester);
      section.dispose();
    },
  );
}
