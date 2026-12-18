@Tags(['contract', 'widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/failure_message.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/auth/login_retry_pause.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

import 'mirror_widget_test.dart' show ControlledService;
import 'platform_actions_fake.dart';
import 'test_harness.dart';

class _SpyTodayService extends ControlledService {
  int checkinCalls = 0;
  int loginCalls = 0;
  int libraryCalls = 0;
  int gradesCalls = 0;

  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) {
    checkinCalls++;
    return super.checkin(forceRefresh: forceRefresh);
  }

  @override
  Future<LibraryVenuesResponse> libraryVenues({bool forceRefresh = false}) {
    libraryCalls++;
    return super.libraryVenues(forceRefresh: forceRefresh);
  }

  @override
  Future<GradeResponse> grades({
    String? termCode,
    bool forceRefresh = false,
  }) {
    gradesCalls++;
    return super.grades(termCode: termCode, forceRefresh: forceRefresh);
  }

  @override
  Future<SessionResponse> login({
    required String account,
    required String password,
    String? captcha,
    bool remember = false,
  }) {
    loginCalls++;
    return super.login(
      account: account,
      password: password,
      captcha: captcha,
      remember: remember,
    );
  }
}

void main() {
  group('Behavioral Stability Contracts (Real Production Verification)', () {
    test('FailureCode enum is explicit (no unknown/other) and fully mapped', () {
      expect(FailureCode.values, isNotEmpty);
      for (final code in FailureCode.values) {
        expect(code.name.toLowerCase(), isNot(contains('unknown')));
        expect(code.name.toLowerCase(), isNot(contains('other')));
        final message = failureMessage(code);
        expect(message, isNotEmpty, reason: 'Unmapped FailureCode: $code');
      }
      expect(
        failureMessage(
          FailureCode.moduleAuthRequired,
          detail: 'webvpn_route_login_required',
        ),
        contains('WebVPN'),
      );
      expect(
        failureAdvice(hasStaleValue: true, failure: FailureCode.serviceUnavailable),
        contains('上次结果'),
      );
      expect(
        failureAdvice(
          hasStaleValue: false,
          failure: FailureCode.networkUnreachable,
        ),
        contains('网络'),
      );
    });

    test('SessionState is an explicit finite enum with distinct states', () {
      expect(
        SessionState.values.toSet(),
        equals({
          SessionState.signedOut,
          SessionState.signedIn,
          SessionState.captchaRequired,
        }),
      );
      expect(
        SessionState.values.map((s) => s.name).toSet().length,
        SessionState.values.length,
      );
    });

    testWidgets(
      'TodayPage triggers zero implicit auth-sensitive reads on initial mount',
      (tester) async {
        final spy = _SpyTodayService();
        await pumpGinkgoPage(
          tester,
          home: TodayPage(
            service: spy,
            fileActions: platformActions,
            accountId: 'synthetic-stability',
            now: () => DateTime.utc(2026, 10, 20, 1, 0),
          ),
        );
        await tester.pumpAndSettle();

        expect(spy.checkinCalls, 0, reason: 'TodayPage must not implicitly read checkin');
        expect(spy.libraryCalls, 0, reason: 'TodayPage must not implicitly read library');
        expect(spy.gradesCalls, 0, reason: 'TodayPage must not implicitly read grades');
        expect(spy.loginCalls, 0, reason: 'TodayPage must never trigger implicit login');
      },
    );

    test('LoginChallenge preserves arbitrary non-whitelisted challenge kinds', () {
      for (final kind in ['local', 'image', 'text', 'sms', 'email']) {
        final challenge = LoginChallenge(
          id: 'ch-$kind',
          kind: kind,
          textSupported: kind != 'unsupported',
          image: const [0x89, 0x50, 0x4E, 0x47],
        );
        expect(challenge.kind, kind);
        expect(challenge.id, 'ch-$kind');
        expect(challenge.image, hasLength(4));
      }
    });

    test('LoginRetryPause enforces escalating cooldown and ignores non-credential failures', () {
      var clock = DateTime.utc(2026, 12, 17, 10, 0, 0);
      final pause = LoginRetryPause(() {}, now: () => clock);
      addTearDown(pause.dispose);

      expect(pause.record(FailureCode.serviceUnavailable), isFalse);
      expect(pause.record(FailureCode.networkUnreachable), isFalse);
      expect(pause.rejected, 0);

      expect(pause.record(FailureCode.invalidCredentials), isFalse);
      expect(pause.record(FailureCode.invalidCredentials), isFalse);
      expect(pause.remaining, 0);

      expect(pause.record(FailureCode.invalidCredentials), isTrue);
      expect(pause.remaining, 60);
      expect(pause.record(FailureCode.invalidCredentials), isTrue);
      expect(pause.remaining, 120);
      expect(pause.record(FailureCode.invalidCredentials), isTrue);
      expect(pause.remaining, 300);

      final savedUntil = pause.retryUntilEpochMs!;
      clock = clock.add(const Duration(seconds: 301));
      final restored = LoginRetryPause(() {}, now: () => clock);
      addTearDown(restored.dispose);
      restored.restore(rejectedCount: pause.rejected, retryUntilEpochMs: savedUntil);
      expect(restored.remaining, 0);
      pause.reset();
      expect(pause.rejected, 0);
    });

    testWidgets('LoginPage never auto-submits credentials on mount', (
      tester,
    ) async {
      final spy = _SpyTodayService();
      await pumpGinkgoPage(
        tester,
        home: LoginPage(
          service: spy,
          onSignedIn: (_) {},
          onDemo: () {},
        ),
      );
      await tester.pumpAndSettle();
      expect(spy.loginCalls, 0);
      expect(find.byKey(const Key('login-submit')), findsOneWidget);
    });

    test('Workspace catalog and local service search stay structurally aligned', () {
      final ids = workspaceDestinations.map((d) => d.id).toSet();
      expect(ids.length, workspaceDestinations.length);
      expect(
        ids,
        containsAll({
          'today',
          'schedule',
          'homework',
          'library',
          'more',
          'cloud-print',
          'bhpan',
          'notices',
          'settings',
        }),
      );
      final results = searchableServices(
        workspaceDestinations,
      ).where((item) => item.matches('打印')).toList();
      expect(results.any((d) => d.id == 'cloud-print'), isTrue);
      final panResults = searchableServices(
        workspaceDestinations,
      ).where((item) => item.matches('云盘')).toList();
      expect(panResults.any((d) => d.id == 'bhpan'), isTrue);
    });
  });
}
