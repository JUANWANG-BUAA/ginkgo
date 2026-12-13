import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:ginkgo_mirror/application/external_links.dart';
import 'package:ginkgo_mirror/platform/external_links.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/design/ginkgo_theme.dart';
import 'package:ginkgo_mirror/application/startup_update_controller.dart';
import 'package:ginkgo_mirror/widgets/top_bounce_scroll_physics.dart';
import 'package:ginkgo_mirror/features/settings/startup_update_hint.dart';
import 'package:ginkgo_mirror/application/task_storage_scope.dart';
import 'package:ginkgo_mirror/infrastructure/task_storage.dart';

/// Ensures [CupertinoSliverRefreshControl] works on Android (where Flutter's
/// default [CupertinoScrollBehavior] falls back to [ClampingScrollPhysics] and
/// blocks negative overscroll) while honoring reduced-motion accessibility.
class GinkgoScrollBehavior extends CupertinoScrollBehavior {
  const GinkgoScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const ClampingScrollPhysics();
    }
    return const AlwaysScrollableScrollPhysics(
      parent: TopBounceScrollPhysics(),
    );
  }
}

Widget ginkgoApp({
  required Widget home,
  Brightness? brightness,
  AppPreferences? preferences,
  StartupUpdateController? startupUpdate,
  ExternalLinkLauncher externalLinkLauncher = launchExternalLink,
}) {
  final settings = preferences ?? AppPreferences.shared;
  return ListenableBuilder(
    listenable: settings,
    builder: (context, _) => TaskStorageScope(
      resolve: localTasksStorageRoot,
      child: AppPreferencesScope(
        preferences: settings,
        child: ExternalLinkScope(
          launcher: externalLinkLauncher,
          child: CupertinoApp(
            title: 'Ginkgo',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const GinkgoScrollBehavior(),
            locale: const Locale('zh', 'CN'),
            supportedLocales: const [Locale('zh', 'CN')],
            localizationsDelegates: [
              ...GlobalCupertinoLocalizations.delegates,
              GlobalMaterialLocalizations.delegate,
            ],
            theme: ginkgoTheme(
              brightness ?? settings.appearance.brightness,
              settings.accent.color,
            ),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: settings.textSize == 1
                      ? media.textScaler
                      : TextScaler.linear(
                          media.textScaler.scale(14) / 14 * settings.textSize,
                        ),
                  disableAnimations:
                      media.disableAnimations || settings.reduceMotion,
                ),
                child: child!,
              );
            },
            home: startupUpdate == null
                ? home
                : StartupUpdateHint(controller: startupUpdate, child: home),
          ),
        ),
      ),
    ),
  );
}

/// Minimal fallback UI shown if native runtime initialization throws during
/// cold startup before [GinkgoRoot] mounts.
Widget ginkgoStartupFailureApp({required VoidCallback onRetry}) => CupertinoApp(
  home: CupertinoPageScaffold(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('本地服务启动失败，请重试'),
          CupertinoButton(onPressed: onRetry, child: const Text('重新启动')),
        ],
      ),
    ),
  ),
);
