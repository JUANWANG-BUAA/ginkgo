import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/features/tasks/task_editor.dart';
import 'package:ginkgo_mirror/features/tasks/tasks_page.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/features/today/today_tasks_section.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/shared/task_agenda.dart';

import 'platform_actions_fake.dart';
import 'task_link_widget_test.dart' as tasks;
import 'today_v2_widget_test.dart';

class _BrokenReminders extends ReminderSpy {
  _BrokenReminders(super.service, {this.hold});
  final Completer<void>? hold;

  @override
  Future<void> updateTasks(List<LocalTaskRecord> tasks) async {
    if (tasks.isEmpty || tasks.first.completed) return;
    if (hold != null) await hold!.future;
    throw StateError('synthetic reminder failure');
  }
}

void main() {
  test('Beijing midnight moves date-only and exact deadlines together', () {
    final agenda = TaskAgenda([
      record('tomorrow', due: '2026-10-23'),
      record('midnight', due: '2026-10-22T16:00:00Z'),
      record('today', due: '2026-10-22'),
      record('unknown', due: '时间待定'),
      record('none'),
      record('done', due: '2026-10-22', completed: true),
    ]);
    final midnight = DateTime.utc(2026, 10, 23);
    final before = agenda.at(midnight.subtract(const Duration(seconds: 1)));
    expect(before.sections['今天截止']!.single.id, 'today');
    expect(before.nextDeadline, midnight);
    final after = agenda.at(midnight);
    expect(after.sections['今天截止']!.single.id, 'tomorrow');
    expect(after.sections['已逾期']!.map((row) => row.id), ['midnight', 'today']);
    expect(after.sections['时间待确认']!.single.id, 'unknown');
    expect(after.sections['无截止时间']!.single.id, 'none');
    expect(after.pending.length, 5);
    expect(after.nextDeadline, DateTime.utc(2026, 10, 24));
  });

  testWidgets('a visible assignment does not prove complete role coverage', (
    tester,
  ) async {
    size(tester);
    final fake = TodayFake()..assignments = oneHomework;
    await tester.pumpWidget(host(page(fake)));
    await tester.pumpAndSettle();
    expect(find.text('合成报告'), findsOneWidget);
    expect(find.text('作业范围待确认'), findsOneWidget);
    expect(fake.homeworkReads, 1);
    await clear(tester);
  });

  testWidgets('save stays reachable above a narrow phone keyboard at 2x', (
    tester,
  ) async {
    size(tester, const Size(320, 700));
    await tester.pumpWidget(
      CupertinoApp(
        home: MediaQuery(
          data: const MediaQueryData(
            viewInsets: EdgeInsets.only(bottom: 300),
            textScaler: TextScaler.linear(2),
          ),
          child: TaskEditor(title: '合成记录', onSave: (_) async => false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('task-save'));
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.getBottomRight(save).dy, lessThanOrEqualTo(400));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('保存未确认').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed reminder does not undo confirmed local storage', (
    tester,
  ) async {
    tasks.phone(tester);
    final local = tasks.TaskFake();
    await tester.pumpWidget(
      host(
        ReminderScope(
          service: TodayFake(),
          account: 'demo',
          controllerFactory: (service, account, visibility) =>
              _BrokenReminders(service),
          child: TasksPage(
            fileActions: platformActions,
            service: local,
            storageRoot: '/synthetic',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tasks.press(tester, 'tasks-add');
    await tester.enterText(find.byKey(const Key('task-title')), '提交实验记录');
    await tasks.press(tester, 'task-save');
    expect(find.byType(TaskEditor), findsNothing);
    expect(find.textContaining('提醒未能更新'), findsOneWidget);
    expect(find.text('提交实验记录'), findsOneWidget);
    expect(local.calls, ['load', 'add']);
    await clear(tester);
  });

  testWidgets('a late reminder error cannot obscure a newer completion', (
    tester,
  ) async {
    tasks.phone(tester);
    final local = tasks.TaskFake();
    final hold = Completer<void>();
    await tester.pumpWidget(
      host(
        ReminderScope(
          service: TodayFake(),
          account: 'demo',
          controllerFactory: (service, account, visibility) =>
              _BrokenReminders(service, hold: hold),
          child: TasksPage(
            fileActions: platformActions,
            service: local,
            storageRoot: '/synthetic',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tasks.press(tester, 'tasks-add');
    await tester.enterText(find.byKey(const Key('task-title')), '复核报告');
    await tasks.press(tester, 'task-save');
    await tasks.press(tester, 'task-toggle-local:new');
    expect(local.calls, ['load', 'add', 'toggle']);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('提醒未能更新'), findsNothing);
    expect(find.text('已完成（1）'), findsOneWidget);
    await clear(tester);
  });

  testWidgets('today keeps active deadlines in view above overdue backlog', (
    tester,
  ) async {
    size(tester);
    final fake = TodayFake()
      ..local = tasksPayload([
        task('old', due: '2026-08-20'),
        task('older', due: '2026-08-10'),
        task('yesterday', due: '2026-10-21'),
        task('tonight', due: '2026-10-22'),
        task('soon', due: '2026-10-22T01:00:35Z'),
        task('later', due: '2026-10-24'),
      ]);
    var instant = DateTime.utc(2026, 10, 22, 1);
    await tester.pumpWidget(
      host(
        TodayPage(
          service: fake,
          fileActions: platformActions,
          storageRoot: '/synthetic',
          now: () => instant,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('事项soon'), findsOneWidget);
    expect(find.text('事项tonight'), findsOneWidget);
    expect(find.text('事项yesterday'), findsOneWidget);
    expect(find.text('事项older'), findsNothing);
    expect(find.text('另有 3 项未完成'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('事项soon')).dy,
      lessThan(tester.getTopLeft(find.text('事项tonight')).dy),
    );
    instant = instant.add(const Duration(seconds: 35));
    await tester.pump(const Duration(seconds: 35));
    expect(find.textContaining('刚截止'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('事项tonight')).dy,
      lessThan(tester.getTopLeft(find.text('事项soon')).dy),
    );
    expect(fake.taskReads, 1);
    expect(fake.homeworkReads, 1);
    await clear(tester);
  });

  testWidgets('linked pending tasks never read as an empty task list', (
    tester,
  ) async {
    size(tester);
    final section = RefreshSection<TodayTasksSnapshot>()
      ..value = TodayTasksSnapshot(const [
        LocalTaskRecord(
          id: 'a',
          title: '已关联',
          due: '',
          completed: false,
          sourceAssignmentId: 'spoc:a',
        ),
      ], clock);
    addTearDown(section.dispose);
    await tester.pumpWidget(
      host(
        TodayTasksSection(
          section: section,
          now: clock,
          onRetry: () {},
          onOpen: (_) {},
          visibleHomeworkIds: const {'spoc:a'},
        ),
      ),
    );
    expect(find.text('当前没有未完成待办'), findsNothing);
    expect(find.text('1 项未完成'), findsOneWidget);
    expect(find.text('已关联'), findsNothing);
    expect(find.byKey(const Key('today-tasks-linked-note')), findsOneWidget);
  });

  testWidgets('replacing task storage releases a pending source lookup', (
    tester,
  ) async {
    size(tester);
    final local = tasks.TaskFake()
      ..rows.add(tasks.record('linked', source: 'spoc:123'));
    final academic = tasks.TaskFake()..pendingHomework = Completer();
    Widget view(String root) => host(
      TasksPage(
        fileActions: platformActions,
        service: local,
        academicService: academic,
        storageRoot: root,
      ),
    );
    await tester.pumpWidget(view('/old'));
    await tester.pumpAndSettle();
    final source = find.byKey(const Key('task-source-linked'));
    await tester.tap(source);
    await tester.pump();
    await tester.pumpWidget(view('/new'));
    await tester.pumpAndSettle();
    academic.pendingHomework!.complete(emptyHomework);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(tester.widget<CupertinoButton>(source).onPressed, isNotNull);
  });

  testWidgets('editor validates before saving and clears a bad deadline', (
    tester,
  ) async {
    size(tester);
    final drafts = <TaskDraft>[];
    await tester.pumpWidget(
      host(
        TaskEditor(
          title: '待办',
          onSave: (draft) async {
            drafts.add(draft);
            return false;
          },
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('task-due')), '2026-02-30');
    await tester.pump();
    final save = find.byKey(const Key('task-save'));
    expect(tester.widget<CupertinoButton>(save).onPressed, isNull);
    expect(find.textContaining('仅日期'), findsNothing);
    await tasks.press(tester, 'task-clear-due');
    await tasks.press(tester, 'task-save');
    expect(drafts.single.due, '');
    expect(find.textContaining('保存未确认'), findsOneWidget);
    expect(save, findsNothing);
  });
  testWidgets('a deep link opens the right local page without extra reads', (
    tester,
  ) async {
    tasks.phone(tester);
    final local = tasks.TaskFake()
      ..rows.addAll(
        List.generate(
          123,
          (index) => tasks.record('t$index', title: '待办 $index'),
        ),
      );
    await tester.pumpWidget(
      host(
        TasksPage(
          fileActions: platformActions,
          service: local,
          storageRoot: '/synthetic',
          initialTaskId: 't122',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('task-highlight-t122')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text('待办 0'), findsNothing);
    expect(find.text('本页 101–123 · 共 123 项'), findsOneWidget);
    await tasks.press(tester, 'collection-previous-page');
    expect(find.text('待办 50'), findsOneWidget);
    expect(find.text('待办 122'), findsNothing);
    expect(local.calls, ['load']);
  });

  testWidgets('editing the title preserves the exact original instant', (
    tester,
  ) async {
    size(tester);
    const instant = '2026-12-24T16:05:43.987654321Z';
    final drafts = <TaskDraft>[];
    await tester.pumpWidget(
      host(
        TaskEditor(
          title: '事项',
          due: instant,
          isNew: false,
          onSave: (draft) async {
            drafts.add(draft);
            return false;
          },
        ),
      ),
    );
    expect(find.text('2026-12-25 00:05:43'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('task-title')), '新标题');
    await tasks.press(tester, 'task-save');
    expect(drafts.single.title, '新标题');
    expect(drafts.single.due, instant);
  });

  testWidgets(
    'Beijing wall input saves an explicit offset, shortcuts stay date-only',
    (tester) async {
      size(tester);
      final drafts = <TaskDraft>[];
      await tester.pumpWidget(
        host(
          TaskEditor(
            title: '事项',
            onSave: (draft) async {
              drafts.add(draft);
              return false;
            },
          ),
        ),
      );
      await tasks.press(tester, 'task-tomorrow');
      final field = find.byKey(const Key('task-due'));
      expect(
        tester.widget<CupertinoTextField>(field).controller!.text,
        matches(RegExp(r'^\d{4}-\d\d-\d\d$')),
      );
      await tester.enterText(field, '2026-12-25 13:30');
      await tasks.press(tester, 'task-save');
      expect(drafts.single.due, '2026-12-25T13:30:00+08:00');
    },
  );

  testWidgets(
    'returning to Today cannot join a task read from before the edit',
    (tester) async {
      size(tester);
      final fake = TodayFake()..holdTasks = true;
      Widget tab(bool visible) =>
          host(TickerMode(enabled: visible, child: page(fake)));
      await tester.pumpWidget(tab(true));
      await tester.pumpAndSettle();
      await tester.pumpWidget(tab(false));
      fake.holdTasks = false;
      fake.local = tasksPayload([task('new')]);
      await tester.pumpWidget(tab(true));
      await tester.pump();
      fake.taskRequests.single.complete(tasksPayload([task('old')]));
      await tester.pumpAndSettle();
      expect(find.text('事项new'), findsOneWidget);
      expect(find.text('事项old'), findsNothing);
      expect(fake.taskReads, 2);
      expect(fake.courseReads, 1);
      await clear(tester);
    },
  );
}
