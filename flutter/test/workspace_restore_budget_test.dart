@Tags(['widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/finance.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart';

import 'mirror_widget_test.dart' show mockLocalTaskSupportDirectory;
import 'workspace_navigation_test.dart' show WorkspaceService;

class _CacheOwner extends WorkspaceService implements DiscardableCacheOwner {
  int releases = 0;
  @override
  Future<void> releaseCachedData() async => releases++;
}

void main() {
  setUp(mockLocalTaskSupportDirectory);
  testWidgets('memory pressure keeps drafts, owner generation and navigation', (
    tester,
  ) async {
    final service = _CacheOwner();
    final prefs = AppPreferences(writer: (_) async {})
      ..lastMobileTab = 'homework';
    addTearDown(prefs.dispose);
    final cache = SessionMemoryCache.shared;
    addTearDown(cache.clearAll);
    await tester.pumpWidget(GinkgoApp(service: service, preferences: prefs));
    await tester.pumpAndSettle();
    final before = tester.state(find.byType(HomeworkPage));
    const draft = CgyyDraftSnapshot(
      phone: '',
      theme: '合成主题',
      count: '2',
      content: '',
      joiners: '',
    );
    const report = FinanceIncomeReport(
      entries: [],
      total: 0,
      fetchedAt: '2026-12-22',
    );
    cache.writeCgyyDraft(service, 'draft', draft);
    cache.writeFinance(service, report);
    expect(cache.readFinance(service), same(report));
    final generation = cache.generation;
    tester.binding.handleMemoryPressure();
    await tester.pump();
    expect(service.releases, 1);
    expect(cache.readFinance(service), isNull);
    expect(cache.readCgyyDraft(service, 'draft'), same(draft));
    expect(cache.generation, generation);
    expect(tester.state(find.byType(HomeworkPage)), same(before));
    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.handleMemoryPressure();
    expect(service.releases, 1);
  });
  for (final destination in ['homework', 'more']) {
    testWidgets(
      'desktop restores $destination without mounting an extra workspace',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final prefs = AppPreferences(writer: (_) async {})
          ..lastMobileTab = destination;
        addTearDown(prefs.dispose);
        await tester.pumpWidget(
          GinkgoApp(service: WorkspaceService(), preferences: prefs),
        );
        await tester.pumpAndSettle();
        final today = find.byType(TodayPage, skipOffstage: false);
        if (destination == 'homework') {
          expect(find.byType(HomeworkPage), findsOneWidget);
          expect(today, findsNothing);
          await tester.tap(find.byKey(const Key('desktop-sidebar-today')));
          await tester.pumpAndSettle();
          expect(
            find.byType(HomeworkPage, skipOffstage: false),
            findsOneWidget,
          );
        }
        expect(today, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );
  }
}
