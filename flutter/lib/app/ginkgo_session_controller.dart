import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/application/contracts.dart'
    show FailureCode, RouteChoice, SessionResponse, SessionState;
import 'package:ginkgo_mirror/application/failure_message.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

/// High-level lifecycle stage of the root application shell.
enum GinkgoSessionStage { restoring, restoreFailed, signedOut, signedIn, demo }

/// Produces an account-bound [MirrorService] instance for the active signed-in
/// workspace, or returns [source] unchanged when no rebinding is required.
typedef WorkspaceServiceBinder = MirrorService Function(
  MirrorService source, {
  required String? account,
  required bool offlineFastPath,
});

/// Pure session lifecycle state machine for the root shell.
///
/// Owns startup session restoration, generation guards against stale async
/// callbacks, memoized account-bound service identity across unrelated
/// rebuilds, sign-out revocation serialization, and non-destructive
/// reauthentication.
class GinkgoSessionController extends ChangeNotifier {
  GinkgoSessionController({
    required this._liveService,
    required this._preferences,
    SessionResponse? initialPlaceholderSession,
    this._bindWorkspaceService,
    this._onPersistSessionHint,
    this._onClearSessionHint,
  }) {
    if (initialPlaceholderSession != null &&
        !_preferences.explicitSignOut &&
        !_preferences.readFailed) {
      session = initialPlaceholderSession;
      stage = GinkgoSessionStage.signedIn;
      offlineState = WorkspaceOfflineState.syncing;
    }
  }

  MirrorService _liveService;
  AppPreferences _preferences;
  WorkspaceServiceBinder? _bindWorkspaceService;
  ValueChanged<SessionResponse>? _onPersistSessionHint;
  Future<void> Function(String? account)? _onClearSessionHint;

  GinkgoSessionStage stage = GinkgoSessionStage.restoring;
  SessionResponse? session;
  String? message;
  bool captchaRequired = false;
  WorkspaceOfflineState offlineState = WorkspaceOfflineState.online;
  String? offlineMessage;
  bool offlineReauthNeeded = false;
  String? reauthAccountHint;
  RouteChoice? reauthTargetRoute;

  bool _restorePending = false;
  int _sessionGeneration = 0;
  Future<void>? _pendingRevocation;
  bool _disposed = false;

  // Memoize the account-bound workspace service so unrelated rebuilds (such as
  // UpdateGate resolving) preserve identical service identity and avoid tearing
  // down ReminderScope or resetting open pages.
  MirrorService? _cachedBoundLiveService;
  MirrorService? _cachedSourceLiveService;
  String? _cachedBoundAccount;
  bool? _cachedOfflineFastPath;

  void updateDependencies({
    required MirrorService liveService,
    required AppPreferences preferences,
    WorkspaceServiceBinder? bindWorkspaceService,
    ValueChanged<SessionResponse>? onPersistSessionHint,
    Future<void> Function(String? account)? onClearSessionHint,
  }) {
    _liveService = liveService;
    _preferences = preferences;
    _bindWorkspaceService = bindWorkspaceService;
    _onPersistSessionHint = onPersistSessionHint;
    _onClearSessionHint = onClearSessionHint;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _resetBoundLiveService() {
    _cachedBoundLiveService = null;
    _cachedSourceLiveService = null;
    _cachedBoundAccount = null;
    _cachedOfflineFastPath = null;
  }

  int _beginSessionTransition() {
    final generation = ++_sessionGeneration;
    _restorePending = false;
    _resetBoundLiveService();
    ServiceHealthTracker.shared.clear();
    return generation;
  }

  void _enterSignedIn(
    SessionResponse response, {
    bool clearAuthPrompts = false,
  }) {
    if (session?.account != response.account) {
      SessionMemoryCache.shared.clearAll();
    }
    _onPersistSessionHint?.call(response);
    session = response;
    stage = GinkgoSessionStage.signedIn;
    offlineState = WorkspaceOfflineState.online;
    offlineMessage = null;
    offlineReauthNeeded = false;
    if (clearAuthPrompts) {
      captchaRequired = false;
      message = null;
      reauthAccountHint = null;
      reauthTargetRoute = null;
    }
    _notify();
  }

  void _enterSignedOut({
    String? message,
    bool captchaRequired = false,
    bool resetOfflineAndReauth = false,
    String? accountHint,
    RouteChoice? targetRoute,
  }) {
    session = null;
    stage = GinkgoSessionStage.signedOut;
    this.captchaRequired = captchaRequired;
    this.message = message;
    offlineState = WorkspaceOfflineState.online;
    if (resetOfflineAndReauth) {
      reauthAccountHint = accountHint;
      reauthTargetRoute = targetRoute;
      offlineMessage = null;
      offlineReauthNeeded = false;
    }
    _notify();
  }

  MirrorService resolveWorkspaceService() {
    final binder = _bindWorkspaceService;
    if (binder == null) return _liveService;
    final account = session?.account;
    final fastPath = offlineState != WorkspaceOfflineState.online;
    if (_cachedBoundLiveService != null &&
        identical(_cachedSourceLiveService, _liveService) &&
        _cachedBoundAccount == account &&
        _cachedOfflineFastPath == fastPath) {
      return _cachedBoundLiveService!;
    }
    _cachedSourceLiveService = _liveService;
    _cachedBoundAccount = account;
    _cachedOfflineFastPath = fastPath;
    return _cachedBoundLiveService = binder(
      _liveService,
      account: account,
      offlineFastPath: fastPath,
    );
  }

  Future<void> awaitPendingRevocation() async {
    final pending = _pendingRevocation;
    if (pending != null) {
      await pending;
      if (identical(_pendingRevocation, pending)) _pendingRevocation = null;
    }
  }

  bool _isSessionCurrent(int generation) =>
      !_disposed && generation == _sessionGeneration;

  Future<void> retryPreferences() async {
    if (_disposed || stage == GinkgoSessionStage.restoring) return;
    stage = GinkgoSessionStage.restoring;
    _notify();
    await _preferences.restore();
    if (!_disposed) await restore();
  }

  Future<void> restore() async {
    if (_disposed || _restorePending) return;
    _restorePending = true;
    final generation = ++_sessionGeneration;
    final inCachedWorkspace =
        stage == GinkgoSessionStage.signedIn &&
        offlineState != WorkspaceOfflineState.online;
    if (inCachedWorkspace) {
      offlineState = WorkspaceOfflineState.syncing;
      offlineMessage = null;
      offlineReauthNeeded = false;
    } else {
      stage = GinkgoSessionStage.restoring;
    }
    _notify();
    try {
      await _restoreSession(
        generation: generation,
        inCachedWorkspace: inCachedWorkspace,
      );
    } finally {
      if (generation == _sessionGeneration) _restorePending = false;
    }
  }

  Future<void> _restoreSession({
    required int generation,
    bool inCachedWorkspace = false,
  }) async {
    if (_pendingRevocation != null) {
      await awaitPendingRevocation();
      if (!_isSessionCurrent(generation)) return;
    }
    if (_preferences.readFailed) {
      _enterSignedOut(message: '未能读取本机设置，已停止自动恢复。请重新读取设置，或选择路线后手动登录。');
      return;
    }
    // The route chosen on the login page must apply before the session is
    // restored or the first sign-in runs, otherwise a later start silently
    // logs in on a different path than the one the user picked.
    final route = switch (_preferences.routeMode) {
      'direct' => RouteChoice.direct,
      'webVpn' => RouteChoice.webVpn,
      _ => RouteChoice.automatic,
    };
    try {
      final result = await _liveService.setRoute(route);
      if (!_isSessionCurrent(generation)) return;
      if (result.failure != null) {
        _handleRestoreFailure(
          inCachedWorkspace: inCachedWorkspace,
          reason: failureMessage(result.failure),
        );
        return;
      }
    } catch (_) {
      if (!_isSessionCurrent(generation)) return;
      _handleRestoreFailure(
        inCachedWorkspace: inCachedWorkspace,
        reason: '网络路线初始化失败，请重试恢复，或手动选择路线登录',
      );
      return;
    }
    if (!_isSessionCurrent(generation)) return;

    // An explicit sign-out persists until the next successful sign-in: the
    // user chose to leave, so a later start shows the login page instead of
    // auto-restoring a saved session.
    if (_preferences.explicitSignOut) {
      _enterSignedOut();
      return;
    }
    if (!inCachedWorkspace) {
      stage = GinkgoSessionStage.restoring;
      message = null;
      _notify();
    }
    try {
      final response = await _liveService.restoreSession();
      if (!_isSessionCurrent(generation)) return;
      if (response.state == SessionState.signedIn) {
        _enterSignedIn(response);
        return;
      }
      if (response.failure != null &&
          response.failure != FailureCode.sessionExpired &&
          response.failure != FailureCode.invalidCredentials &&
          response.state != SessionState.captchaRequired) {
        _handleRestoreFailure(
          inCachedWorkspace: inCachedWorkspace,
          reason: failureMessage(response.failure),
        );
        return;
      }
      if (inCachedWorkspace) {
        offlineState = WorkspaceOfflineState.offline;
        offlineReauthNeeded = true;
        offlineMessage = response.state == SessionState.captchaRequired
            ? '需要验证码登录，当前显示离线缓存'
            : '登录已过期，当前显示离线缓存';
        _notify();
        return;
      }
      final needsCaptcha = response.state == SessionState.captchaRequired;
      _enterSignedOut(
        captchaRequired: needsCaptcha,
        message: needsCaptcha
            ? '学校要求验证码，请重新登录并完成页面中的验证码挑战。'
            : response.failure == null
            ? null
            : failureMessage(response.failure),
      );
    } catch (_) {
      if (!_isSessionCurrent(generation)) return;
      _handleRestoreFailure(
        inCachedWorkspace: inCachedWorkspace,
        reason: failureMessage(null),
      );
    }
  }

  void _handleRestoreFailure({
    required bool inCachedWorkspace,
    required String reason,
  }) {
    if (inCachedWorkspace) {
      offlineState = WorkspaceOfflineState.offline;
      offlineReauthNeeded = false;
      offlineMessage = reason;
    } else {
      session = null;
      stage = GinkgoSessionStage.restoreFailed;
      message = reason;
    }
    _notify();
  }

  Future<void> signOut() async {
    // Recorded and applied to UI immediately so a slow in-flight school read
    // can never trap the user inside the workspace. Backend revocation still
    // runs to completion and serializes ahead of any subsequent login/restore.
    _beginSessionTransition();
    SessionMemoryCache.shared.clearAll();
    final saved = _preferences.setExplicitSignOut(true);
    // The root service has no expectedAccount. Capture the workspace owner
    // before clearing the shell. Local cleanup must never block revocation.
    final owner = session?.account ?? reauthAccountHint;
    final cleanup = Future<void>.sync(() => _onClearSessionHint?.call(owner));
    _pendingRevocation = Future.wait<void>([
      cleanup,
      _liveService.signOut().then<void>((_) {}),
    ]).then<void>((_) {}, onError: (Object _) {});
    if (!_disposed) _enterSignedOut(resetOfflineAndReauth: true);
    await saved;
  }

  /// Returns to login without wiping saved credentials or setting
  /// [AppPreferences.explicitSignOut], so an expired session or route switch
  /// can be completed in one tap with pre-filled Keystore credentials.
  Future<void> reauthenticate({
    String? reason,
    RouteChoice? targetRoute,
    String? accountHint,
  }) async {
    final generation = _beginSessionTransition();
    SessionMemoryCache.shared.clearAll();
    final nextAccount = accountHint ?? session?.account;
    if (targetRoute != null) {
      await _preferences.setRouteMode(targetRoute.name);
      try {
        await _liveService.setRoute(targetRoute);
      } catch (_) {}
    }
    if (!_isSessionCurrent(generation)) return;
    _enterSignedOut(
      resetOfflineAndReauth: true,
      accountHint: nextAccount,
      targetRoute: targetRoute,
      message: reason ?? '学校会话已过期，已自动填入记住的账号密码，请重新登录。',
    );
  }

  void signedIn(SessionResponse response) {
    _beginSessionTransition();
    unawaited(_preferences.setExplicitSignOut(false));
    _enterSignedIn(response, clearAuthPrompts: true);
  }

  void fallbackToLogin() => _switchStage(GinkgoSessionStage.signedOut);

  Future<void> exitDemo() async {
    _sessionGeneration++;
    _restorePending = false;
    stage = GinkgoSessionStage.signedOut;
    _notify();
  }

  void enterDemo() => _switchStage(GinkgoSessionStage.demo);

  void _switchStage(GinkgoSessionStage next) {
    _sessionGeneration++;
    _restorePending = false;
    stage = next;
    captchaRequired = false;
    message = null;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
