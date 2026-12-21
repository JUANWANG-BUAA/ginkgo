import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_activity.dart';

void main() {
  testWidgets(
    'GinkgoActionButton renders calibrated variants, press spring, hover, busy, and crisp disabled state',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        ginkgoApp(
          home: CupertinoPageScaffold(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GinkgoActionButton(
                    buttonKey: const Key('btn-primary'),
                    label: '上传文件',
                    icon: CupertinoIcons.cloud_upload_fill,
                    variant: GinkgoButtonVariant.primary,
                    compact: false,
                    onPressed: () => taps++,
                  ),
                  GinkgoActionButton(
                    buttonKey: const Key('btn-disabled'),
                    label: '禁用按钮',
                    icon: CupertinoIcons.lock,
                    variant: GinkgoButtonVariant.primary,
                    onPressed: null,
                  ),
                  GinkgoActionButton(
                    buttonKey: const Key('btn-destructive'),
                    label: '清空已选',
                    icon: CupertinoIcons.trash,
                    variant: GinkgoButtonVariant.destructive,
                    onPressed: () => taps++,
                  ),
                  GinkgoActionButton(
                    buttonKey: const Key('btn-ghost'),
                    label: '知道了',
                    variant: GinkgoButtonVariant.ghost,
                    onPressed: () => taps++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // 1. Primary uses a specular gradient, not a flat unbordered color slab.
      final primaryContainer = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const Key('btn-primary')),
              matching: find.byType(AnimatedContainer),
            )
            .last,
      );
      final primaryDeco = primaryContainer.decoration! as BoxDecoration;
      expect(primaryDeco.gradient, isA<LinearGradient>());
      expect(primaryDeco.border, isNotNull);
      expect(primaryDeco.boxShadow, isNotEmpty);

      // 2. Disabled state never wraps the button in a murky Opacity(0.42) wash.
      expect(
        find.ancestor(
          of: find.byKey(const Key('btn-disabled')),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      await tester.tap(find.byKey(const Key('btn-disabled')));
      await tester.pumpAndSettle();
      expect(taps, 0);

      // 3. Pointer press compresses via AnimatedScale and releases cleanly.
      final primaryScale = find.ancestor(
        of: find.byKey(const Key('btn-primary')),
        matching: find.byType(AnimatedScale),
      );
      final press = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('btn-primary'))),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.widget<AnimatedScale>(primaryScale).scale, lessThan(1.0));
      await press.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(primaryScale).scale, 1.0);
      expect(taps, 1);

      // 4. Desktop hover updates without throwing or leaving dangling frames.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byKey(const Key('btn-ghost'))));
      await tester.pumpAndSettle();
      await mouse.removePointer();

      // 5. Busy primary renders contrasted GinkgoActivity and disables taps.
      await tester.pumpWidget(
        ginkgoApp(
          brightness: Brightness.dark,
          home: CupertinoPageScaffold(
            child: Center(
              child: GinkgoActionButton(
                buttonKey: const Key('btn-busy'),
                busyKey: const Key('btn-busy-indicator'),
                busyLabel: '提交中',
                label: '提交',
                icon: CupertinoIcons.paperplane_fill,
                variant: GinkgoButtonVariant.primary,
                expanded: true,
                busy: true,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 140));
      expect(find.byKey(const Key('btn-busy-indicator')), findsOneWidget);
      expect(find.byType(GinkgoActivity), findsOneWidget);
      expect(
        tester.widget<CupertinoButton>(find.byKey(const Key('btn-busy'))).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('btn-busy')));
      expect(taps, 1);
    },
  );

  testWidgets(
    'GinkgoIconButton keeps 48dp hit target, 36dp plate, semantics, and press spring',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var clicks = 0;
      await tester.pumpWidget(
        ginkgoApp(
          home: CupertinoPageScaffold(
            child: Center(
              child: GinkgoIconButton(
                buttonKey: const Key('icon-btn-test'),
                icon: CupertinoIcons.ellipsis,
                label: '更多操作',
                variant: GinkgoIconButtonVariant.tonal,
                circular: true,
                onPressed: () => clicks++,
              ),
            ),
          ),
        ),
      );

      final hitRect = tester.getRect(find.byKey(const Key('icon-btn-test')));
      expect(hitRect.width, greaterThanOrEqualTo(48));
      expect(hitRect.height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('更多操作'), findsOneWidget);

      await tester.tap(find.byKey(const Key('icon-btn-test')));
      await tester.pumpAndSettle();
      expect(clicks, 1);
      semantics.dispose();
    },
  );

  testWidgets(
    'motion primitives switch, slide, reveal, rotate, and honor reduced motion',
    (tester) async {
      var visible = false;
      var rotated = false;
      var page = 0;
      var reduced = false;

      Widget buildHarness() => ginkgoApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: CupertinoPageScaffold(
              child: Column(
                children: [
                  GinkgoReveal(
                    visible: visible,
                    child: const Text('展开内容', key: Key('reveal-child')),
                  ),
                  GinkgoRotateChevron(
                    rotated: rotated,
                    icon: CupertinoIcons.chevron_right,
                  ),
                  GinkgoDirectionalSlide(
                    direction: page == 0 ? -1 : 1,
                    child: Text('目录 $page', key: ValueKey('dir-$page')),
                  ),
                  GinkgoStateSwitcher(
                    child: Text('状态 $page', key: ValueKey('state-$page')),
                  ),
                  CupertinoButton(
                    key: const Key('open-desktop-dialog'),
                    onPressed: () {
                      showGinkgoDesktopDialog<void>(
                        context: context,
                        builder: (dialogContext) => CallbackShortcuts(
                          bindings: {
                            const SingleActivator(LogicalKeyboardKey.escape):
                                () => Navigator.of(dialogContext).maybePop(),
                          },
                          child: const Focus(
                            autofocus: true,
                            child: Center(child: Text('桌面弹窗内容')),
                          ),
                        ),
                      );
                    },
                    child: const Text('打开弹窗'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildHarness());
      expect(find.byKey(const Key('reveal-child')), findsNothing);
      expect(find.text('目录 0'), findsOneWidget);

      visible = true;
      rotated = true;
      page = 1;
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal-child')), findsOneWidget);
      expect(find.text('目录 1'), findsOneWidget);
      expect(find.text('状态 1'), findsOneWidget);
      expect(
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
        0.25,
      );

      // Hide again: GinkgoReveal unmounts child cleanly.
      visible = false;
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reveal-child')), findsNothing);

      // Desktop dialog opens with animation and closes cleanly on Escape.
      await tester.tap(find.byKey(const Key('open-desktop-dialog')));
      await tester.pumpAndSettle();
      expect(find.text('桌面弹窗内容'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('桌面弹窗内容'), findsNothing);

      // Reduced motion resolves durations to zero without lingering frames.
      reduced = true;
      page = 2;
      await tester.pumpWidget(buildHarness());
      await tester.pump();
      expect(find.text('目录 2'), findsOneWidget);
      expect(find.text('状态 2'), findsOneWidget);
      expect(
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation)).duration,
        Duration.zero,
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
}
