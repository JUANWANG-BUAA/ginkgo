import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService, viewport;

class _SchoolService extends WorkspaceService {
  @override
  bool get isDemo => false;
}

final _sidebar = find.byKey(const Key('desktop-sidebar'));
final _collapse = find.byKey(const Key('desktop-sidebar-collapse'));
final _expand = find.byKey(const Key('desktop-sidebar-expand'));

Future<void> _open(WidgetTester tester) async {
  viewport(tester, const Size(1280, 800));
  await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(mockLocalTaskSupportDirectory);
  final desktop = TargetPlatformVariant(<TargetPlatform>{
    TargetPlatform.macOS,
    TargetPlatform.windows,
  });

  testWidgets(
    'sidebar slides out with its contents, blocks taps and remembers scroll',
    (tester) async {
      await _open(tester);
      final list = find
          .descendant(of: _sidebar, matching: find.byType(Scrollable))
          .first;
      final start = tester.getTopLeft(_sidebar);
      final heading = find.byKey(const Key('desktop-page-heading'));
      final headerTop = tester.getTopLeft(heading).dy;
      await tester.drag(list, const Offset(0, -350));
      await tester.pumpAndSettle();
      double offset() => tester.state<ScrollableState>(list).position.pixels;
      final saved = offset();
      expect(saved, greaterThan(0));
      await tester.tap(_collapse);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));
      expect(_sidebar, findsOneWidget);
      expect(tester.getTopLeft(heading).dy, headerTop);
      final x = tester.getTopLeft(_sidebar).dx;
      expect(x, greaterThan(-tester.getSize(_sidebar).width));
      expect(x, lessThan(start.dx));
      expect(_collapse.hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      expect(_sidebar, findsNothing);
      expect(tester.getTopLeft(heading).dy, headerTop);
      await tester.tap(_expand);
      await tester.pumpAndSettle();
      expect(offset(), closeTo(saved, 1));
      expect(tester.takeException(), isNull);
    },
    variant: desktop,
  );

  testWidgets(
    'visited desktop navigators are reused across tab changes and animation frames',
    (tester) async {
      await _open(tester);
      final shell = tester.state<WorkspaceShellState>(
        find.byType(WorkspaceShell),
      );
      final root = find.byKey(
        const Key('desktop-destination-today'),
        skipOffstage: false,
      );
      final original = tester.widget<CupertinoTabView>(root);
      shell.select('settings');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget(root), same(original));
      shell.select('today');
      await tester.pumpAndSettle();
      await tester.tap(_collapse);
      for (var frame = 0; frame < 15; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.widget(root), same(original));
      }
      await tester.pumpAndSettle();
      final second = WorkspaceService();
      await tester.pumpWidget(GinkgoApp(service: second, accountName: '李文'));
      await tester.pumpAndSettle();
      final page = tester.widget<TodayPage>(find.byType(TodayPage));
      expect(page.service, same(second));
      expect(page.accountName, '李文');
      expect(tester.takeException(), isNull);
    },
    variant: desktop,
  );

  testWidgets('external selection reveals even an unmounted sidebar row', (
    tester,
  ) async {
    await _open(tester);
    final shell = tester.state<WorkspaceShellState>(
      find.byType(WorkspaceShell),
    );
    final last = find.byKey(const Key('desktop-sidebar-shuttle'));
    expect(last, findsNothing);
    shell.select('shuttle');
    await tester.pumpAndSettle();
    expect(last.hitTestable(), findsOneWidget);
    shell.select('today');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('desktop-sidebar-today')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets('offline shell never claims a live connection', (tester) async {
    viewport(tester, const Size(1280, 800));
    await tester.pumpWidget(
      GinkgoApp(
        service: _SchoolService(),
        accountName: '李文',
        offlineState: WorkspaceOfflineState.offline,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: _sidebar, matching: find.text('已连接')),
      findsNothing,
    );
    expect(
      find.descendant(of: _sidebar, matching: find.textContaining('离线')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets(
    'reduced motion changes sidebar immediately, including keyboard toggle',
    (tester) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _open(tester);
      await tester.tap(_collapse);
      await tester.pump();
      expect(_sidebar, findsNothing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.backslash);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(_sidebar, findsOneWidget);
      expect(tester.getTopLeft(_sidebar).dx, 0);
      expect(tester.takeException(), isNull);
    },
    variant: desktop,
  );
  testWidgets('a change behind a closed sidebar is revealed on reopening', (
    tester,
  ) async {
    await _open(tester);
    final shell = tester.state<WorkspaceShellState>(
      find.byType(WorkspaceShell),
    );
    await tester.tap(_collapse);
    await tester.pumpAndSettle();
    shell.select('shuttle');
    await tester.pumpAndSettle();
    expect(_sidebar, findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.backslash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('desktop-sidebar-shuttle')).hitTestable(),
      findsOneWidget,
    );
  }, variant: desktop);

  testWidgets(
    'the entering pane follows navigation direction and interrupted changes settle',
    (tester) async {
      await _open(tester);
      final shell = tester.state<WorkspaceShellState>(
        find.byType(WorkspaceShell),
      );
      double top(String id) =>
          tester.getTopLeft(find.byKey(Key('desktop-destination-$id'))).dy;
      final base = top('today');
      shell.select('settings');
      await tester.pump();
      expect(top('settings'), greaterThan(base));
      await tester.pump(const Duration(milliseconds: 48));
      shell.select('today');
      await tester.pump();
      expect(top('today'), lessThan(base));
      await tester.pumpAndSettle();
      expect(top('today'), base);
      expect(
        find.byKey(const Key('desktop-destination-settings')),
        findsNothing,
      );
    },
    variant: desktop,
  );

  testWidgets('a new account replaces the visited stack and sidebar state', (
    tester,
  ) async {
    viewport(tester, const Size(1280, 800));
    final first = _SchoolService();
    final second = _SchoolService();
    await tester.pumpWidget(GinkgoApp(service: first, accountId: 'sy2501001'));
    await tester.pumpAndSettle();
    final shell = tester.state<WorkspaceShellState>(
      find.byType(WorkspaceShell),
    );
    shell.select('settings');
    await tester.pumpAndSettle();
    await tester.tap(_collapse);
    await tester.pumpAndSettle();
    await tester.pumpWidget(GinkgoApp(service: second, accountId: 'sy2501002'));
    await tester.pumpAndSettle();
    expect(_sidebar, findsOneWidget);
    expect(
      find.byKey(
        const Key('desktop-destination-settings'),
        skipOffstage: false,
      ),
      findsNothing,
    );
    final page = tester.widget<TodayPage>(find.byType(TodayPage));
    expect(page.service, same(second));
    expect(page.accountId, 'sy2501002');
    expect(tester.takeException(), isNull);
  }, variant: desktop);
}
