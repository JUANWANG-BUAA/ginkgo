import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/auth/login_retry_pause.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

import 'mirror_widget_test.dart' show ControlledService;

class _RejectingAuthService extends ControlledService {
  SessionResponse nextResponse = const SessionResponse(
    state: SessionState.signedOut,
    remembered: false,
    failure: FailureCode.invalidCredentials,
  );
  int loginCalls = 0;

  @override
  Future<SessionResponse> login({
    required String account,
    required String password,
    String? captcha,
    bool remember = false,
  }) async {
    loginCalls++;
    return nextResponse;
  }
}

void main() {
  test('LoginRetryPause escalates, restores with clock-jump clamp, and resets', () {
    var now = DateTime.utc(2026, 12, 3, 10, 0, 0);
    final pause = LoginRetryPause(() {}, now: () => now);
    addTearDown(pause.dispose);

    // Network/captcha errors never count toward password-rejection pacing.
    expect(pause.record(FailureCode.networkUnreachable), isFalse);
    expect(pause.record(FailureCode.captchaRequired), isFalse);
    expect(pause.rejected, 0);

    expect(pause.record(FailureCode.invalidCredentials), isFalse);
    expect(pause.record(FailureCode.invalidCredentials), isFalse);
    expect(pause.rejected, 2);
    expect(pause.remaining, 0);

    // 3rd rejection -> 60s pause, 4th -> 120s, 5th -> 300s.
    expect(pause.record(FailureCode.invalidCredentials), isTrue);
    expect(pause.remaining, 60);
    expect(pause.message, contains('频率限制'));
    expect(pause.message, isNot(contains('封禁')));

    final savedUntil = pause.retryUntilEpochMs!;

    // Simulate app restart 25 seconds later: 35s should remain.
    now = now.add(const Duration(seconds: 25));
    final restored = LoginRetryPause(() {}, now: () => now);
    addTearDown(restored.dispose);
    restored.restore(rejectedCount: pause.rejected, retryUntilEpochMs: savedUntil);
    expect(restored.rejected, 3);
    expect(restored.remaining, 35);

    // Simulate device clock jumping far backwards: clamped to 300s max.
    final clamped = LoginRetryPause(() {}, now: () => now);
    addTearDown(clamped.dispose);
    clamped.restore(
      rejectedCount: 4,
      retryUntilEpochMs: now.add(const Duration(hours: 24)).millisecondsSinceEpoch,
    );
    expect(clamped.remaining, LoginRetryPause.maxPauseSeconds);

    // 4th and 5th rejections escalate to 120s and 300s; reset clears all state.
    expect(restored.record(FailureCode.invalidCredentials), isTrue);
    expect(restored.remaining, 120);
    expect(restored.record(FailureCode.invalidCredentials), isTrue);
    expect(restored.remaining, 300);

    restored.reset();
    expect(restored.rejected, 0);
    expect(restored.remaining, 0);
    expect(restored.retryUntilEpochMs, isNull);
  });

  test('AppPreferences persists login retry backoff without credentials and clears on reset', () async {
    Map<String, Object>? persisted;
    final writerPrefs = AppPreferences(
      writer: (snapshot) async => persisted = Map<String, Object>.from(snapshot),
      reader: () async => persisted,
    );
    addTearDown(writerPrefs.dispose);

    final deadline = DateTime.now().millisecondsSinceEpoch + 45000;
    await writerPrefs.setLoginRetryBackoff(
      rejectedCount: 3,
      retryUntilEpochMs: deadline,
    );
    expect(persisted, isNotNull);
    expect(persisted!['loginRejectedCount'], 3);
    expect(persisted!['loginRetryUntilEpochMs'], deadline);
    expect(persisted!.containsKey('password'), isFalse);
    expect(persisted!.containsKey('account'), isFalse);

    final restoredPrefs = AppPreferences(
      writer: (snapshot) async => persisted = Map<String, Object>.from(snapshot),
      reader: () async => persisted,
    );
    addTearDown(restoredPrefs.dispose);
    await restoredPrefs.restore();
    expect(restoredPrefs.readFailed, isFalse);
    expect(restoredPrefs.loginRejectedCount, 3);
    expect(restoredPrefs.loginRetryUntilEpochMs, deadline);

    await restoredPrefs.clearLoginRetryBackoff();
    expect(restoredPrefs.loginRejectedCount, 0);
    expect(restoredPrefs.loginRetryUntilEpochMs, isNull);
    expect(persisted!.containsKey('loginRejectedCount'), isFalse);
    expect(persisted!.containsKey('loginRetryUntilEpochMs'), isFalse);
  });

  testWidgets(
    'LoginPage persists retry backoff across restart, clears on success, and explains WebVPN',
    (tester) async {
      Map<String, Object>? persisted;
      final prefs1 = AppPreferences(
        writer: (snapshot) async => persisted = Map<String, Object>.from(snapshot),
        reader: () async => persisted,
      );
      addTearDown(prefs1.dispose);
      final service = _RejectingAuthService();

      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs1,
          home: LoginPage(
            service: service,
            onSignedIn: (_) {},
            onDemo: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // WebVPN remember-password guidance is visible before login.
      expect(find.textContaining('WebVPN 网关可能需要再次认证'), findsOneWidget);
      expect(find.textContaining('校外 WebVPN 续期'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('login-account')), 'sy2501001');
      await tester.enterText(
        find.byKey(const Key('login-password')),
        'wrong-pass',
      );

      // Submit 3 rejected logins to trigger the 60s cooldown.
      for (var i = 0; i < 3; i++) {
        await tester.ensureVisible(find.byKey(const Key('login-submit')));
        await tester.tap(find.byKey(const Key('login-submit')));
        await tester.pump();
      }
      expect(service.loginCalls, 3);
      expect(find.textContaining('请等待'), findsOneWidget);
      expect(prefs1.loginRejectedCount, 3);
      expect(prefs1.loginRetryUntilEpochMs, isNotNull);

      // Simulate cold restart with a fresh AppPreferences + fresh LoginPage.
      final prefs2 = AppPreferences(
        writer: (snapshot) async => persisted = Map<String, Object>.from(snapshot),
        reader: () async => persisted,
      );
      addTearDown(prefs2.dispose);
      await prefs2.restore();

      SessionResponse? signedIn;
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs2,
          home: LoginPage(
            key: const ValueKey('restarted-login'),
            service: service,
            onSignedIn: (res) => signedIn = res,
            onDemo: () {},
          ),
        ),
      );
      await tester.pump();
      // Cooldown survived restart and blocks immediate submission.
      expect(find.textContaining('请等待'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('login-account')), 'sy2501001');
      await tester.enterText(
        find.byKey(const Key('login-password')),
        'correct-pass',
      );
      await tester.ensureVisible(find.byKey(const Key('login-submit')));
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pump();
      expect(service.loginCalls, 3);

      // Advance fake clock past the 60s cooldown and succeed.
      await tester.pump(const Duration(seconds: 61));
      service.nextResponse = const SessionResponse(
        state: SessionState.signedIn,
        account: 'sy2501001',
        remembered: true,
      );
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(service.loginCalls, 4);
      expect(signedIn?.state, SessionState.signedIn);
      expect(prefs2.loginRejectedCount, 0);
      expect(prefs2.loginRetryUntilEpochMs, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
