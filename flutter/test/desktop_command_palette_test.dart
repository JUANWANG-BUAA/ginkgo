import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService, viewport;

final _field = find.byKey(const Key('desktop-command-palette-input'));
Finder _entry(String id) => find.byKey(Key('command-palette-$id'));

Future<void> _open(WidgetTester tester) async {
  viewport(tester, const Size(1280, 800));
  await tester.pumpWidget(GinkgoApp(service: WorkspaceService()));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('desktop-sidebar-command-trigger')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(mockLocalTaskSupportDirectory);
  final desktop = TargetPlatformVariant(<TargetPlatform>{
    TargetPlatform.macOS,
    TargetPlatform.windows,
  });
  testWidgets('keyboard wrap reveals the last command and opens it', (
    tester,
  ) async {
    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(_entry('settings').hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_field, findsNothing);
    expect(
      find.byKey(const Key('desktop-destination-settings')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets(
    'filtering keeps the search field still and resets the keyboard selection',
    (tester) async {
      await _open(tester);
      final start = tester.getTopLeft(_field);
      for (var i = 0; i < 9; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(_entry('academic').hitTestable(), findsOneWidget);
      await tester.enterText(_field, '没有这样的功能');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_field), start);
      expect(find.text('没有匹配的功能入口'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_field, findsOneWidget);
      await tester.enterText(_field, '图书馆');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_field), start);
      expect(_entry('library').hitTestable(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_field, findsNothing);
    },
    variant: desktop,
  );

  testWidgets(
    'committing an input method composition cannot open a destination',
    (tester) async {
      await _open(tester);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '设置',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pumpAndSettle();
      expect(_entry('settings').hitTestable(), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_field, findsOneWidget);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '设置',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_field, findsNothing);
      expect(
        find.byKey(const Key('desktop-destination-settings')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
    variant: desktop,
  );
}
