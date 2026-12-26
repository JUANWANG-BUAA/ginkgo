import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';

import 'platform_actions_fake.dart';
import 'today_exam_section_test.dart' show exams;
import 'today_v2_widget_test.dart'
    show TodayFake, oneCourseToday, oneHomework, size, task, tasksPayload;

class _Service extends TodayFake {
  int examReads = 0;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) async {
    examReads++;
    return exams;
  }
}

Widget _desktop(
  _Service service,
  ValueChanged<String> onOpen, {
  required double width,
  double scale = 1,
  bool reduceMotion = false,
}) => CupertinoApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width + GinkgoLayout.desktopSidebarWidth, 800),
      textScaler: TextScaler.linear(scale),
      disableAnimations: reduceMotion,
    ),
    child: DesktopContentScope(
      paneWidth: width,
      sidebarCollapsed: false,
      child: TodayPage(
        service: service,
        now: () => DateTime.utc(2026, 10, 22, 1),
        fileActions: platformActions,
        storageRoot: '/synthetic',
        onOpenFeature: onOpen,
      ),
    ),
  ),
);

Finder _key(String id) => find.byKey(Key(id));

void main() {
  setUpAll(() async {
    for (final (family, asset) in [
      (GinkgoTypography.font, 'assets/fonts/Inter.ttf'),
      ('Ginkgo Han', 'assets/fonts/NotoSansSC.ttf'),
      (
        'packages/cupertino_icons/CupertinoIcons',
        'packages/cupertino_icons/assets/CupertinoIcons.ttf',
      ),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
  });

  testWidgets(
    'desktop puts actions in the header and campus links in two rows',
    (tester) async {
      size(tester, const Size(1052, 800));
      final service = _Service()
        ..todayCourses = oneCourseToday
        ..assignments = oneHomework
        ..local = tasksPayload([task('a'), task('b')]);
      final opened = <String>[];
      await tester.pumpWidget(_desktop(service, opened.add, width: 1052));
      await tester.pumpAndSettle();

      final heading = tester.getRect(_key('desktop-page-heading'));
      expect(
        heading.contains(tester.getCenter(_key('today-quick-schedule'))),
        isTrue,
      );
      expect(
        tester.getRect(_key('today-service-shuttle')).bottom,
        lessThanOrEqualTo(800),
      );
      for (final (prefix, ids) in [
        ('quick', ['schedule', 'homework', 'grades', 'classroom']),
        ('service', ['library', 'campus-card', 'notices', 'shuttle']),
      ]) {
        for (final id in ids) {
          final button = _key('today-$prefix-$id');
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
          await tester.tap(button);
          expect(opened.last, id);
        }
      }
      expect(opened, hasLength(8));
      expect(service.checkinReads, 0);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'an exam fills the empty agenda column on a day without classes or assignments',
    (tester) async {
      size(tester, const Size(1052, 800));
      final service = _Service()
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: 's',
          items: [],
          rolesComplete: true,
        );
      await tester.pumpWidget(_desktop(service, (_) {}, width: 1052));
      await tester.pumpAndSettle();
      expect(_key('today-all-clear'), findsNothing);
      expect(tester.getRect(_key('today-exams')).left, 0);
      expect(service.examReads, 1);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'the desktop course footer keeps disclosure and check-in independent',
    (tester) async {
      size(tester, const Size(840, 800));
      final service = _Service()..todayCourses = oneCourseToday;
      await tester.pumpWidget(_desktop(service, (_) {}, width: 840));
      await tester.pumpAndSettle();
      final toggle = _key('today-toggle-courses');
      final check = _key('today-checkin');
      expect(tester.getCenter(toggle).dy, tester.getCenter(check).dy);
      expect(tester.getRect(toggle).overlaps(tester.getRect(check)), isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('收起今日课程'), findsOneWidget);
      expect(service.checkinReads, 0);
      await tester.tap(check);
      await tester.pumpAndSettle();
      expect(service.checkinReads, 1);
      expect(find.text('收起今日课程'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'toolbar responds to the keyboard and respects reduced motion on press',
    (tester) async {
      size(tester, const Size(1052, 800));
      final service = _Service()..todayCourses = oneCourseToday;
      final opened = <String>[];
      for (final reduced in [false, true]) {
        await tester.pumpWidget(
          _desktop(service, opened.add, width: 1052, reduceMotion: reduced),
        );
        await tester.pumpAndSettle();
        final label = find.text('学校作业');
        final width = tester.getRect(label).width;
        final pointer = await tester.startGesture(tester.getCenter(label));
        await tester.pump();
        await tester.pump(GinkgoMotion.pressIn);
        expect(
          tester.getRect(label).width,
          reduced ? closeTo(width, .01) : lessThan(width),
        );
        await pointer.cancel();
        await tester.pumpAndSettle();
        expect(opened, isEmpty);
      }
      Focus.of(tester.element(find.text('学校作业'))).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(opened, ['homework']);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  for (final width in [532.0, 840.0]) {
    testWidgets('desktop shortcuts remain readable at 2x with a $width pane', (
      tester,
    ) async {
      size(tester, Size(width, 1500));
      final service = _Service()..todayCourses = oneCourseToday;
      final opened = <String>[];
      await tester.pumpWidget(_desktop(service, opened.add, width: width));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _desktop(
          service,
          opened.add,
          width: width,
          scale: 2,
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      for (final id in ['schedule', 'homework', 'grades', 'classroom']) {
        final button = _key('today-quick-$id');
        final text = find.descendant(of: button, matching: find.byType(Text));
        expect(text, findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
          isFalse,
        );
        await tester.tap(button);
        expect(opened.last, id);
      }
      expect(
        (service.courseReads, service.homeworkReads, service.examReads),
        (1, 1, 1),
      );
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
