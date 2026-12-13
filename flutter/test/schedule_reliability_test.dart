import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_export_and_custom_sheets.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

import 'mirror_widget_test.dart'
    show homeworkFixture, mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService;

const _owner = 'sy2501001';

ScheduleResponse _week(String place, {String term = 'T', int week = 5}) =>
    ScheduleResponse(
      terms: [ScheduleTerm(id: term, name: term, selected: true)],
      weeks: const [],
      termId: term,
      weekNumber: week,
      courses: [
        if (place.isNotEmpty)
          ScheduleCourse(
            id: 'c',
            name: '数值分析',
            day: 1,
            startSection: 1,
            endSection: 2,
            place: place,
          ),
      ],
      exams: const [],
    );

class _Delayed extends WorkspaceService {
  @override
  bool get isDemo => false;
  final pending = Completer<HomeworkResponse>();
  int reads = 0;
  int checkInReads = 0;
  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) {
    checkInReads++;
    return super.checkin(forceRefresh: forceRefresh);
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) =>
      pending.future;
  @override
  Future<TodayResponse> today({bool forceRefresh = false}) async {
    reads++;
    return TodayResponse(
      date: reads == 1 ? '2026-10-19' : '2026-10-20',
      courses: const [],
    );
  }
}

class _Storage extends MemoryLocalFeatureStore {
  bool fail = true;
  int attempts = 0;
  @override
  Future<void> write(String account, String namespace, String content) async {
    attempts++;
    if (fail) throw const FileSystemException('synthetic failure');
    await super.write(account, namespace, content);
  }
}

void main() {
  test('same-week refresh, eviction and deletion keep default and explicit reads consistent', () async {
    final dir = await Directory.systemTemp.createTemp('schedule-week-');
    addTearDown(() => dir.delete(recursive: true));
    OfflineCacheStore open() =>
        OfflineCacheStore(supportDirectory: () async => dir);
    final cache = open();
    await cache.saveSchedule(_owner, _week('A101'));
    await cache.saveSchedule(
      _owner,
      _week('B205'),
      requestedTermId: 'T',
      requestedWeek: 5,
    );
    expect((await open().readSchedule(_owner))!.courses.single.place, 'B205');
    for (var i = 6; i < 12; i++) {
      await cache.saveSchedule(
        _owner,
        _week('C', week: i),
        requestedTermId: 'T',
        requestedWeek: i,
      );
    }
    expect(
      (await open().readSchedule(
        _owner,
        termId: 'T',
        week: 5,
      ))!.courses.single.place,
      'B205',
    );
    await cache.saveSchedule(
      _owner,
      _week('D', term: 'U'),
      requestedTermId: 'U',
      requestedWeek: 5,
    );
    expect((await open().readSchedule(_owner, week: 5))!.termId, 'T');
    await cache.saveSchedule(
      _owner,
      _week(''),
      requestedTermId: 'T',
      requestedWeek: 5,
    );
    expect((await open().readSchedule(_owner))!.courses, isEmpty);
    expect(
      (await open().readSchedule(
        _owner,
        termId: 'U',
        week: 5,
      ))!.courses.single.place,
      'D',
    );
  });

  test(
    'a legacy duplicate default must not override its updated week',
    () async {
      final dir = await Directory.systemTemp.createTemp('schedule-legacy-');
      addTearDown(() => dir.delete(recursive: true));
      OfflineCacheStore open() =>
          OfflineCacheStore(supportDirectory: () async => dir);
      await open().saveSchedule(_owner, _week('B205'));
      final file = dir.listSync(recursive: true).whereType<File>().single;
      final root =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      root['scheduleDefaultKey'] = '  ';
      final old = jsonDecode(jsonEncode(root['scheduleWeeks']['T:5']));
      old['courses'][0]['place'] = 'A101';
      root['scheduleDefault'] = old;
      root['scheduleWeeks']['  '] = old;
      await file.writeAsString(jsonEncode(root));
      expect((await open().readSchedule(_owner))!.courses.single.place, 'B205');
    },
  );

  test('new courses are term-specific and legacy entries remain available', () {
    const old = CustomScheduleCourse(
      id: '${kCustomCourseIdPrefix}old',
      name: '旧课',
      day: 2,
      startSection: 1,
      endSection: 2,
      startWeek: 1,
      endWeek: 3,
    );
    final current = CustomScheduleCourse.fromJson({
      ...old.toJson(),
      'id': '${kCustomCourseIdPrefix}new',
      'termId': 'T',
    })!;
    final decoded = CustomScheduleCourse.tryDecodeList(
      CustomScheduleCourse.encodeList([old, current]),
    )!;
    expect(mergeWithCustomCourses([], decoded, 2, termId: 'T'), hasLength(2));
    expect(
      mergeWithCustomCourses([], decoded, 2, termId: 'U').single.id,
      old.id,
    );
    expect(mergeWithCustomCourses([], decoded, 4, termId: 'T'), isEmpty);
    expect(
      CustomScheduleCourse.tryDecodeList(
        CustomScheduleCourse.encodeList([old, old]),
      ),
      isNull,
    );
  });

  testWidgets('unreadable custom courses are protected against replacement', (
    t,
  ) async {
    final store = _Storage()..fail = false;
    await store.write(_owner, kCustomScheduleNamespace, '{broken');
    await t.pumpWidget(
      ginkgoApp(
        home: SchedulePage(
          accountId: _owner,
          service: _Delayed(),
          fileActions: PlatformActions(localFeatureStore: store),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('schedule-add-custom')));
    await t.pumpAndSettle();
    expect(find.textContaining('已暂停修改'), findsOneWidget);
    expect(find.byKey(const Key('custom-course-save')), findsNothing);
    expect(await store.read(_owner, kCustomScheduleNamespace), '{broken');
  });

  testWidgets(
    'foreground midnight refreshes once, ordinary minutes do not poll',
    (t) async {
      mockLocalTaskSupportDirectory();
      final service = _Delayed()..pending.complete(homeworkFixture);
      var now = DateTime.utc(2026, 10, 19, 15, 58);
      await t.pumpWidget(
        ginkgoApp(
          home: TodayPage(
            service: service,
            fileActions: const PlatformActions(),
            now: () => now,
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final expected in [1, 2, 2]) {
        now = now.add(const Duration(minutes: 1));
        await t.pump(const Duration(minutes: 1));
        await t.pumpAndSettle();
        expect(service.reads, expected);
        expect(service.checkInReads, 0);
      }
    },
  );

  testWidgets(
    'hidden Today defers midnight work until visible and keeps the current week',
    (t) async {
      mockLocalTaskSupportDirectory();
      final service = _Delayed()..pending.complete(homeworkFixture);
      var now = DateTime.utc(2026, 10, 19, 15, 58);
      Widget page(bool active) => ginkgoApp(
        home: TickerMode(
          enabled: active,
          child: TodayPage(
            service: service,
            fileActions: const PlatformActions(),
            now: () => now,
          ),
        ),
      );
      await t.pumpWidget(page(true));
      await t.pumpAndSettle();
      expect(find.textContaining('第 2 周'), findsWidgets);
      await t.pumpWidget(page(false));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(hours: 2));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump(const Duration(minutes: 3));
      expect(service.reads, 1);
      await t.pumpWidget(page(true));
      await t.pumpAndSettle();
      expect(service.reads, 2);
      expect(find.textContaining('第 2 周'), findsWidgets);
      expect(service.checkInReads, 0);
    },
  );

  testWidgets('slow homework cannot block a new day', (t) async {
    mockLocalTaskSupportDirectory();
    final service = _Delayed();
    var now = DateTime.utc(2026, 10, 19, 15, 58);
    await t.pumpWidget(
      ginkgoApp(
        home: TodayPage(
          service: service,
          fileActions: const PlatformActions(),
          now: () => now,
        ),
      ),
    );
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(const Duration(hours: 8));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(service.reads, 2);
    service.pending.complete(homeworkFixture);
    await t.pumpAndSettle();
    expect(service.reads, 2);
  });

  testWidgets('360 wide toolbar stays in two rows with all actions enabled', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 800);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ginkgoApp(
        home: SchedulePage(
          accountId: _owner,
          service: _Delayed(),
          fileActions: PlatformActions(
            localFeatureStore: _Storage(),
            learningFileSaver: (_, _) async => null,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    double y(String key) => t.getCenter(find.byKey(Key('schedule-$key'))).dy;
    expect(y('week-picker'), closeTo(y('export-ics'), 1));
    expect(y('term-picker'), closeTo(y('current-week'), 1));
    expect(y('add-custom'), closeTo(y('refresh-button'), 1));
  });

  testWidgets(
    'failed local save keeps draft, retries locally, and shows success only after commit',
    (t) async {
      final store = _Storage();
      final service = _Delayed();
      await t.pumpWidget(
        ginkgoApp(
          home: SchedulePage(
            accountId: _owner,
            service: service,
            fileActions: PlatformActions(localFeatureStore: store),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('schedule-add-custom')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('custom-course-name')), '控制组会');
      Future<void> save() async {
        final button = find.byKey(const Key('custom-course-save'));
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await t.tap(button);
        await t.pumpAndSettle();
      }

      await save();
      expect(store.attempts, 1);
      expect(find.text('已保存本机自建课程'), findsNothing);
      expect(find.text('控制组会'), findsOneWidget);
      expect(find.textContaining('保存失败'), findsOneWidget);
      store.fail = false;
      await save();
      expect(store.attempts, 2);
      expect(service.scheduleReads, 1);
      expect(find.text('已保存本机自建课程'), findsOneWidget);
      expect(find.text('重试'), findsNothing);
      final courses = CustomScheduleCourse.decodeList(
        await store.read(_owner, kCustomScheduleNamespace),
      );
      expect(courses.single.name, '控制组会');
    },
  );

  testWidgets('delete failure keeps the editor open for retry', (t) async {
    const course = CustomScheduleCourse(
      id: '${kCustomCourseIdPrefix}1',
      name: '例会',
      day: 2,
      startSection: 1,
      endSection: 2,
      startWeek: 1,
      endWeek: 3,
    );
    var attempts = 0;
    String? deleted;
    await t.pumpWidget(
      ginkgoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () => showCustomCourseEditorSheet(
              context,
              initialWeek: 2,
              termId: 'T',
              existing: course,
              commit: (change) async {
                if (++attempts == 1) {
                  throw const FileSystemException('synthetic');
                }
                deleted = change.deletedId;
              },
            ),
            child: const Text('编辑'),
          ),
        ),
      ),
    );
    await t.tap(find.text('编辑'));
    await t.pumpAndSettle();
    final button = find.byKey(const Key('custom-course-delete'));
    Future<void> remove() async {
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
    }

    await remove();
    expect(deleted, isNull);
    expect(find.textContaining('删除失败'), findsOneWidget);
    await remove();
    expect(deleted, course.id);
    expect(button, findsNothing);
  });

  testWidgets('compact phone tabs have labeled, reachable controls', (t) async {
    mockLocalTaskSupportDirectory();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    await t.pumpWidget(GinkgoApp(service: WorkspaceService()));
    for (final name in ['今天', '课表', '作业', '图书馆', '更多']) {
      if (name != '今天') {
        await t.tap(
          find.descendant(
            of: find.byType(CupertinoTabBar),
            matching: find.text(name),
          ),
        );
      }
      await t.pumpAndSettle();
      await expectLater(
        t,
        meetsGuideline(androidTapTargetGuideline),
        reason: name,
      );
      await expectLater(
        t,
        meetsGuideline(labeledTapTargetGuideline),
        reason: name,
      );
    }
  });

  for (final tab in ['schedule', 'homework']) {
    testWidgets(
      'offline restore on $tab exposes reconnect without switching tabs',
      (t) async {
        mockLocalTaskSupportDirectory();
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final prefs = AppPreferences(writer: (_) async {})..lastMobileTab = tab;
        addTearDown(prefs.dispose);
        int retries = 0;
        await t.pumpWidget(
          GinkgoApp(
            service: WorkspaceService(),
            preferences: prefs,
            offlineState: WorkspaceOfflineState.offline,
            offlineMessage: '登录已过期，当前显示离线缓存',
            onRetryRestore: () async {
              retries++;
            },
          ),
        );
        await t.pumpAndSettle();
        expect(find.textContaining('离线缓存'), findsOneWidget);
        await t.tap(find.text('重试连接'));
        expect(retries, 1);
      },
    );
  }
}
