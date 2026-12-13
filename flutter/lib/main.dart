import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:ginkgo_mirror/app/ginkgo_app.dart'
    show ginkgoStartupFailureApp;
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/application/contracts.dart'
    show RouteChoice, SessionResponse, SessionState, FailureCode;
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/infrastructure/display_preferences_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/mirror_runtime.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/auth/session_recovery_page.dart';
import 'package:ginkgo_mirror/infrastructure/native_auth_challenge.dart';
import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/startup_page.dart';
import 'package:ginkgo_mirror/application/startup_update_controller.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/school_rules.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/infrastructure/native_platform_actions.dart';
import 'package:ginkgo_mirror/infrastructure/native_school_rules.dart';
import 'package:ginkgo_mirror/infrastructure/maintenance_service.dart';
import 'package:ginkgo_mirror/platform/update_gate.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart';

// Keep the explicitly named Android service library in the application bundle.
export 'package:ginkgo_mirror/infrastructure/background_reminders.dart'
    show runBackgroundReminders;

// 测试与页面直接使用 ginkgoApp/GinkgoApp，保持既有入口不变。
export 'package:ginkgo_mirror/workspace/workspace_shell.dart'
    show GinkgoApp, ginkgoApp, ginkgoTheme;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The school rules live in the domain; the app uses them through the bridge.
  schoolRules = const NativeSchoolRules();
  final preferenceStore = DisplayPreferencesFileStore();
  final preferences = AppPreferences(
    writer: preferenceStore.write,
    reader: preferenceStore.read,
  );
  // Overlap preference restore, session hint read, and Rust FFI initialization
  // so cold startup does not serialize disk IO behind native library loading.
  final hintFuture = OfflineCacheStore.shared.readSessionHint();
  final prefsFuture = preferences.restore();
  try {
    await Future.wait<void>([
      prefsFuture,
      initializeMirrorRuntime(),
    ]);
    final initialHint = preferences.explicitSignOut || preferences.readFailed
        ? null
        : await hintFuture;
    runApp(
      GinkgoRoot(
        preferences: preferences,
        initialSessionHint: initialHint,
        loadUpdateGate: UpdateGate.fetch,
        startupUpdates: const NativeMaintenanceService(),
      ),
    );
  } catch (_) {
    runApp(ginkgoStartupFailureApp(onRetry: main));
  }
}

/// Chooses between the real-account session and the explicit offline demo.
/// The workspace itself stays a plain widget so page tests can inject a fake
/// service without touching Rust or a keychain.
class GinkgoRoot extends StatefulWidget {
  const GinkgoRoot({
    super.key,
    this.liveService = const NativeMirrorService(),
    this.demoService = const DemoMirrorService(),
    this.preferences,
    this.initialSessionHint,
    this.loadUpdateGate,
    this.startupUpdates,
    this.challengeGateway,
  });
  final MirrorService liveService;
  final MirrorService demoService;
  final AppPreferences? preferences;
  final OfflineSessionHint? initialSessionHint;
  final AuthChallengeGateway? challengeGateway;

  /// Null preserves explicitly offline/test compositions. Production checks once.
  final MaintenanceService? startupUpdates;

  /// 启动时读取最低版本清单；测试与离线场景传 null 即跳过门禁。
  final Future<UpdateGate?> Function()? loadUpdateGate;
  @override
  State<GinkgoRoot> createState() => _GinkgoRootState();
}

enum _Stage { restoring, restoreFailed, signedOut, signedIn, demo }

class _GinkgoRootState extends State<GinkgoRoot> {
  AppPreferences get _preferences =>
      widget.preferences ?? AppPreferences.shared;

  _Stage stage = _Stage.restoring;
  SessionResponse? session;
  String? message;
  bool captchaRequired = false;
  bool _restorePending = false;
  int _sessionGeneration = 0;
  Future<void>? _pendingRevocation;
  UpdateGate? blockingGate;
  String? installedVersion;
  StartupUpdateController? startupUpdate;
  WorkspaceOfflineState _offlineState = WorkspaceOfflineState.online;
  String? _offlineMessage;
  bool _offlineReauthNeeded = false;
  String? _reauthAccountHint;
  RouteChoice? _reauthTargetRoute;

  // Memoize the account-bound NativeMirrorService so unrelated rebuilds
  // (such as UpdateGate resolving) preserve identical service identity and
  // avoid tearing down ReminderScope or resetting open pages.
  MirrorService? _cachedBoundLiveService;
  MirrorService? _cachedSourceLiveService;
  String? _cachedBoundAccount;
  bool? _cachedOfflineFastPath;

  void _resetBoundLiveService() {
    _cachedBoundLiveService = null;
    _cachedSourceLiveService = null;
    _cachedBoundAccount = null;
    _cachedOfflineFastPath = null;
  }

  MirrorService _resolveWorkspaceService() {
    if (widget.liveService is! NativeMirrorService) return widget.liveService;
    final account = session?.account;
    final fastPath = _offlineState != WorkspaceOfflineState.online;
    if (_cachedBoundLiveService != null &&
        identical(_cachedSourceLiveService, widget.liveService) &&
        _cachedBoundAccount == account &&
        _cachedOfflineFastPath == fastPath) {
      return _cachedBoundLiveService!;
    }
    _cachedSourceLiveService = widget.liveService;
    _cachedBoundAccount = account;
    _cachedOfflineFastPath = fastPath;
    return _cachedBoundLiveService = NativeMirrorService(
      expectedAccount: account,
      offlineFastPath: fastPath,
    );
  }

  @override
  void initState() {
    super.initState();
    final hint = widget.initialSessionHint;
    if (hint != null &&
        !_preferences.explicitSignOut &&
        !_preferences.readFailed) {
      session = hint.toPlaceholderSession();
      stage = _Stage.signedIn;
      _offlineState = WorkspaceOfflineState.syncing;
    }
    // Let the first frame paint before touching JNI/Keystore/network work.
    final updates = widget.startupUpdates;
    if (updates != null) startupUpdate = StartupUpdateController(updates);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      restore();
      startupUpdate?.checkOnce();
    });
    checkUpdateGate();
  }

  @override
  void dispose() {
    startupUpdate?.dispose();
    super.dispose();
  }

  /// 最低版本门禁失败或不可达时放行；仅命中最低 build 时立即拦截，不阻塞冷启动首屏。
  Future<void> checkUpdateGate() async {
    final loader = widget.loadUpdateGate;
    if (loader == null) return;
    final gateFuture = loader().catchError((Object _) => null);
    final infoFuture = PackageInfo.fromPlatform().then<PackageInfo?>(
      (info) => info,
      onError: (Object _) => null,
    );
    final gate = await gateFuture;
    if (!mounted) return;
    final info = await infoFuture;
    final label = info == null ? null : '${info.version} (${info.buildNumber})';
    final build = info == null ? null : int.tryParse(info.buildNumber);
    if (!mounted) return;
    setState(() {
      installedVersion = label;
      blockingGate = gate != null && build != null && gate.blocks(build)
          ? gate
          : null;
    });
  }

  Future<void> retryPreferences() async {
    if (!mounted || stage == _Stage.restoring) return;
    setState(() => stage = _Stage.restoring);
    await _preferences.restore();
    if (mounted) await restore();
  }

  Future<void> restore() async {
    if (!mounted || _restorePending) return;
    _restorePending = true;
    final generation = ++_sessionGeneration;
    final inCachedWorkspace =
        stage == _Stage.signedIn &&
        _offlineState != WorkspaceOfflineState.online;
    setState(() {
      if (inCachedWorkspace) {
        _offlineState = WorkspaceOfflineState.syncing;
        _offlineMessage = null;
        _offlineReauthNeeded = false;
      } else {
        stage = _Stage.restoring;
      }
    });
    try {
      await _restoreSession(
        generation: generation,
        inCachedWorkspace: inCachedWorkspace,
      );
    } finally {
      if (generation == _sessionGeneration) _restorePending = false;
    }
  }

  Future<void> _awaitPendingRevocation() async {
    final pending = _pendingRevocation;
    if (pending != null) {
      await pending;
      if (identical(_pendingRevocation, pending)) {
        _pendingRevocation = null;
      }
    }
  }

  bool _isSessionCurrent(int generation) =>
      mounted && generation == _sessionGeneration;

  Future<void> _restoreSession({
    required int generation,
    bool inCachedWorkspace = false,
  }) async {
    if (_pendingRevocation != null) {
      await _awaitPendingRevocation();
      if (!_isSessionCurrent(generation)) return;
    }
    if (_preferences.readFailed) {
      setState(() {
        stage = _Stage.signedOut;
        session = null;
        captchaRequired = false;
        _offlineState = WorkspaceOfflineState.online;
        message = '未能读取本机设置，已停止自动恢复。请重新读取设置，或选择路线后手动登录。';
      });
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
      final result = await widget.liveService.setRoute(route);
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
      setState(() {
        stage = _Stage.signedOut;
        session = null;
        message = null;
        captchaRequired = false;
        _offlineState = WorkspaceOfflineState.online;
      });
      return;
    }
    if (!inCachedWorkspace) {
      setState(() {
        stage = _Stage.restoring;
        message = null;
      });
    }
    try {
      final response = await widget.liveService.restoreSession();
      if (!_isSessionCurrent(generation)) return;
      if (response.state == SessionState.signedIn) {
        _persistHint(response);
        setState(() {
          session = response;
          stage = _Stage.signedIn;
          _offlineState = WorkspaceOfflineState.online;
          _offlineMessage = null;
          _offlineReauthNeeded = false;
        });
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
        setState(() {
          _offlineState = WorkspaceOfflineState.offline;
          _offlineReauthNeeded = true;
          _offlineMessage = response.state == SessionState.captchaRequired
              ? '需要验证码登录，当前显示离线缓存'
              : '登录已过期，当前显示离线缓存';
        });
        return;
      }
      setState(() {
        session = null;
        stage = _Stage.signedOut;
        captchaRequired = response.state == SessionState.captchaRequired;
        message = captchaRequired
            ? '学校要求验证码，请重新登录并完成页面中的验证码挑战。'
            : response.failure == null
            ? null
            : failureMessage(response.failure);
      });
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
      setState(() {
        _offlineState = WorkspaceOfflineState.offline;
        _offlineReauthNeeded = false;
        _offlineMessage = reason;
      });
    } else {
      setState(() {
        session = null;
        stage = _Stage.restoreFailed;
        message = reason;
      });
    }
  }

  void _persistHint(SessionResponse response) {
    if (widget.liveService is! NativeMirrorService) return;
    final account = response.account;
    if (account == null || account.isEmpty) return;
    unawaited(
      OfflineCacheStore.shared.saveSessionHint(
        OfflineSessionHint(
          account: account,
          name: response.name,
          route: response.route,
        ),
      ),
    );
  }

  Future<void> signOut() async {
    // Recorded and applied to UI immediately so a slow in-flight school read
    // can never trap the user inside the workspace. Backend revocation still
    // runs to completion and serializes ahead of any subsequent login/restore.
    _sessionGeneration++;
    _restorePending = false;
    _resetBoundLiveService();
    SessionMemoryCache.shared.clearAll();
    final saved = _preferences.setExplicitSignOut(true);
    ServiceHealthTracker.shared.clear();
    if (widget.liveService is NativeMirrorService) {
      unawaited(OfflineCacheStore.shared.clearSessionHint());
    }
    final revoking = widget.liveService.signOut().then<void>(
      (_) {},
      onError: (Object _) {},
    );
    _pendingRevocation = revoking;
    if (mounted) {
      setState(() {
        session = null;
        stage = _Stage.signedOut;
        captchaRequired = false;
        message = null;
        _reauthAccountHint = null;
        _reauthTargetRoute = null;
        _offlineState = WorkspaceOfflineState.online;
        _offlineMessage = null;
        _offlineReauthNeeded = false;
      });
    }
    await saved;
  }

  /// Returns to [LoginPage] without wiping saved credentials or setting
  /// [AppPreferences.explicitSignOut], so an expired session or route switch
  /// can be completed in one tap with pre-filled Keystore credentials.
  Future<void> reauthenticate({
    String? reason,
    RouteChoice? targetRoute,
    String? accountHint,
  }) async {
    final generation = ++_sessionGeneration;
    _restorePending = false;
    _resetBoundLiveService();
    SessionMemoryCache.shared.clearAll();
    ServiceHealthTracker.shared.clear();
    final nextAccount = accountHint ?? session?.account;
    if (targetRoute != null) {
      await _preferences.setRouteMode(targetRoute.name);
      try {
        await widget.liveService.setRoute(targetRoute);
      } catch (_) {}
    }
    if (!_isSessionCurrent(generation)) return;
    setState(() {
      session = null;
      stage = _Stage.signedOut;
      captchaRequired = false;
      _reauthAccountHint = nextAccount;
      _reauthTargetRoute = targetRoute;
      _offlineState = WorkspaceOfflineState.online;
      _offlineMessage = null;
      _offlineReauthNeeded = false;
      message = reason ?? '学校会话已过期，已自动填入记住的账号密码，请重新登录。';
    });
  }

  void signedIn(SessionResponse response) {
    _sessionGeneration++;
    _restorePending = false;
    _resetBoundLiveService();
    ServiceHealthTracker.shared.clear();
    unawaited(_preferences.setExplicitSignOut(false));
    _persistHint(response);
    setState(() {
      session = response;
      stage = _Stage.signedIn;
      captchaRequired = false;
      message = null;
      _reauthAccountHint = null;
      _reauthTargetRoute = null;
      _offlineState = WorkspaceOfflineState.online;
      _offlineMessage = null;
      _offlineReauthNeeded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gate = blockingGate;
    if (gate != null) {
      return ginkgoApp(
        preferences: _preferences,
        home: UpdateRequiredPage(
          gate: gate,
          installedVersion: installedVersion,
          onRetry: checkUpdateGate,
        ),
      );
    }
    return switch (stage) {
      _Stage.restoring => ginkgoApp(
        preferences: _preferences,
        home: const StartupPage(),
      ),
      _Stage.restoreFailed => ginkgoApp(
        preferences: _preferences,
        home: SessionRecoveryPage(
          message: message,
          onRetry: restore,
          onLogin: () {
            _sessionGeneration++;
            _restorePending = false;
            setState(() {
              stage = _Stage.signedOut;
              captchaRequired = false;
              message = null;
            });
          },
        ),
      ),
      _Stage.demo => GinkgoApp(
        preferences: _preferences,
        service: widget.demoService,
        platformActions: nativePlatformActions,
        startupUpdate: startupUpdate,
        onSignOut: () async {
          _sessionGeneration++;
          _restorePending = false;
          setState(() => stage = _Stage.signedOut);
        },
      ),
      _Stage.signedOut => ginkgoApp(
        preferences: _preferences,
        startupUpdate: startupUpdate,
        home: LoginPage(
          service: widget.liveService,
          initialMessage: message,
          initialCaptcha: captchaRequired,
          initialAccountHint: _reauthAccountHint,
          initialRoute: _reauthTargetRoute,
          onRetryPreferences: _preferences.readFailed ? retryPreferences : null,
          beforeSessionAction: _awaitPendingRevocation,
          challengeGateway:
              widget.challengeGateway ??
              (widget.liveService is NativeMirrorService
                  ? const NativeAuthChallengeGateway()
                  : null),
          savedCredential: ServiceCapabilities.resolve(
            widget.liveService,
          ).savedCredential,
          onSignedIn: signedIn,
          onDemo: () {
            _sessionGeneration++;
            _restorePending = false;
            setState(() {
              stage = _Stage.demo;
              captchaRequired = false;
              message = null;
            });
          },
        ),
      ),
      _Stage.signedIn => GinkgoApp(
        preferences: _preferences,
        platformActions: nativePlatformActions,
        service: _resolveWorkspaceService(),
        startupUpdate: startupUpdate,
        accountName: session?.name ?? session?.account,
        accountId: session?.account,
        route: session?.route,
        offlineState: _offlineState,
        offlineMessage: _offlineMessage,
        onRetryRestore: _offlineReauthNeeded
            ? () => reauthenticate(reason: _offlineMessage)
            : restore,
        onSignOut: signOut,
        onReauthenticate: reauthenticate,
      ),
    };
  }
}
