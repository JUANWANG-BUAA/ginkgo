import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/today/today_course_focus.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService, viewport;

Finder _key(String name) => find.byKey(Key(name));
Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey mod,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(mod);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(mod);
  await tester.pumpAndSettle();
}

Future<WorkspaceShellState> _open(WidgetTester tester) async {
  viewport(tester, const Size(1280, 800));
  await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
  await tester.pumpAndSettle();
  return tester.state<WorkspaceShellState>(find.byType(WorkspaceShell));
}

void main() {
  setUp(mockLocalTaskSupportDirectory);
  final desktop = TargetPlatformVariant({
    TargetPlatform.macOS,
    TargetPlatform.windows,
  });

  testWidgets(
    'history follows external selection, mouse and keyboard and drops a forward branch',
    (tester) async {
      final shell = await _open(tester);
      final back = _key('desktop-history-back');
      final forward = _key('desktop-history-forward');
      expect(tester.widget<CupertinoButton>(back).onPressed, isNull);
      for (final id in ['settings', 'homework']) {
        shell.select(id);
        await tester.pumpAndSettle();
      }
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(shell.selectedId, 'settings');
      await _chord(
        tester,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.arrowLeft,
      );
      expect(shell.selectedId, 'today');
      await _chord(
        tester,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.bracketRight,
      );
      expect(shell.selectedId, 'settings');
      final mouse = await tester.startGesture(
        const Offset(140, 200),
        kind: PointerDeviceKind.mouse,
        buttons: kForwardMouseButton,
      );
      await mouse.up();
      await tester.pumpAndSettle();
      expect(shell.selectedId, 'homework');
      await tester.tap(back);
      await tester.pumpAndSettle();
      shell.select('today');
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoButton>(forward).onPressed, isNull);
      await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoButton>(back).onPressed, isNull);
    },
    variant: desktop,
  );

  testWidgets('palette visits are unique and multi-word filters reset paging', (
    tester,
  ) async {
    final shell = await _open(tester);
    for (final id in ['settings', 'today', 'settings', 'homework']) {
      shell.select(id);
      await tester.pumpAndSettle();
    }
    await tester.tap(_key('desktop-sidebar-command-trigger'));
    await tester.pumpAndSettle();
    final field = _key('desktop-command-palette-input');
    expect(find.text('最近访问'), findsNWidgets(2));
    expect(
      tester.getTopLeft(_key('command-palette-settings')).dy,
      lessThan(tester.getTopLeft(_key('command-palette-today')).dy),
    );
    final original = tester.getTopLeft(field);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 / '), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 / '), findsOneWidget);
    await tester.enterText(field, '  学业   学校作业  ');
    await tester.pumpAndSettle();
    expect(_key('command-palette-homework'), findsOneWidget);
    expect(find.text('最近访问'), findsNothing);
    expect(tester.getTopLeft(field), original);
    await tester.enterText(field, '教务');
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(_key('command-palette-academic')).dy,
      lessThan(tester.getTopLeft(_key('command-palette-graduate')).dy),
    );
    await tester.tap(_key('desktop-palette-close'));
    await tester.pumpAndSettle();
    expect(shell.selectedId, 'homework');
  }, variant: desktop);

  testWidgets(
    'resizing clamps the detail, supports keys and double click, and preserves state',
    (tester) async {
      viewport(tester, const Size(1100, 670));
      await tester.pumpWidget(
        const CupertinoApp(
          home: DesktopSplitPane(
            master: SizedBox(key: Key('master')),
            detail: SizedBox(key: Key('detail')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final handle = _key('desktop-split-resize');
      double width() => tester.getSize(_key('master')).width;
      final original = width();
      final element = tester.element(_key('detail'));
      await tester.drag(
        handle,
        const Offset(160, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(width(), greaterThan(original));
      final expanded = width();
      tester.view.physicalSize = const Size(840, 670);
      await tester.pumpAndSettle();
      expect(tester.getSize(_key('detail')).width, greaterThanOrEqualTo(420));
      tester.view.physicalSize = const Size(1100, 670);
      await tester.pumpAndSettle();
      expect(width(), expanded);
      Focus.of(tester.element(handle)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(width(), lessThan(expanded));
      await tester.tap(handle);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(handle);
      await tester.pumpAndSettle();
      expect(width(), original);
      expect(tester.element(_key('detail')), same(element));
    },
    variant: desktop,
  );

  testWidgets(
    'course timeline uses elapsed time and hides on stale or future data',
    (tester) async {
      viewport(tester, const Size(920, 640));
      const data = TodayResponse(
        date: '2026-10-22',
        courses: [TodayCourse(name: '合成课程', time: '08:00-10:00', place: '主楼')],
      );
      Future<void> draw(int hour, {bool stale = false}) async {
        await tester.pumpWidget(
          CupertinoApp(
            home: Center(
              child: TodayCourseFocus(
                data: data,
                stale: stale,
                now: DateTime.utc(2026, 10, 22, hour),
                onOpen: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final bar = _key('desktop-course-progress');
      await draw(9);
      expect(tester.widget<FractionallySizedBox>(bar).widthFactor, .5);
      final fill = find.descendant(of: bar, matching: find.byType(ColoredBox));
      expect(
        tester.getSize(fill).width,
        closeTo(tester.getSize(bar).width / 2, .01),
      );
      await draw(9, stale: true);
      expect(bar, findsNothing);
      expect(find.textContaining('上次课表'), findsOneWidget);
      await draw(7);
      expect(bar, findsNothing);
      expect(find.textContaining('下一节课'), findsOneWidget);
    },
    variant: desktop,
  );

  testWidgets(
    'text input and a modal keep navigation keys inside their context',
    (tester) async {
      final shell = await _open(tester);
      shell.select('homework');
      await tester.pumpAndSettle();
      final search = find.byType(EditableText).first;
      await tester.enterText(search, '操作系统');
      await tester.pumpAndSettle();
      await _chord(
        tester,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.arrowLeft,
      );
      expect(shell.selectedId, 'homework');
      expect(tester.widget<EditableText>(search).controller.text, '操作系统');
      await tester.tap(_key('desktop-sidebar-command-trigger'));
      await tester.pumpAndSettle();
      await _chord(
        tester,
        LogicalKeyboardKey.metaLeft,
        LogicalKeyboardKey.bracketLeft,
      );
      expect(shell.selectedId, 'homework');
      expect(_key('desktop-command-palette-input'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_key('desktop-command-palette-input'), findsNothing);
    },
    variant: desktop,
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'detail transition disposes replaced content immediately, reduced=$reduced',
      (tester) async {
        viewport(tester, const Size(1080, 700));
        Future<void> show(String id) => tester.pumpWidget(
          CupertinoApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(1080, 700),
                disableAnimations: reduced,
              ),
              child: DesktopSplitPane(
                master: const SizedBox(key: Key('list')),
                detail: SizedBox(key: Key(id)),
                onEscape: () {},
              ),
            ),
          ),
        );
        await show('first');
        await tester.pumpAndSettle();
        final left = tester.getTopLeft(_key('first'));
        await show('second');
        await tester.pump(const Duration(milliseconds: 40));
        expect(_key('first'), findsNothing);
        final position = tester.getTopLeft(_key('second'));
        if (reduced) {
          expect(position, left);
        } else {
          expect(position.dx, greaterThan(left.dx));
        }
        await show('third');
        expect(_key('second'), findsNothing);
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(_key('third')), left);
      },
      variant: desktop,
    );
  }
}
