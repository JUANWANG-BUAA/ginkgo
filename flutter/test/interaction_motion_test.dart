@Tags(['widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/startup_page.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_activity.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

void main() {
  for (final page in [
    const StartupPage(),
    const Center(child: GinkgoActivity()),
  ]) {
    testWidgets(
      '${page.runtimeType} animates briefly then idles during a long wait',
      (tester) async {
        await tester.pumpWidget(CupertinoApp(home: page));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.binding.transientCallbackCount, greaterThan(0));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.binding.hasScheduledFrame, isFalse);
      },
    );
  }

  testWidgets(
    'a same-frame tap still paints compression without delaying the action',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: PressFeedback(
              child: CupertinoButton(
                onPressed: () => calls++,
                child: const Text('进入课表'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('进入课表'));
      await tester.pump();
      expect(calls, 1);
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        lessThan(1.0),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        1.0,
      );
    },
  );

  testWidgets('fold keeps rows visible, isolates input and reverses in place', (
    tester,
  ) async {
    var taps = 0;
    final key = GlobalKey();
    Future<void> show(bool visible, {bool reduced = false}) =>
        tester.pumpWidget(
          CupertinoApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: SizedBox(
                  key: key,
                  width: 300,
                  child: GinkgoDisclosure(
                    expanded: visible,
                    builder: (_) => SizedBox(
                      height: 160,
                      child: CupertinoButton(
                        onPressed: () => taps++,
                        child: const Text('合成课程'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    final row = find.text('合成课程');
    await show(true);
    await show(false);
    await tester.pump(const Duration(milliseconds: 60));
    expect(row, findsOneWidget);
    expect(row.hitTestable(), findsNothing);
    final partial = tester.getSize(find.byKey(key)).height;
    expect(partial, inExclusiveRange(0, 160));
    await show(true);
    expect(tester.getSize(find.byKey(key)).height, closeTo(partial, 0.01));
    await tester.pumpAndSettle();
    await tester.tap(row);
    expect(taps, 1);
    await show(false);
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    await show(true, reduced: true);
    expect(tester.getSize(find.byKey(key)).height, 160);
    await show(false, reduced: true);
    expect(row, findsNothing);
  });
}
