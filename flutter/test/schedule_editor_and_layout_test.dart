import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/homework/homework_visuals.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_export_and_custom_sheets.dart';
import 'package:ginkgo_mirror/features/today/today_course_focus.dart';
import 'package:ginkgo_mirror/main.dart';

import 'workspace_navigation_test.dart' show WorkspaceService;

class _School extends WorkspaceService {
  @override
  bool get isDemo => false;
}

class _DelayedStore extends MemoryLocalFeatureStore {
  final result = Completer<String?>();
  @override
  Future<String?> read(String account, String namespace) => result.future;
}

const _owner = 'sy2501001';
const _course = CustomScheduleCourse(
  id: '${kCustomCourseIdPrefix}synthetic',
  name: '实验室组会',
  day: 3,
  startSection: 1,
  endSection: 2,
  startWeek: 1,
  endWeek: 3,
);
Finder _key(String key) => find.byKey(Key(key));

Widget _schedule(LocalFeatureStore store, {double width = 390}) => ginkgoApp(
  home: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: width,
      child: SchedulePage(
        service: _School(),
        accountId: _owner,
        fileActions: PlatformActions(
          localFeatureStore: store,
          learningFileSaver: (_, _) async => null,
        ),
      ),
    ),
  ),
);

Future<void> _editor(
  WidgetTester t,
  Future<void> Function(CustomCourseEditorOutcome) commit,
) async {
  await t.pumpWidget(
    ginkgoApp(
      home: Builder(
        builder: (context) => CupertinoButton(
          onPressed: () => showCustomCourseEditorSheet(
            context,
            initialWeek: 2,
            termId: '  ',
            commit: commit,
          ),
          child: const Text('新增'),
        ),
      ),
    ),
  );
  await t.tap(find.text('新增'));
  await t.pumpAndSettle();
  await t.enterText(_key('custom-course-name'), '组会');
  await t.ensureVisible(_key('custom-course-save'));
  await t.pumpAndSettle();
}

void main() {
  test('malformed strings fail closed and blank terms remain visible', () {
    for (final field in ['id', 'name', 'place', 'teacher', 'termId']) {
      expect(
        CustomScheduleCourse.fromJson({..._course.toJson(), field: 3}),
        isNull,
        reason: field,
      );
    }
    final blank = CustomScheduleCourse.fromJson({
      ..._course.toJson(),
      'termId': '  ',
    });
    expect(blank, isNotNull);
    expect(blank!.termId, isNull);
    expect(mergeWithCustomCourses([], [blank], 2, termId: 'T'), hasLength(1));
    final padded = CustomScheduleCourse.fromJson({
      ..._course.toJson(),
      'termId': ' T ',
    })!;
    expect(padded.termId, 'T');
    expect(
      mergeWithCustomCourses([], [padded], 2, termId: ' T '),
      hasLength(1),
    );
  });

  testWidgets('toolbar uses pane constraints on a wide display', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1024, 800);
    addTearDown(t.view.reset);
    double y(String id) => t.getCenter(_key('schedule-$id')).dy;
    await t.pumpWidget(_schedule(MemoryLocalFeatureStore(), width: 360));
    await t.pumpAndSettle();
    expect(y('current-week'), closeTo(y('term-picker'), 1));
    await t.pumpWidget(_schedule(MemoryLocalFeatureStore(), width: 300));
    await t.pumpAndSettle();
    expect(y('add-custom'), greaterThan(y('week-picker')));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'double entry during delayed restore opens one editor and releases on dismissal',
    (t) async {
      final store = _DelayedStore();
      await t.pumpWidget(_schedule(store));
      await t.pumpAndSettle();
      final add = _key('schedule-add-custom');
      await t.tap(add);
      await t.tap(add);
      store.result.complete(null);
      await t.pumpAndSettle();
      expect(_key('custom-course-name'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(_key('custom-course-name'), findsNothing);
      await t.tap(add);
      await t.pumpAndSettle();
      expect(_key('custom-course-name'), findsOneWidget);
    },
  );

  testWidgets(
    'restored file clears prior read error even after cancelling edit',
    (t) async {
      final store = MemoryLocalFeatureStore();
      await store.write(_owner, kCustomScheduleNamespace, 'broken');
      await t.pumpWidget(_schedule(store));
      await t.pumpAndSettle();
      await t.tap(_key('schedule-add-custom'));
      await t.pumpAndSettle();
      expect(find.textContaining('已暂停修改'), findsOneWidget);
      await store.write(
        _owner,
        kCustomScheduleNamespace,
        CustomScheduleCourse.encodeList([]),
      );
      await t.tap(_key('schedule-add-custom'));
      await t.pumpAndSettle();
      expect(_key('custom-course-name'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.textContaining('已暂停修改'), findsNothing);
    },
  );

  for (final save in [false, true]) {
    testWidgets(
      'controllers survive changing keyboard insets during pop, save=$save',
      (t) async {
        addTearDown(t.view.reset);
        CustomScheduleCourse? saved;
        await _editor(t, (change) async {
          saved = change.saved;
        });
        final field = t.widget<CupertinoTextField>(_key('custom-course-name'));
        final controller = field.controller!;
        if (save) {
          await t.tap(_key('custom-course-save'));
        } else {
          await t.binding.handlePopRoute();
        }
        await t.pump();
        expect(_key('custom-course-name'), findsOneWidget);
        void listener() {}
        controller.addListener(listener);
        controller.removeListener(listener);
        t.view.viewInsets = const FakeViewPadding(bottom: 80);
        await t.pump(const Duration(milliseconds: 30));
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(_key('custom-course-name'), findsNothing);
        expect(() => controller.addListener(listener), throwsFlutterError);
        if (save) {
          expect(saved!.termId, isNull);
        }
      },
    );
  }

  testWidgets('blocked swipe springs back without repeating local write', (
    t,
  ) async {
    final pending = Completer<void>();
    var attempts = 0;
    await _editor(t, (_) {
      attempts++;
      return pending.future;
    });
    await t.tap(_key('custom-course-save'));
    await t.pump();
    final title = find.text('新增本机自建课程');
    final origin = t.getCenter(title);
    final drag = await t.startGesture(origin);
    await drag.moveBy(const Offset(0, 30));
    await drag.moveBy(const Offset(0, 130));
    await t.pump();
    expect(t.getCenter(title).dy, greaterThan(origin.dy + 96));
    await drag.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(t.getCenter(title).dy, closeTo(origin.dy, 1));
    pending.complete();
    await t.pumpAndSettle();
    expect(attempts, 1);
    expect(title, findsNothing);
  });

  testWidgets('the final fraction of a minute always rounds up', (t) async {
    for (final hour in [8, 9]) {
      await t.pumpWidget(
        ginkgoApp(
          home: TodayCourseFocus(
            data: const TodayResponse(
              date: '2026-09-08',
              courses: [TodayCourse(name: '矩阵理论', time: '08:00–09:00')],
            ),
            now: DateTime.utc(
              2026,
              9,
              8,
              hour,
            ).subtract(const Duration(microseconds: 1)),
          ),
        ),
      );
      expect(find.textContaining('1 分钟后'), findsOneWidget);
    }
  });

  testWidgets('homework submission rate remains visible on narrow layouts', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ginkgoApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: const Center(
              child: HomeworkTelemetryCard(
                pending: 1,
                submitted: 3,
                overdue: 0,
                unknown: 0,
                overduePending: 0,
                termCode: 'T',
                demo: true,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('75%'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
