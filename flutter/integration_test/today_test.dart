import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/school_rules.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/infrastructure/native_school_rules.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

import 'support.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(() async {
    await RustLib.init();
    schoolRules = const NativeSchoolRules();
  });

  testWidgets('today tab crosses real FFI with date and courses', (
    tester,
  ) async {
    await launch(tester);
    await show(
      tester,
      find.text('2026年10月20日 · 周二'),
      scrollKey: 'today-scroll',
    );
    expect(find.text('课表日期待更新'), findsOneWidget);
    await tester.tap(find.byKey(const Key('today-toggle-courses')));
    await settle(tester);
    expect(find.byKey(const Key('today-course-0-算法设计与分析')), findsOneWidget);
    final schoolToday = todaySchoolNow(DateTime.now());
    final examDay = DateTime.utc(2026, 11, 16);
    final todayDay = DateTime.utc(
      schoolToday.year,
      schoolToday.month,
      schoolToday.day,
    );
    if (!examDay.isBefore(todayDay)) {
      await show(tester, find.text('近期考试'), scrollKey: 'today-scroll');
      expect(find.text('近期考试'), findsOneWidget);
      expect(find.textContaining('2026-11-16'), findsOneWidget);
    } else {
      expect(find.text('近期考试'), findsNothing);
    }
    expect(find.text('近期时间线'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('today tab shows upcoming exam via real FFI before exam date', (
    tester,
  ) async {
    await tester.pumpWidget(
      ginkgoApp(
        home: TodayPage(
          service: const DemoMirrorService(),
          fileActions: platformActions,
          now: () => DateTime.utc(2026, 10, 20, 2, 0),
        ),
      ),
    );
    await settle(tester, frames: 30);
    await show(tester, find.text('近期考试'), scrollKey: 'today-scroll');
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.textContaining('2026-11-16'), findsOneWidget);
    expect(find.text('近期时间线'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
