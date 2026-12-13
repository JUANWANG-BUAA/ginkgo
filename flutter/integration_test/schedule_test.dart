import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/school_rules.dart';
import 'package:ginkgo_mirror/infrastructure/native_school_rules.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

import 'support.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(() async {
    await RustLib.init();
    schoolRules = const NativeSchoolRules();
  });

  testWidgets(
    'schedule FFI lists courses, pushes detail, searches and preserves an uncached week',
    (tester) async {
      await launch(tester);
      await tapTab(tester, '课表');
      await show(
        tester,
        find.byKey(const Key('schedule-grid-course-u-0-1-1')),
        scrollKey: 'schedule-scroll',
      );
      final gridSwipe = find.byKey(const Key('schedule-grid-swipe'));
      final gridHorizontal = find.byKey(const Key('schedule-grid-horizontal'));
      expect(
        gridSwipe.evaluate().length + gridHorizontal.evaluate().length,
        1,
      );
      await tap(tester, '每日清单', scrollKey: 'schedule-scroll');
      final course = find.byKey(const Key('schedule-course-u-0-1-1'));
      await show(tester, course, scrollKey: 'schedule-scroll');
      await tester.tap(course);
      await settle(tester);
      expect(find.text('课程详情'), findsOneWidget);
      await tester.tap(find.byType(CupertinoNavigationBarBackButton));
      await settle(tester);
      await tap(tester, '考试', scrollKey: 'schedule-scroll');
      await show(tester, find.text('考试安排').first, scrollKey: 'schedule-scroll');
      expect(find.text('考试安排'), findsAtLeastNWidgets(1));
      await tap(tester, '每日清单', scrollKey: 'schedule-scroll');
      final toggleSearch = find.byKey(const Key('schedule-search-toggle'));
      await show(tester, toggleSearch, scrollKey: 'schedule-scroll');
      await tester.tap(toggleSearch);
      await settle(tester);
      final search = find.byKey(const Key('schedule-search'));
      await show(tester, search, scrollKey: 'schedule-scroll');
      await tester.enterText(search, '不存在');
      await settle(tester);
      expect(find.text('没有匹配的课程'), findsOneWidget);
      await tester.enterText(search, '');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      final week3 = find.byKey(const Key('schedule-week-3'));
      await show(tester, week3, scrollKey: 'schedule-scroll');
      await tester.tap(week3);
      await settle(tester);
      await show(
        tester,
        find.textContaining('第 3 周尚未缓存'),
        scrollKey: 'schedule-scroll',
      );
      expect(course, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
