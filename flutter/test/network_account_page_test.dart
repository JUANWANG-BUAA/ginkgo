import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/features/network_account/network_account_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

class _FakeNetworkGateway implements NetworkAccountGateway {
  final responses = <Completer<NetworkAccountRead>>[];
  int calls = 0;

  @override
  Future<NetworkAccountRead> loadNetworkAccount() {
    calls++;
    final completer = Completer<NetworkAccountRead>();
    responses.add(completer);
    return completer.future;
  }
}

void main() {
  setUp(SessionMemoryCache.shared.clearAll);

  testWidgets(
    'large text preserves both traffic captions and follows the shared mask',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _FakeNetworkGateway();
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.6)),
              child: NetworkAccountPage(gateway: gateway),
            ),
          ),
        ),
      );
      gateway.responses.single.complete(
        const NetworkAccountRead(
          data: NetworkAccountReport(
            netFeeMinor: 3560,
            trafficProducts: [
              NetworkTrafficProduct(
                productName: '校园网示例',
                usedText: '14.2G',
                freeRemainingText: '25.8G',
                paidRemainingText: '2.5G',
                packageCount: 1,
              ),
            ],
            fetchedAt: '2026-11-23T12:00:00+08:00',
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['免费剩余 65%', '免费总额 40 GB']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
      }
      await prefs.setRevealSensitiveAmounts(false);
      await tester.pumpAndSettle();
      expect(find.text('¥35.60'), findsNothing);
      expect(find.text('•••• GB'), findsOneWidget);
      expect(gateway.calls, 1);
    },
  );

  testWidgets(
    'auto-reads traffic and net fee, formats GB units cleanly, and avoids duplicating single-product details',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeNetworkGateway();
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: NetworkAccountPage(gateway: gateway),
        ),
      );
      await tester.pump();
      expect(gateway.calls, 1);

      gateway.responses.single.complete(
        const NetworkAccountRead(
          data: NetworkAccountReport(
            netFeeMinor: 4280,
            unreturnedBooks: PortalMetric(value: '2'),
            unreadMail: PortalMetric(value: '5'),
            cloudDriveFree: PortalMetric(value: '88.5', unit: 'G'),
            trafficProducts: [
              NetworkTrafficProduct(
                productName: '学生校园网',
                usedText: '12.500G',
                freeRemainingText: '17.500G',
                paidRemainingText: '0G',
                packageCount: 1,
              ),
            ],
            fetchedAt: '2026-11-23T11:00:00+08:00',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¥42.80'), findsOneWidget);
      expect(find.text('¥••••'), findsNothing);
      expect(find.text('校园网流量 · 学生校园网'), findsOneWidget);
      expect(find.text('含 1 个套餐'), findsOneWidget);
      expect(find.text('17.5 GB', findRichText: true), findsOneWidget);
      expect(find.text('12.5 GB'), findsOneWidget);
      expect(find.text('17.500G'), findsNothing);
      expect(find.text('全部流量产品'), findsNothing);
      expect(find.text('充值'), findsNothing);

      await tester.tap(find.byKey(const Key('network-account-toggle')));
      await tester.pump();
      expect(find.text('¥••••'), findsOneWidget);
      expect(find.text('•••• GB'), findsOneWidget);
      expect(find.text('金额已隐藏'), findsOneWidget);
      expect(prefs.revealSensitiveAmounts, isFalse);

      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: const SizedBox()),
      );
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: NetworkAccountPage(gateway: gateway),
        ),
      );
      await tester.pump();
      expect(find.text('校园网流量 · 学生校园网'), findsOneWidget);
      expect(gateway.calls, 1);
    },
  );

  testWidgets(
    'renders partial success when traffic succeeds but portal requires auth',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeNetworkGateway();
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: NetworkAccountPage(gateway: gateway),
        ),
      );
      await tester.pump();
      gateway.responses.single.complete(
        const NetworkAccountRead(
          data: NetworkAccountReport(
            portalFailure: FailureCode.moduleAuthRequired,
            netFeeFailure: FailureCode.moduleAuthRequired,
            trafficProducts: [
              NetworkTrafficProduct(
                productName: '学生校园网',
                usedText: '3G',
                freeRemainingText: '27G',
                paidRemainingText: '0G',
                packageCount: 0,
              ),
            ],
            fetchedAt: '2026-11-23T11:05:00+08:00',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('部分可用'), findsOneWidget);
      expect(find.text('校园网流量 · 学生校园网'), findsOneWidget);
      expect(find.byKey(const Key('network-portal-feedback')), findsOneWidget);
    },
  );
}
