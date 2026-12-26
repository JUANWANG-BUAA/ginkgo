import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/features/campus_card/campus_card_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

class _FakeGateway implements CampusCardGateway {
  final responses = <Completer<CampusCardBalanceResponse>>[];
  int calls = 0;

  @override
  bool get isDemo => false;

  @override
  Future<CampusCardBalanceResponse> campusCardBalance() {
    calls++;
    final completer = Completer<CampusCardBalanceResponse>();
    responses.add(completer);
    return completer.future;
  }
}

CampusCardBalanceResponse success({int minor = 12345}) =>
    CampusCardBalanceResponse(
      balanceMinor: minor,
      fetchedAt: '2026-10-20T08:00:00+08:00',
    );

void main() {
  setUp(SessionMemoryCache.shared.clearAll);

  testWidgets('the eye button supports a screen reader tap on mobile', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = AppPreferences();
    addTearDown(prefs.dispose);
    final gateway = _FakeGateway();
    await tester.pumpWidget(
      ginkgoApp(
        preferences: prefs,
        home: CampusCardPage(gateway: gateway),
      ),
    );
    gateway.responses.single.complete(success());
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel('隐藏校园卡余额'));
    await tester.pumpAndSettle();
    expect(prefs.revealSensitiveAmounts, isFalse);
    expect(find.text('¥123.45'), findsNothing);
    tester.semantics.tap(find.semantics.byLabel('显示校园卡余额'));
    await tester.pumpAndSettle();
    expect(find.text('¥123.45'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a retained card page follows changes made in another tab', (
    tester,
  ) async {
    final prefs = AppPreferences();
    addTearDown(prefs.dispose);
    final gateway = _FakeGateway();
    await tester.pumpWidget(
      ginkgoApp(
        preferences: prefs,
        home: CampusCardPage(gateway: gateway),
      ),
    );
    gateway.responses.single.complete(success());
    await tester.pumpAndSettle();
    await prefs.setRevealSensitiveAmounts(false);
    await tester.pumpAndSettle();
    expect(find.text('¥123.45'), findsNothing);
    expect(find.text('¥••••'), findsOneWidget);
    expect(gateway.calls, 1);
  });

  testWidgets('清理后仍在途的余额不能回填页面或会话缓存', (tester) async {
    final gateway = _FakeGateway();
    await tester.pumpWidget(ginkgoApp(home: CampusCardPage(gateway: gateway)));
    await tester.pump();
    expect(gateway.calls, 1);
    SessionMemoryCache.shared.clearAll();
    gateway.responses.single.complete(success(minor: 2500));
    await tester.pumpAndSettle();
    expect(SessionMemoryCache.shared.readCampusCard(gateway), isNull);
    expect(find.text('¥25.00'), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets(
    'balance auto-reads on entry, reveals by default with consistent eye icon, and hides low-balance tag when masked',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeGateway();
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: CampusCardPage(gateway: gateway),
        ),
      );
      await tester.pump();
      expect(gateway.calls, 1);
      gateway.responses.single.complete(success(minor: 2500));
      await tester.pumpAndSettle();

      expect(find.text('¥25.00'), findsOneWidget);
      expect(find.text('¥••••'), findsNothing);
      expect(find.text('余额偏低'), findsOneWidget);
      expect(find.textContaining('¥200'), findsNothing);
      expect(find.text('充值'), findsNothing);
      expect(find.text('挂失'), findsNothing);
      expect(find.byIcon(CupertinoIcons.eye), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.eye_slash), findsNothing);

      await tester.tap(find.byKey(const Key('campus-card-toggle')));
      await tester.pump();
      expect(find.text('¥••••'), findsOneWidget);
      expect(find.text('余额偏低'), findsNothing);
      expect(find.byIcon(CupertinoIcons.eye_slash), findsOneWidget);
      expect(prefs.revealSensitiveAmounts, isFalse);

      await tester.tap(find.byKey(const Key('campus-card-toggle')));
      await tester.pump();
      expect(find.text('¥25.00'), findsOneWidget);
      expect(find.text('余额偏低'), findsOneWidget);
      expect(prefs.revealSensitiveAmounts, isTrue);

      // Tapping the Wallet card itself toggles visibility without vertical jump.
      final revealedSize = tester.getSize(
        find.byKey(const Key('campus-card-surface')),
      );
      await tester.tap(find.byKey(const Key('campus-card-surface')));
      await tester.pumpAndSettle();
      expect(find.text('¥••••'), findsOneWidget);
      final hiddenSize = tester.getSize(
        find.byKey(const Key('campus-card-surface')),
      );
      expect(hiddenSize.height, closeTo(revealedSize.height, 0.5));

      // Privacy switch row stays synchronized with card visibility & preferences.
      await tester.tap(find.byKey(const Key('campus-card-privacy-switch')));
      await tester.pumpAndSettle();
      expect(find.text('¥25.00'), findsOneWidget);
      expect(prefs.revealSensitiveAmounts, isTrue);
    },
  );

  testWidgets(
    'failed refresh preserves the previous value with a stale warning',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeGateway();
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: CampusCardPage(gateway: gateway),
        ),
      );
      await tester.pump();
      gateway.responses[0].complete(success());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('campus-card-read')));
      await tester.pump();
      gateway.responses[1].complete(
        const CampusCardBalanceResponse(
          failure: FailureCode.serviceUnavailable,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¥123.45'), findsOneWidget);
      expect(find.textContaining('可能过期'), findsWidgets);
      expect(gateway.calls, 2);
    },
  );

  testWidgets(
    'warm session memory cache avoids cold start on re-entry and clears on logout',
    (tester) async {
      final prefs = AppPreferences();
      addTearDown(prefs.dispose);
      final gateway = _FakeGateway();
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: CampusCardPage(gateway: gateway),
        ),
      );
      await tester.pump();
      gateway.responses.single.complete(success());
      await tester.pumpAndSettle();
      expect(find.text('¥123.45'), findsOneWidget);

      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: const SizedBox()),
      );
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: CampusCardPage(gateway: gateway),
        ),
      );
      await tester.pump();
      expect(find.text('¥123.45'), findsOneWidget);
      expect(gateway.calls, 1);

      SessionMemoryCache.shared.clearAll();
      await tester.pumpWidget(
        ginkgoApp(preferences: prefs, home: const SizedBox()),
      );
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: CampusCardPage(gateway: gateway),
        ),
      );
      await tester.pump();
      expect(gateway.calls, 2);
    },
  );

  testWidgets('late response from a replaced gateway is discarded', (
    tester,
  ) async {
    final prefs = AppPreferences();
    addTearDown(prefs.dispose);
    final first = _FakeGateway();
    final second = _FakeGateway();
    await tester.pumpWidget(
      ginkgoApp(
        preferences: prefs,
        home: CampusCardPage(gateway: first),
      ),
    );
    await tester.pump();

    await tester.pumpWidget(
      ginkgoApp(
        preferences: prefs,
        home: CampusCardPage(gateway: second),
      ),
    );
    await tester.pump();
    first.responses.single.complete(success());
    await tester.pump();

    expect(find.text('¥123.45'), findsNothing);
    expect(find.text('¥••••'), findsNothing);
    expect(second.calls, 1);
  });
}
