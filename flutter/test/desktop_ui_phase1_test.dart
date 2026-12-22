import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/settings/preferences_pages.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'session_widget_test.dart' show FakeService, signedIn, signedOut;
import 'workspace_navigation_test.dart' show WorkspaceService;

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(mockLocalTaskSupportDirectory);

  testWidgets(
    'desktop sidebar mounts rows on demand and retains the current item during collapse',
    (tester) async {
      _setViewport(tester, const Size(1280, 720));
      await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
      await tester.pumpAndSettle();
      final sidebar = find.byKey(const Key('desktop-sidebar'));
      final today = find.byKey(const Key('desktop-sidebar-today'));
      final tasks = find.byKey(const Key('desktop-sidebar-tasks'));
      final drive = find.byKey(const Key('desktop-sidebar-bhpan'));
      final toggle = find.byKey(const Key('desktop-sidebar-section-workbench'));
      expect(tasks, findsOneWidget);
      expect(drive, findsNothing);
      await tester.tap(toggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(today.hitTestable(), findsOneWidget);
      expect(tasks.hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      expect(today, findsOneWidget);
      expect(tasks, findsNothing);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tasks, findsOneWidget);
      await tester.scrollUntilVisible(
        drive,
        200,
        scrollable: find
            .descendant(of: sidebar, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(drive.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'GinkgoBrandBadge renders in DesktopWorkspaceSidebar and AboutPage',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));

      await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('desktop-sidebar')),
          matching: find.byType(GinkgoBrandBadge),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(ginkgoApp(home: const AboutPage()));
      await tester.pumpAndSettle();
      expect(find.byType(GinkgoBrandBadge), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('choose and chooseWheel open desktop picker dialog on macOS', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 800));

    String? shortPicked = 'initial';
    String? longPicked;

    await tester.pumpWidget(
      ginkgoApp(
        home: CupertinoPageScaffold(
          child: Center(
            child: Builder(
              builder: (context) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CupertinoButton(
                    key: const Key('open-short-picker'),
                    onPressed: () async {
                      shortPicked = await choose<String>(
                        context,
                        '选择学期',
                        const ['2026秋', '2026春', '2025秋'],
                        (v) => v,
                        selected: '2026秋',
                      );
                    },
                    child: const Text('短列表'),
                  ),
                  CupertinoButton(
                    key: const Key('open-long-picker'),
                    onPressed: () async {
                      longPicked = await chooseWheel<String>(
                        context,
                        '选择教学周',
                        [for (var i = 1; i <= 14; i++) '第 $i 周'],
                        (v) => v,
                        selected: '第 1 周',
                      );
                    },
                    child: const Text('长列表'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-short-picker')));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsNothing);
    expect(find.byKey(const Key('desktop-picker-close')), findsOneWidget);
    expect(find.byKey(const Key('desktop-picker-search')), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('desktop-picker-close')), findsNothing);
    expect(shortPicked, isNull);

    await tester.tap(find.byKey(const Key('open-long-picker')));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNothing);
    final search = find.byKey(const Key('desktop-picker-search'));
    expect(search, findsOneWidget);

    await tester.enterText(search, '第 12 周');
    await tester.pumpAndSettle();
    final matchRow = find.widgetWithText(CupertinoButton, '第 12 周');
    expect(matchRow, findsOneWidget);
    expect(find.widgetWithText(CupertinoButton, '第 1 周'), findsNothing);

    await tester.tap(matchRow);
    await tester.pumpAndSettle();
    expect(longPicked, '第 12 周');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
    'DesktopWorkspaceShell supports command palette, sidebar toggle, and Esc back',
    (tester) async {
      _setViewport(tester, const Size(1280, 800));

      await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
      await tester.pumpAndSettle();

      // Open command palette via sidebar trigger, dismiss with Esc.
      await tester.tap(
        find.byKey(const Key('desktop-sidebar-command-trigger')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('desktop-command-palette-input')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('desktop-command-palette-input')),
        findsNothing,
      );

      // Open command palette via Cmd+K and navigate to settings.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      final paletteInput = find.byKey(
        const Key('desktop-command-palette-input'),
      );
      expect(paletteInput, findsOneWidget);
      await tester.enterText(paletteInput, '设置');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('command-palette-settings')));
      await tester.pumpAndSettle();
      expect(find.text('显示与阅读'), findsOneWidget);

      // Collapse and expand sidebar.
      await tester.tap(find.byKey(const Key('desktop-sidebar-collapse')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('desktop-sidebar')), findsNothing);
      expect(find.byKey(const Key('desktop-sidebar-expand')), findsOneWidget);

      await tester.tap(find.byKey(const Key('desktop-sidebar-expand')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('desktop-sidebar')), findsOneWidget);

      // Push detail route under Homework and pop it with Escape.
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('desktop-sidebar')),
          matching: find.text('学校作业'),
        ),
      );
      await tester.pumpAndSettle();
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

  testWidgets('LoginPage fits offline demo button above 720px on desktop', (
    tester,
  ) async {
    _setViewport(tester, const Size(1280, 720));

    await tester.pumpWidget(
      ginkgoApp(
        home: LoginPage(
          service: FakeService(
            restoreResponse: signedOut,
            loginResponse: signedIn,
          ),
          onSignedIn: (_) {},
          onDemo: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final demoButton = find.text('先看看离线演示');
    expect(demoButton, findsOneWidget);
    expect(tester.getRect(demoButton).bottom, lessThanOrEqualTo(720));
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
    'TodayPage and GradesPage align cleanly at 1280x800 and 1600x960',
    (tester) async {
      for (final size in [const Size(1280, 800), const Size(1600, 960)]) {
        _setViewport(tester, size);
        await tester.pumpWidget(
          GinkgoApp(
            key: ValueKey('shell-${size.width.toInt()}'),
            service: WorkspaceService(),
          ),
        );
        await tester.pumpAndSettle();

        final sidebar = tester.getRect(
          find.byKey(const Key('desktop-sidebar')),
        );
        final todaySection = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('today-scroll')),
            matching: find.byType(AppleSection).first,
          ),
        );
        expect(todaySection.left, greaterThan(sidebar.right));
        expect(
          todaySection.width,
          lessThanOrEqualTo(GinkgoLayout.desktopWideContentMaxWidth),
        );

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('desktop-sidebar')),
            matching: find.text('成绩'),
          ),
        );
        await tester.pumpAndSettle();

        final gradesSection = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('grades-scroll')),
            matching: find.byType(AppleSection).first,
          ),
        );
        expect(gradesSection.left, greaterThan(sidebar.right));
        expect(
          gradesSection.width,
          lessThanOrEqualTo(GinkgoLayout.desktopWideContentMaxWidth),
        );
        expect(tester.takeException(), isNull);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
