import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/app/ginkgo_app.dart' show ginkgoStartupFailureApp;
import 'package:ginkgo_mirror/app/ginkgo_session_shell.dart';
import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/application/contracts.dart' show SessionResponse;
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/school_rules.dart';
import 'package:ginkgo_mirror/infrastructure/display_preferences_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/maintenance_service.dart';
import 'package:ginkgo_mirror/infrastructure/mirror_runtime.dart';
import 'package:ginkgo_mirror/infrastructure/native_auth_challenge.dart';
import 'package:ginkgo_mirror/infrastructure/native_platform_actions.dart';
import 'package:ginkgo_mirror/infrastructure/native_school_rules.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/platform/update_gate.dart';
import 'package:ginkgo_mirror/platform/desktop_update.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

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
    await Future.wait<void>([prefsFuture, initializeMirrorRuntime()]);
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        WidgetsBinding.instance.waitUntilFirstFrameRasterized.then(
          (_) => DesktopUpdate.acknowledge(),
        ),
      );
    });
  } catch (_) {
    runApp(ginkgoStartupFailureApp(onRetry: main));
  }
}

/// Chooses between the real-account session and the explicit offline demo.
/// The workspace itself stays a plain widget so page tests can inject a fake
/// service without touching Rust or a keychain.
class GinkgoRoot extends StatelessWidget {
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

  static MirrorService _bindWorkspaceService(
    MirrorService source, {
    required String? account,
    required bool offlineFastPath,
  }) {
    if (source is! NativeMirrorService) return source;
    return NativeMirrorService(
      expectedAccount: account,
      offlineFastPath: offlineFastPath,
    );
  }

  void _persistSessionHint(SessionResponse response) {
    if (liveService is! NativeMirrorService) return;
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

  Future<void> _clearSessionHint(String? account) async {
    if (liveService is! NativeMirrorService) return;
    await Future.wait([
      OfflineCacheStore.shared.clearSessionHint(),
      if (account != null && account.trim().isNotEmpty)
        LocalFeatureFileStore.shared.clearGradeIndicators(account.trim()),
    ]);
  }

  @override
  Widget build(BuildContext context) => GinkgoSessionShell(
    liveService: liveService,
    demoService: demoService,
    platformActions: nativePlatformActions,
    preferences: preferences,
    initialPlaceholderSession: initialSessionHint?.toPlaceholderSession(),
    loadUpdateGate: loadUpdateGate,
    startupUpdates: startupUpdates,
    challengeGateway:
        challengeGateway ??
        (liveService is NativeMirrorService
            ? const NativeAuthChallengeGateway()
            : null),
    bindWorkspaceService: _bindWorkspaceService,
    onPersistSessionHint: _persistSessionHint,
    onClearSessionHint: _clearSessionHint,
  );
}
