import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/saved_credential.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/auth/login_route_selector.dart';
import 'package:ginkgo_mirror/features/settings/settings_page.dart';
import 'package:ginkgo_mirror/features/today/today_status_strip.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

import 'mirror_widget_test.dart' show ControlledService;

class _FakeSavedCredential implements SavedCredentialGateway {
  _FakeSavedCredential(this.entry);
  final SavedCredential? entry;

  @override
  Future<SavedCredential?> savedCredential() async => entry;
}

class _UnverifiedRouteGateway implements VerifiedRouteGateway {
  @override
  Future<RouteChoice?> lastVerifiedRoute() async => RouteChoice.direct;

  @override
  Future<FailureCode?> switchVerifiedRoute(RouteChoice route) async =>
      FailureCode.moduleAuthRequired;
}

class _ReauthRouteService extends ControlledService
    implements SavedCredentialGateway, VerifiedRouteGateway {
  _ReauthRouteService({this.saved});

  final SavedCredential? saved;
  final List<RouteChoice> setRouteCalls = [];
  int signOutCalls = 0;

  @override
  Future<SavedCredential?> savedCredential() async => saved;

  @override
  Future<RouteChoice?> lastVerifiedRoute() async => RouteChoice.direct;

  @override
  Future<FailureCode?> switchVerifiedRoute(RouteChoice route) async =>
      FailureCode.moduleAuthRequired;

  @override
  Future<SessionResponse> restoreSession() async => const SessionResponse(
    state: SessionState.signedIn,
    account: 'sy2501001',
    name: '李文',
    remembered: true,
    route: RouteChoice.direct,
  );

  @override
  Future<SessionResponse> setRoute(RouteChoice route) async {
    setRouteCalls.add(route);
    return SessionResponse(
      state: SessionState.signedOut,
      remembered: false,
      route: route,
    );
  }

  @override
  Future<SessionResponse> signOut() async {
    signOutCalls++;
    return const SessionResponse(
      state: SessionState.signedOut,
      remembered: false,
    );
  }
}

void main() {
  testWidgets(
    'SettingsPage offers one-tap route-switch reauth without signing out when target route lacks cookies',
    (tester) async {
      final prefs = AppPreferences(writer: (_) async {});
      addTearDown(prefs.dispose);
      await prefs.setRouteMode(RouteChoice.direct.name);
      var signOutCalled = false;
      RouteChoice? capturedRoute;
      String? capturedAccount;
      String? capturedReason;

      await tester.pumpWidget(
        SessionReauthScope(
          onReauthenticate: ({reason, targetRoute, accountHint}) async {
            capturedReason = reason;
            capturedRoute = targetRoute;
            capturedAccount = accountHint;
          },
          child: ginkgoApp(
            preferences: prefs,
            home: SettingsPage(
              service: ControlledService(),
              maintenance: null,
              capabilities: ServiceCapabilities(
                verifiedRoute: _UnverifiedRouteGateway(),
              ),
              accountId: 'sy2501001',
              accountName: '李文',
              route: RouteChoice.direct,
              onSignOut: () async => signOutCalled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('路线'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('路线'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅 WebVPN'));
      await tester.pumpAndSettle();

      final action = find.byKey(const Key('settings-switch-route-reauth'));
      expect(action, findsOneWidget);
      expect(find.text('切至「仅 WebVPN」并重新验证'), findsOneWidget);

      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(signOutCalled, isFalse);
      expect(capturedRoute, RouteChoice.webVpn);
      expect(capturedAccount, 'sy2501001');
      expect(capturedReason, contains('仅 WebVPN'));
    },
  );

  testWidgets(
    'LoginPage prefills both account and password from vault and keeps initialRoute',
    (tester) async {
      final prefs = AppPreferences(writer: (_) async {});
      addTearDown(prefs.dispose);
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: LoginPage(
            service: ControlledService(),
            initialRoute: RouteChoice.webVpn,
            initialAccountHint: 'sy2501001',
            savedCredential: _FakeSavedCredential(
              const SavedCredential(
                account: 'sy2501001',
                password: 'synthetic-secret',
              ),
            ),
            onSignedIn: (_) {},
            onDemo: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final accountField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-account')),
      );
      final passwordField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-password')),
      );
      expect(accountField.controller?.text, 'sy2501001');
      expect(passwordField.controller?.text, 'synthetic-secret');
      expect(find.text('已从系统安全存储自动填充学号与密码'), findsOneWidget);
      final selector = tester.widget<LoginRouteSelector>(
        find.byType(LoginRouteSelector),
      );
      expect(selector.route, RouteChoice.webVpn);
    },
  );

  testWidgets(
    'LoginPage falls back to initialAccountHint when vault has no saved password',
    (tester) async {
      final prefs = AppPreferences(writer: (_) async {});
      addTearDown(prefs.dispose);
      await tester.pumpWidget(
        ginkgoApp(
          preferences: prefs,
          home: LoginPage(
            service: ControlledService(),
            initialRoute: RouteChoice.direct,
            initialAccountHint: 'sy2501001',
            savedCredential: _FakeSavedCredential(null),
            onSignedIn: (_) {},
            onDemo: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final accountField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-account')),
      );
      final passwordField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-password')),
      );
      expect(accountField.controller?.text, 'sy2501001');
      expect(passwordField.controller?.text, isEmpty);
    },
  );

  testWidgets(
    'TodayStatusStrip exposes one-tap alternate route switch when degraded',
    (tester) async {
      final prefs = AppPreferences(writer: (_) async {});
      addTearDown(prefs.dispose);
      await prefs.setRouteMode(RouteChoice.direct.name);
      final tracker = ServiceHealthTracker();
      RouteChoice? switchedRoute;
      String? switchedAccount;

      await tester.pumpWidget(
        SessionReauthScope(
          onReauthenticate: ({reason, targetRoute, accountHint}) async {
            switchedRoute = targetRoute;
            switchedAccount = accountHint;
          },
          child: ginkgoApp(
            preferences: prefs,
            home: CupertinoPageScaffold(
              child: SafeArea(
                child: TodayStatusStrip(
                  demo: false,
                  accountId: 'sy2501001',
                  loadingLabels: const [],
                  readySections: 1,
                  errorSections: 1,
                  routeRevision: 0,
                  tracker: tracker,
                  onOpenDiagnostics: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('切 WebVPN'), findsOneWidget);
      await tester.tap(find.byKey(const Key('today-switch-route-action')));
      await tester.pumpAndSettle();

      expect(switchedRoute, RouteChoice.webVpn);
      expect(switchedAccount, 'sy2501001');
    },
  );

  testWidgets(
    'GinkgoRoot reauthenticate applies targetRoute without calling signOut or clearing saved password',
    (tester) async {
      final prefs = AppPreferences(writer: (_) async {});
      addTearDown(prefs.dispose);
      await prefs.setRouteMode(RouteChoice.direct.name);
      final service = _ReauthRouteService(
        saved: const SavedCredential(
          account: 'sy2501001',
          password: 'synthetic-secret',
        ),
      );

      await tester.pumpWidget(
        GinkgoRoot(
          liveService: service,
          demoService: ControlledService(),
          preferences: prefs,
        ),
      );
      await tester.pumpAndSettle();

      final scope = tester.widget<SessionReauthScope>(
        find.byType(SessionReauthScope),
      );
      await scope.onReauthenticate!(
        targetRoute: RouteChoice.webVpn,
        accountHint: 'sy2501001',
        reason: '已切至仅 WebVPN',
      );
      await tester.pumpAndSettle();

      expect(service.signOutCalls, 0);
      expect(prefs.explicitSignOut, isFalse);
      expect(prefs.routeMode, RouteChoice.webVpn.name);
      expect(service.setRouteCalls, contains(RouteChoice.webVpn));
      expect(find.byType(LoginPage), findsOneWidget);
      final accountField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-account')),
      );
      final passwordField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('login-password')),
      );
      expect(accountField.controller?.text, 'sy2501001');
      expect(passwordField.controller?.text, 'synthetic-secret');
    },
  );
}
