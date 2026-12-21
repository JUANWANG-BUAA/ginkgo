import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:ginkgo_mirror/app/ginkgo_app.dart' show ginkgoApp;
import 'package:ginkgo_mirror/app/ginkgo_session_controller.dart';
import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/application/contracts.dart' show SessionResponse;
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/application/startup_update_controller.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/auth/session_recovery_page.dart';
import 'package:ginkgo_mirror/platform/update_gate.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/startup_page.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell.dart' show GinkgoApp;

export 'package:ginkgo_mirror/app/ginkgo_session_controller.dart'
    show GinkgoSessionStage, WorkspaceServiceBinder;

/// Root widget shell connecting [GinkgoSessionController], startup update
/// checks, and the minimum-build [UpdateGate] to the top-level stage views.
class GinkgoSessionShell extends StatefulWidget {
  const GinkgoSessionShell({
    super.key,
    required this.liveService,
    required this.demoService,
    required this.platformActions,
    this.preferences,
    this.initialPlaceholderSession,
    this.loadUpdateGate,
    this.startupUpdates,
    this.challengeGateway,
    this.bindWorkspaceService,
    this.onPersistSessionHint,
    this.onClearSessionHint,
  });

  final MirrorService liveService;
  final MirrorService demoService;
  final PlatformActions platformActions;
  final AppPreferences? preferences;
  final SessionResponse? initialPlaceholderSession;
  final Future<UpdateGate?> Function()? loadUpdateGate;
  final MaintenanceService? startupUpdates;
  final AuthChallengeGateway? challengeGateway;
  final WorkspaceServiceBinder? bindWorkspaceService;
  final ValueChanged<SessionResponse>? onPersistSessionHint;
  final Future<void> Function(String? account)? onClearSessionHint;

  @override
  State<GinkgoSessionShell> createState() => _GinkgoSessionShellState();
}

class _GinkgoSessionShellState extends State<GinkgoSessionShell> {
  AppPreferences get _preferences =>
      widget.preferences ?? AppPreferences.shared;

  late final GinkgoSessionController _controller;
  UpdateGate? blockingGate;
  String? installedVersion;
  StartupUpdateController? startupUpdate;

  @override
  void initState() {
    super.initState();
    _controller = GinkgoSessionController(
      liveService: widget.liveService,
      preferences: _preferences,
      initialPlaceholderSession: widget.initialPlaceholderSession,
      bindWorkspaceService: widget.bindWorkspaceService,
      onPersistSessionHint: widget.onPersistSessionHint,
      onClearSessionHint: widget.onClearSessionHint,
    );
    // Let the first frame paint before touching JNI/Keystore/network work.
    final updates = widget.startupUpdates;
    if (updates != null) startupUpdate = StartupUpdateController(updates);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.restore();
      startupUpdate?.checkOnce();
    });
    checkUpdateGate();
  }

  @override
  void didUpdateWidget(covariant GinkgoSessionShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.updateDependencies(
      liveService: widget.liveService,
      preferences: _preferences,
      bindWorkspaceService: widget.bindWorkspaceService,
      onPersistSessionHint: widget.onPersistSessionHint,
      onClearSessionHint: widget.onClearSessionHint,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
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
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => switch (_controller.stage) {
        GinkgoSessionStage.restoring => ginkgoApp(
          preferences: _preferences,
          home: const StartupPage(),
        ),
        GinkgoSessionStage.restoreFailed => ginkgoApp(
          preferences: _preferences,
          home: SessionRecoveryPage(
            message: _controller.message,
            onRetry: _controller.restore,
            onLogin: _controller.fallbackToLogin,
          ),
        ),
        GinkgoSessionStage.demo => GinkgoApp(
          preferences: _preferences,
          service: widget.demoService,
          platformActions: widget.platformActions,
          startupUpdate: startupUpdate,
          onSignOut: _controller.exitDemo,
        ),
        GinkgoSessionStage.signedOut => ginkgoApp(
          preferences: _preferences,
          startupUpdate: startupUpdate,
          home: LoginPage(
            service: widget.liveService,
            initialMessage: _controller.message,
            initialCaptcha: _controller.captchaRequired,
            initialAccountHint: _controller.reauthAccountHint,
            initialRoute: _controller.reauthTargetRoute,
            onRetryPreferences: _preferences.readFailed
                ? _controller.retryPreferences
                : null,
            beforeSessionAction: _controller.awaitPendingRevocation,
            challengeGateway: widget.challengeGateway,
            savedCredential: ServiceCapabilities.resolve(widget.liveService)
                .savedCredential,
            onSignedIn: _controller.signedIn,
            onDemo: _controller.enterDemo,
          ),
        ),
        GinkgoSessionStage.signedIn => GinkgoApp(
          preferences: _preferences,
          platformActions: widget.platformActions,
          service: _controller.resolveWorkspaceService(),
          startupUpdate: startupUpdate,
          accountName:
              _controller.session?.name ?? _controller.session?.account,
          accountId: _controller.session?.account,
          route: _controller.session?.route,
          offlineState: _controller.offlineState,
          offlineMessage: _controller.offlineMessage,
          offlineReauthNeeded: _controller.offlineReauthNeeded,
          onRetryRestore: _controller.offlineReauthNeeded
              ? () => _controller.reauthenticate(
                  reason: _controller.offlineMessage,
                )
              : _controller.restore,
          onSignOut: _controller.signOut,
          onReauthenticate: _controller.reauthenticate,
        ),
      },
    );
  }
}
