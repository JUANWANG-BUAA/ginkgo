import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/exercise.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/features/exercise/exercise_page.dart';
import 'package:ginkgo_mirror/features/notices/notices_page.dart';
import 'package:ginkgo_mirror/features/today/today_notices_section.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

import 'test_harness.dart';

class _Exercise implements ExerciseGateway, StudentServiceLinksGateway {
  _Exercise(this.read);
  Future<ExerciseRead> Function() read;
  @override
  Future<ExerciseRead> exerciseCounts() => read();
  @override
  String? studentServiceUrl(String id) =>
      id == 'official-exercise' ? 'https://example.invalid/exercise' : null;
}

class _Boards implements NoticeGateway, DepartmentNoticesGateway {
  @override
  bool get isDemo => false;
  final calls = <NoticeBoard>[];
  bool fail = false;
  Completer<NoticesRead>? delayed;
  @override
  Future<NoticesRead> notices({bool forceRefresh = false}) =>
      departmentNotices(NoticeBoard.news, forceRefresh: forceRefresh);
  @override
  Future<NoticesRead> departmentNotices(
    NoticeBoard board, {
    bool forceRefresh = false,
  }) async {
    calls.add(board);
    if (board == NoticeBoard.sports && fail) {
      return const NoticesRead(failure: FailureCode.serviceUnavailable);
    }
    if (board == NoticeBoard.students && delayed != null) {
      return delayed!.future;
    }
    Notice row(String title, String day) => Notice(
      title: title,
      summary: '详情${board.name}',
      url: 'https://example.invalid/${board.name}',
      publishedAt: day,
    );
    return NoticesRead(
      data: switch (board) {
        NoticeBoard.academic => [row('补退选安排', '2026-12-18')],
        NoticeBoard.graduate => [row('英语免修申请', '2026-07-12')],
        NoticeBoard.sports => [row('课外锻炼通知', '2026-12-17')],
        NoticeBoard.students => [
          row('置顶旧公告', '2026-08-10'),
          row('奖学金申报', '2026-12-20'),
        ],
        NoticeBoard.news => [row('校园摄影展', '2026-12-21')],
      },
    );
  }
}

void main() {
  test('exercise and departments are discoverable from services', () {
    final entries = searchableServices(workspaceDestinations);
    for (final term in ['td', '阳光打卡', '体锻']) {
      expect(
        entries.singleWhere((e) => e.id == 'exercise').matches(term),
        isTrue,
      );
    }
    expect(
      entries.singleWhere((e) => e.id == 'notices').matches('教务部'),
      isTrue,
    );
  });
  testWidgets(
    'zero is distinct from missing and the portal opens only on tap',
    (tester) async {
      configureTestViewport(tester, size: const Size(390, 1450));
      final fake = _Exercise(
        () async =>
            const ExerciseRead(data: ExerciseCounts(td: 0, submitted: 18)),
      );
      final urls = <Uri>[];
      await tester.pumpWidget(
        ginkgoApp(
          home: ExercisePage(gateway: fake, officialLinks: fake),
          externalLinkLauncher: (uri) async {
            urls.add(uri);
            return true;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0 次'), findsOneWidget);
      expect(find.byKey(const Key('exercise-week-progress')), findsNothing);
      expect(find.text('学期目标'), findsNothing);
      expect(find.text('18 次'), findsOneWidget);
      expect(find.text('未确认'), findsWidgets);
      expect(urls, isEmpty);
      await tester.tap(find.byKey(const Key('official-exercise')));
      await tester.pumpAndSettle();
      expect(urls.single.path, '/exercise');
    },
  );
  testWidgets(
    'exercise distinguishes weekly limit from term total and reveals the explanation locally',
    (tester) async {
      var reads = 0;
      final fake = _Exercise(() async {
        reads++;
        return const ExerciseRead(
          data: ExerciseCounts(
            week: 4,
            weekLimit: 4,
            credited: 9,
            submitted: 12,
            td: 6,
            rewards: 3,
            total: 18,
            target: 16,
          ),
        );
      });
      await pumpGinkgoPage(
        tester,
        viewport: const Size(390, 1100),
        home: ExercisePage(gateway: fake),
      );
      await tester.pumpAndSettle();
      expect(find.text('18 次'), findsOneWidget);
      expect(find.text('已达本周上限'), findsOneWidget);
      expect(find.byKey(const Key('exercise-week-progress')), findsOneWidget);
      expect(find.textContaining('不一定都能认定'), findsNothing);
      await tester.tap(find.byKey(const Key('exercise-explanation')));
      await tester.pumpAndSettle();
      expect(find.textContaining('不一定都能认定'), findsOneWidget);
      expect(reads, 1);
    },
  );
  testWidgets(
    'late owner, transient failures, and expired module never mix totals',
    (tester) async {
      configureTestViewport(tester);
      final delayed = Completer<ExerciseRead>();
      final old = _Exercise(() => delayed.future);
      final next = _Exercise(
        () async =>
            const ExerciseRead(data: ExerciseCounts(credited: 7, td: 12)),
      );
      await tester.pumpWidget(ginkgoApp(home: ExercisePage(gateway: old)));
      await tester.pumpWidget(ginkgoApp(home: ExercisePage(gateway: next)));
      delayed.complete(const ExerciseRead(data: ExerciseCounts(td: 44)));
      await tester.pumpAndSettle();
      expect(find.text('44 次'), findsNothing);
      expect(find.text('12 次'), findsOneWidget);
      next.read = () async =>
          const ExerciseRead(failure: FailureCode.networkUnreachable);
      await tester.tap(find.bySemanticsLabel('刷新锻炼次数'));
      await tester.pumpAndSettle();
      expect(find.text('显示上次查询结果。'), findsOneWidget);
      expect(find.text('12 次'), findsOneWidget);
      next.read = () async =>
          const ExerciseRead(failure: FailureCode.moduleAuthRequired);
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('12 次'), findsNothing);
      expect(find.textContaining('官方平台核对'), findsOneWidget);
    },
  );
  testWidgets('a timed-out read cannot erase a later exercise result', (
    tester,
  ) async {
    final pending = Completer<ExerciseRead>();
    final gateway = _Exercise(() => pending.future);
    await pumpGinkgoPage(tester, home: ExercisePage(gateway: gateway));
    await tester.pump(const Duration(minutes: 4));
    await tester.pumpAndSettle();
    gateway.read = () async => const ExerciseRead(data: ExerciseCounts(td: 12));
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    pending.complete(const ExerciseRead(failure: FailureCode.sessionExpired));
    await tester.pumpAndSettle();
    gateway.read = () async =>
        const ExerciseRead(failure: FailureCode.networkUnreachable);
    await tester.tap(find.bySemanticsLabel('刷新锻炼次数'));
    await tester.pumpAndSettle();
    expect(find.text('12 次'), findsOneWidget);
  });
  testWidgets('selected board shows its own loading, refresh and empty state', (
    tester,
  ) async {
    final fake = _Boards()..delayed = Completer();
    await pumpGinkgoPage(
      tester,
      home: NoticesPage(service: fake, departments: fake),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      tester.getSize(find.byType(CupertinoSearchTextField)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.byKey(const ValueKey('notice-filter-students')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('正在读取学生中心通知…'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('notice-filter-academic')));
    await tester.pump(const Duration(milliseconds: 350));
    fake.calls.clear();
    await tester.tap(find.bySemanticsLabel('刷新校园通知'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(fake.calls, [NoticeBoard.academic]);
    fake.delayed!.complete(const NoticesRead(data: []));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoSearchTextField), '无此通知');
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除筛选'));
    await tester.pumpAndSettle();
    expect(find.text('校园摄影展'), findsOneWidget);
    expect(fake.calls, [NoticeBoard.academic]);
  });
  testWidgets(
    'boards stream independently, sort pinned rows, filter and retry only failed sources',
    (tester) async {
      final fake = _Boards()..delayed = Completer();
      await pumpGinkgoPage(
        tester,
        viewport: const Size(390, 1650),
        home: NoticesPage(service: fake, departments: fake),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('补退选安排'), findsOneWidget);
      final delayed = fake.delayed!;
      fake.delayed = null;
      delayed.complete(await _Boards().departmentNotices(NoticeBoard.students));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('奖学金申报')).dy,
        lessThan(tester.getTopLeft(find.text('置顶旧公告')).dy),
      );
      await tester.tap(find.byKey(const Key('notice-focus')));
      await tester.pumpAndSettle();
      expect(find.text('校园摄影展'), findsNothing);
      await tester.tap(find.text('只看重点通知'));
      await tester.pumpAndSettle();
      expect(find.text('校园摄影展'), findsOneWidget);
      await tester.tap(find.text('只看重点通知'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(CupertinoSearchTextField),
        '详情academic',
      );
      await tester.pumpAndSettle();
      expect(find.text('补退选安排'), findsOneWidget);
      expect(find.text('奖学金申报'), findsNothing);
      await tester.enterText(find.byType(CupertinoSearchTextField), '');
      await tester.pumpAndSettle();
      expect(fake.calls.length, 5);
      fake.fail = true;
      await tester.tap(find.bySemanticsLabel('刷新校园通知'));
      await tester.pumpAndSettle();
      expect(find.textContaining('体育部未能更新'), findsOneWidget);
      expect(find.textContaining('旧数据'), findsOneWidget);
      expect(find.text('课外锻炼通知'), findsOneWidget);
      fake.fail = false;
      fake.calls.clear();
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(fake.calls, [NoticeBoard.sports]);
      expect(find.textContaining('旧数据'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('notice-filter-academic')));
      await tester.pumpAndSettle();
      expect(find.text('补退选安排'), findsOneWidget);
      expect(find.text('课外锻炼通知'), findsNothing);
    },
  );
  testWidgets(
    'today limits title matches to recent announcements and reveals their source',
    (tester) async {
      final fake = _Boards();
      await pumpGinkgoPage(
        tester,
        home: CupertinoPageScaffold(
          child: ListView(
            children: [
              TodayNoticesSection(
                news: fake,
                departments: fake,
                now: DateTime.utc(2026, 12, 23),
                refreshToken: 1,
                open: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('奖学金申报'), findsOneWidget);
      expect(find.text('补退选安排'), findsOneWidget);
      expect(find.textContaining('教务部 · 2026-12-18'), findsOneWidget);
      expect(find.text('课外锻炼通知'), findsNothing);
      expect(find.text('校园摄影展'), findsNothing);
      expect(find.text('英语免修申请'), findsNothing);
    },
  );
  testWidgets('today excludes future dates and expires on the 31st day', (
    tester,
  ) async {
    final fake = _Boards();
    for (final day in [11, 12, 41, 42]) {
      await pumpGinkgoPage(
        tester,
        home: CupertinoPageScaffold(
          child: ListView(
            children: [
              TodayNoticesSection(
                news: fake,
                departments: fake,
                now: DateTime.utc(2026, 7, day),
                refreshToken: 1,
                open: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('英语免修申请'),
        day == 12 || day == 41 ? findsOneWidget : findsNothing,
      );
      expect(find.text('奖学金申报'), findsNothing);
    }
  });
  testWidgets(
    'very large text keeps the last board and exercise details reachable',
    (tester) async {
      configureTestViewport(tester, size: GinkgoTestViewports.compactPhone);
      Future<void> show(Widget page, String control) async {
        await tester.pumpWidget(
          ginkgoApp(
            brightness: Brightness.dark,
            home: MediaQuery(
              data: const MediaQueryData(
                size: GinkgoTestViewports.compactPhone,
                textScaler: TextScaler.linear(3.2),
              ),
              child: page,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final title = page is ExercisePage ? '阳光打卡与 TD' : '校园通知';
        final headings = tester.renderObjectList<RenderParagraph>(
          find.text(title),
        );
        expect(headings, isNotEmpty);
        for (final heading in headings) {
          expect(heading.didExceedMaxLines, isFalse, reason: title);
        }
        final target = find.byKey(ValueKey(control));
        await tester.scrollUntilVisible(
          target,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final fake = _Boards();
      await show(
        NoticesPage(service: fake, departments: fake),
        'notice-filter-sports',
      );
      expect(find.text('课外锻炼通知'), findsOneWidget);
      await show(
        ExercisePage(
          gateway: _Exercise(
            () async => const ExerciseRead(
              data: ExerciseCounts(
                credited: 12,
                td: 20,
                total: 34,
                rewards: 2,
                week: 3,
                weekLimit: 4,
              ),
            ),
          ),
        ),
        'exercise-explanation',
      );
      expect(find.textContaining('已提交的打卡'), findsOneWidget);
    },
  );
  testWidgets('narrow dark layouts support larger fonts', (tester) async {
    final fake = _Boards();
    for (final page in <Widget>[
      NoticesPage(service: fake, departments: fake),
      ExercisePage(
        gateway: _Exercise(
          () async => const ExerciseRead(
            data: ExerciseCounts(
              credited: 16,
              td: 21,
              total: 38,
              submitted: 18,
              week: 3,
              weekLimit: 4,
            ),
          ),
        ),
      ),
    ]) {
      await pumpGinkgoPage(
        tester,
        home: page,
        brightness: Brightness.dark,
        viewport: GinkgoTestViewports.compactPhone,
        textScale: 1.6,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
