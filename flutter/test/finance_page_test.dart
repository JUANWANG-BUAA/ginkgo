import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/finance.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/features/finance/finance_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

class _FakeFinanceGateway implements FinanceIncomeGateway {
  final responses = <Completer<FinanceIncomeRead>>[];
  int calls = 0;

  @override
  Future<FinanceIncomeRead> loadFinanceIncomes() {
    calls++;
    final completer = Completer<FinanceIncomeRead>();
    responses.add(completer);
    return completer.future;
  }
}

FinanceIncomeRead _sampleRead() => const FinanceIncomeRead(
  data: FinanceIncomeReport(
    entries: [
      FinanceIncomeEntry(
        id: 'LSH-01',
        project: '助研津贴',
        description: '11月助研补助',
        grossMinor: 80050,
        taxMinor: 0,
        netMinor: 80050,
        taxRate: '0%',
        recordedDate: '2026-11-09',
      ),
      FinanceIncomeEntry(
        id: 'LSH-02',
        project: '奖学金*',
        description: '11月专项奖学金',
        grossMinor: 320000,
        taxMinor: 20000,
        netMinor: 300000,
        taxRate: '6%',
        recordedDate: '2026-11-20',
      ),
    ],
    total: 2,
    fetchedAt: '2026-11-23T10:00:00+08:00',
  ),
);

void main() {
  setUp(SessionMemoryCache.shared.clearAll);

  testWidgets(
    'finance incomes sort descending, strip stray asterisks, group by month, and toggle masked mode',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeFinanceGateway();
      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: FinancePage(gateway: gateway)),
      );
      await tester.pump();
      expect(gateway.calls, 1);

      gateway.responses.single.complete(_sampleRead());
      await tester.pumpAndSettle();

      expect(find.text('助研津贴'), findsOneWidget);
      expect(find.text('奖学金'), findsOneWidget);
      expect(find.text('奖学金*'), findsNothing);
      expect(find.text('¥3,000.00'), findsOneWidget);
      expect(find.text('¥800.50'), findsOneWidget);
      expect(find.text('¥••••'), findsNothing);
      expect(find.textContaining('遥测'), findsNothing);

      // 2026-11-20 (奖学金) must appear above 2026-11-09 (助研津贴).
      expect(
        tester.getTopLeft(find.text('奖学金')).dy,
        lessThan(tester.getTopLeft(find.text('助研津贴')).dy),
      );

      await tester.tap(find.byKey(const Key('finance-toggle')));
      await tester.pump();
      expect(find.text('¥••••'), findsWidgets);
      expect(find.text('按笔数'), findsOneWidget);
      expect(prefs.revealSensitiveAmounts, isFalse);

      // Tapping a month row activates the pinned filter bar with reset button.
      await tester.tap(find.byKey(const ValueKey('finance-month-bar-2026-11')));
      await tester.pump();
      expect(find.byKey(const Key('finance-pinned-filter')), findsOneWidget);
      expect(find.byKey(const Key('finance-month-reset')), findsOneWidget);

      await tester.tap(find.byKey(const Key('finance-month-reset')));
      await tester.pump();
      expect(find.byKey(const Key('finance-pinned-filter')), findsNothing);

      // Re-entering uses warm session memory cache without a second fetch.
      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: const SizedBox()),
      );
      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: FinancePage(gateway: gateway)),
      );
      await tester.pump();
      expect(find.text('助研津贴'), findsOneWidget);
      expect(gateway.calls, 1);
    },
  );

  testWidgets(
    'distinguishes confirmed empty finance records and discards late responses after gateway swap',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final first = _FakeFinanceGateway();
      final second = _FakeFinanceGateway();
      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: FinancePage(gateway: first)),
      );
      await tester.pump();

      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: FinancePage(gateway: second)),
      );
      await tester.pump();
      first.responses.single.complete(_sampleRead());
      await tester.pump();
      expect(find.text('助研津贴'), findsNothing);
      expect(second.calls, 1);

      second.responses.single.complete(
        const FinanceIncomeRead(failure: FailureCode.moduleAuthRequired),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('finance-feedback')), findsOneWidget);

      await tester.tap(find.byKey(const Key('finance-read')));
      await tester.pump();
      second.responses.last.complete(
        const FinanceIncomeRead(
          data: FinanceIncomeReport(
            entries: [],
            total: 0,
            fetchedAt: '2026-11-23T10:05:00+08:00',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('暂无财务收入记录'), findsOneWidget);
    },
  );
}
