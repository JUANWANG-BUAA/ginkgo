import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/workspace/service_directory.dart';
import 'package:ginkgo_mirror/workspace/more_page.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/features/learning/learning_page.dart';
import 'package:ginkgo_mirror/features/library/library_loans_page.dart';

import 'mirror_widget_test.dart' show ControlledService;
import 'platform_actions_fake.dart';

class InjectedNotices extends ControlledService {
  int reads = 0;

  @override
  Future<NoticesRead> notices({bool forceRefresh = false}) async {
    reads++;
    return const NoticesRead(
      data: [
        Notice(
          title: '来自注入服务的通知',
          summary: '合成摘要',
          publishedAt: '2026-10-22',
          url: 'https://example.invalid/synthetic',
        ),
      ],
    );
  }
}

void main() {
  testWidgets('feature navigation preserves the injected provider', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = InjectedNotices();
    await tester.pumpWidget(
      ginkgoApp(
        home: CupertinoPageScaffold(
          child: ServiceDirectory(
            platformActions: platformActions,
            service: service,
            destinations: workspaceDestinations,
            onSignOut: () async {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('校园通知'));
    await tester.pumpAndSettle();
    expect(service.reads, 1);
    expect(find.text('来自注入服务的通知'), findsOneWidget);
  });
  testWidgets(
    'More retains shortcut edits and pins across search and filtering',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final opened = <String>[];
      await tester.pumpWidget(
        ginkgoApp(
          home: MorePage(
            service: const DemoMirrorService(),
            platformActions: platformActions,
            destinations: workspaceDestinations,
            onSignOut: () async {},
            openFeature: opened.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> search(String query) async {
        await tester.drag(
          find.byKey(const Key('more-scroll')),
          const Offset(0, 1600),
        );
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('service-search'));
        await tester.ensureVisible(field);
        await tester.enterText(field, query);
        await tester.pumpAndSettle();
      }

      await tap('shortcuts-edit');
      expect(find.byType(ServiceDirectory), findsNothing);
      await tap('shortcut-choice-exercise');
      await search('TD');
      expect(find.byKey(const Key('service-result-exercise')), findsOneWidget);
      await search('');
      expect(find.byKey(const Key('shortcuts-save')), findsOneWidget);
      await tap('shortcuts-done');
      expect(find.byType(ServiceDirectory), findsOneWidget);
      await search('教务部');
      await search('');
      expect(find.byKey(const Key('shortcut-open-exercise')), findsOneWidget);
      expect(find.byKey(const Key('directory-exercise')), findsNothing);
      await tap('service-area-campus');
      expect(find.byKey(const Key('directory-exercise')), findsOneWidget);
      expect(find.byKey(const Key('directory-grades')), findsNothing);
      expect(find.text('阳光打卡与 TD'), findsOneWidget);
      await tap('directory-exercise');
      await tap('service-area-information');
      await tap('directory-notices');
      expect(opened, ['exercise', 'notices']);
      await tap('service-area-all');
      expect(find.byKey(const Key('shortcut-open-exercise')), findsOneWidget);
      expect(find.byKey(const Key('directory-grades')), findsOneWidget);
    },
  );
  testWidgets('Android back retains the More category and notice source', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GinkgoApp(service: DemoMirrorService()));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('更多'),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tap('service-area-campus');
    await tap('directory-exercise');
    expect(find.text('31 次'), findsOneWidget);
    await back();
    expect(find.byKey(const Key('directory-exercise')), findsOneWidget);
    expect(find.byKey(const Key('directory-notices')), findsNothing);
    await tap('service-area-information');
    await tap('directory-notices');
    await tap('notice-filter-academic');
    await tap('notice-item-0');
    expect(find.text('通知详情'), findsOneWidget);
    await back();
    expect(find.textContaining('教务部 · '), findsOneWidget);
    expect(find.byKey(const Key('notice-item-1')), findsNothing);
    await back();
    expect(find.byKey(const Key('directory-notices')), findsOneWidget);
    expect(find.byKey(const Key('directory-exercise')), findsNothing);
  });

  testWidgets('Every More category stays usable with very large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final opened = <String>[];
    await tester.pumpWidget(
      ginkgoApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 760),
            textScaler: TextScaler.linear(3.2),
          ),
          child: MorePage(
            service: const DemoMirrorService(),
            platformActions: platformActions,
            destinations: workspaceDestinations,
            onSignOut: () async {},
            openFeature: opened.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final (group, entry) in [
      ('daily', 'directory-checkin'),
      ('academic', 'directory-grades'),
      ('spaces', 'directory-library-loans'),
      ('campus', 'directory-exercise'),
      ('information', 'directory-notices'),
      ('all', 'workspace-shortcuts'),
    ]) {
      final tab = find.byKey(ValueKey('service-area-$group'));
      await tester.ensureVisible(tab);
      await tester.pumpAndSettle();
      expect(tester.getSize(tab).height, greaterThanOrEqualTo(48));
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(ValueKey(entry)), findsOneWidget);
    }
    expect(opened, isEmpty);
  });
  testWidgets('More shows each pinned service as one navigable row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ginkgoApp(
        home: MorePage(
          service: const DemoMirrorService(),
          platformActions: platformActions,
          destinations: workspaceDestinations,
          onSignOut: () async {},
          openFeature: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editButton = find.byKey(const Key('shortcuts-edit'));
    expect(editButton, findsOneWidget);
    expect(tester.getSize(editButton).height, greaterThanOrEqualTo(48));
    expect(find.byKey(const ValueKey('shortcut-open-checkin')), findsOneWidget);
    expect(find.byKey(const ValueKey('directory-checkin')), findsNothing);
    expect(find.byKey(const ValueKey('directory-grades')), findsOneWidget);
    expect(find.text('课程签到'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shortcuts-edit')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('shortcut-choice-checkin')),
    );
    await tester.tap(find.byKey(const ValueKey('shortcut-choice-checkin')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('shortcut-choice-grades')),
    );
    await tester.tap(find.byKey(const ValueKey('shortcut-choice-grades')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('shortcuts-save')));
    await tester.tap(find.byKey(const Key('shortcuts-save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('shortcut-open-checkin')), findsNothing);
    expect(find.byKey(const ValueKey('directory-checkin')), findsOneWidget);
    expect(find.byKey(const ValueKey('shortcut-open-grades')), findsOneWidget);
    expect(find.byKey(const ValueKey('directory-grades')), findsNothing);
    expect(find.text('成绩'), findsOneWidget);
  });

  testWidgets('workspace More tab renders the grouped feature rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GinkgoApp(service: DemoMirrorService()));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('更多'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('directory-grades')), findsOneWidget);
    expect(find.byKey(const ValueKey('directory-checkin')), findsNothing);
    expect(find.byKey(const ValueKey('shortcut-open-checkin')), findsOneWidget);
  });

  testWidgets('last More service scrolls fully above the bottom tab bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GinkgoApp(service: DemoMirrorService()));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.text('更多'),
      ),
    );
    await tester.pumpAndSettle();
    final shuttle = find.byKey(const ValueKey('directory-shuttle'));
    await tester.ensureVisible(shuttle);
    await tester.pumpAndSettle();
    final tabBar = find.byType(CupertinoTabBar);
    expect(
      tester.getRect(shuttle).bottom,
      lessThanOrEqualTo(tester.getRect(tabBar).top),
    );
  });

  testWidgets('mobile directory has one graduate destination', (tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ginkgoApp(
        home: CupertinoPageScaffold(
          child: ServiceDirectory(
            platformActions: platformActions,
            service: const DemoMirrorService(),
            destinations: workspaceDestinations,
            onSignOut: () async {},
          ),
        ),
      ),
    );
    expect(find.text('教务'), findsOneWidget);
    expect(find.text('考试安排'), findsOneWidget);
    expect(find.text('成绩'), findsOneWidget);
    expect(find.text('课程评教'), findsOneWidget);
    expect(find.text('本科生教务'), findsNothing);
    expect(find.text('研究生教务'), findsNothing);
    expect(find.text('研究生学分图'), findsNothing);
  });
  for (final entry in [('SPOC 学习', LearningPage), ('本人借阅', LibraryLoansPage)]) {
    testWidgets('mobile directory opens ${entry.$1} with large type', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ginkgoApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 760),
              textScaler: TextScaler.linear(1.6),
            ),
            child: CupertinoPageScaffold(
              child: ListView(
                children: [
                  ServiceDirectory(
                    platformActions: platformActions,
                    service: const DemoMirrorService(),
                    destinations: workspaceDestinations,
                    accountId: 'synthetic-account',
                    onSignOut: () async {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(entry.$1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$1));
      await tester.pumpAndSettle();
      expect(find.byType(entry.$2), findsOneWidget);
      if (entry.$2 == LearningPage) {
        expect(
          tester.widget<LearningPage>(find.byType(LearningPage)).accountId,
          'synthetic-account',
        );
      }
      if (entry.$2 == LibraryLoansPage) {
        expect(find.text('合成借阅示例'), findsOneWidget);
        expect(find.byKey(const Key('library-loans-read')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
