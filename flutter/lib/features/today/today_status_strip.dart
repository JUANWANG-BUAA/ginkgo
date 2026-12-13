import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/verified_route_label.dart';

/// Compact single-line status bar at the top of TodayPage: keeps next-course
/// and first-deadline above the fold on compact phones while surfacing active
/// sync progress, verified route and one-tap live endpoint status.
class TodayStatusStrip extends StatelessWidget {
  const TodayStatusStrip({
    super.key,
    required this.demo,
    this.accountId,
    required this.loadingLabels,
    required this.readySections,
    required this.errorSections,
    required this.routeRevision,
    this.captivePortal = false,
    this.onOpenWifiSettings,
    this.verifiedRoute,
    this.tracker,
    this.onOpenDiagnostics,
  });

  final bool demo;
  final String? accountId;
  final List<String> loadingLabels;
  final int readySections;
  final int errorSections;
  final int routeRevision;
  final bool captivePortal;
  final Future<bool> Function()? onOpenWifiSettings;
  final VerifiedRouteGateway? verifiedRoute;
  final ServiceHealthTracker? tracker;
  final VoidCallback? onOpenDiagnostics;

  @override
  Widget build(BuildContext context) {
    final health = tracker ?? ServiceHealthTracker.shared;
    final reauthScope = SessionReauthScope.scopeOf(context);
    final reauth = reauthScope?.onReauthenticate;
    final offlineState = reauthScope?.offlineState ?? WorkspaceOfflineState.online;
    final offlineMessage = reauthScope?.offlineMessage;
    final retryRestore = reauthScope?.onRetryRestore;
    return ListenableBuilder(
      listenable: health,
      builder: (context, _) {
        final inFlightNames = <String>{
          ...loadingLabels,
          for (final item in health.loadingSnapshots) item.endpoint.title,
        }.toList(growable: false);
        final isSyncing =
            inFlightNames.isNotEmpty ||
            offlineState == WorkspaceOfflineState.syncing;
        final isOffline =
            !isSyncing && offlineState == WorkspaceOfflineState.offline;
        final sessionExpired = !isSyncing && !isOffline && health.hasSessionExpired;
        final issues = errorSections > health.degradedCount
            ? errorSections
            : health.degradedCount;
        final healthy = health.healthyCount > readySections
            ? health.healthyCount
            : readySections;
        final offlineSyncing = offlineState == WorkspaceOfflineState.syncing;
        if (!offlineSyncing &&
            !captivePortal &&
            !isOffline &&
            !sessionExpired &&
            issues == 0) {
          return const SizedBox.shrink();
        }

        final (icon, color, headline) = isSyncing
            ? (
                null,
                CupertinoTheme.of(context).primaryColor,
                offlineState == WorkspaceOfflineState.syncing &&
                        inFlightNames.isEmpty
                    ? '离线缓存 · 正在恢复连接…'
                    : '正在同步 ${inFlightNames.first}'
                          '${inFlightNames.length > 1 ? ' 等 ${inFlightNames.length} 项' : ''}…',
              )
            : captivePortal
            ? (
                CupertinoIcons.wifi_exclamationmark,
                AppleDesign.statusPending.resolveFrom(context),
                '校园 Wi-Fi 尚未登录认证，请前往认证或切流量',
              )
            : isOffline
            ? (
                CupertinoIcons.wifi_slash,
                AppleDesign.statusPending.resolveFrom(context),
                offlineMessage ?? '离线缓存 · 暂未连接学校网络',
              )
            : sessionExpired && reauth != null
            ? (
                CupertinoIcons.lock_rotation_open,
                AppleDesign.statusDanger.resolveFrom(context),
                '学校会话已失效，点此重新登录',
              )
            : issues > 0
            ? (
                CupertinoIcons.exclamationmark_circle_fill,
                AppleDesign.statusPending.resolveFrom(context),
                '$healthy 项可用 · $issues 项接口异常',
              )
            : (
                CupertinoIcons.checkmark_circle_fill,
                AppleDesign.statusSuccess.resolveFrom(context),
                demo
                    ? '离线演示已就绪'
                    : healthy > 0
                    ? '接口正常 ($healthy)'
                    : '工作台已就绪',
              );

        final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
        final primaryTap = captivePortal && onOpenWifiSettings != null
            ? () => onOpenWifiSettings!()
            : isOffline && retryRestore != null
            ? () => retryRestore()
            : sessionExpired && reauth != null
            ? () => reauth(accountHint: accountId)
            : onOpenDiagnostics;
        final routeMode = AppPreferencesScope.of(context).routeMode;
        final showRouteSwitch =
            !demo &&
            !isSyncing &&
            !captivePortal &&
            !sessionExpired &&
            (isOffline || issues > 0) &&
            reauth != null;
        final alternateRoute = routeMode == 'webVpn'
            ? RouteChoice.direct
            : RouteChoice.webVpn;
        final alternateShortLabel = alternateRoute == RouteChoice.direct
            ? '切直连'
            : '切 WebVPN';
        final alternateTitle = alternateRoute == RouteChoice.direct
            ? '仅直连'
            : '仅 WebVPN';
        final trailingLabel = captivePortal && onOpenWifiSettings != null
            ? '去认证'
            : isOffline && retryRestore != null
            ? reauthScope!.restoreLabel
            : sessionExpired && reauth != null
            ? '重新登录'
            : onOpenDiagnostics != null
            ? '接口状态'
            : null;
        final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
        final surface = CupertinoColors.secondarySystemGroupedBackground
            .resolveFrom(context);
        final borderTint = (issues > 0 || sessionExpired)
            ? color.withValues(alpha: dark ? 0.45 : 0.35)
            : CupertinoColors.separator
                  .resolveFrom(context)
                  .withValues(alpha: dark ? 0.5 : 0.45);
        return Padding(
          padding: GinkgoSpacing.edgeInsetsPage,
          child: GestureDetector(
            key: const Key('today-open-diagnostics'),
            behavior: HitTestBehavior.opaque,
            onTap: primaryTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                border: Border.all(color: borderTint, width: 0.75),
                boxShadow: dark
                    ? null
                    : [
                        BoxShadow(
                          color: color.withValues(alpha: 0.08),
                          blurRadius: GinkgoSpacing.sm,
                          offset: const Offset(0, GinkgoSpacing.opticalIconInset),
                        ),
                      ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GinkgoSpacing.md,
                  vertical: GinkgoSpacing.sm,
                ),
                child: Row(
                  children: [
                    if (isSyncing)
                      const GinkgoActivity(size: GinkgoSpacing.md)
                    else
                      Icon(icon, color: color, size: GinkgoSpacing.pageInset),
                    const SizedBox(width: GinkgoSpacing.small),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: DefaultTextStyle(
                          style: GinkgoTypography.footnote.copyWith(
                            color: secondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  headline,
                                  style: GinkgoTypography.footnote.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: issues > 0 || sessionExpired
                                        ? color
                                        : CupertinoColors.label.resolveFrom(
                                            context,
                                          ),
                                  ),
                                ),
                              ),
                              if (verifiedRoute != null) ...[
                                Text(' · ', style: TextStyle(color: secondary)),
                                Flexible(
                                  child: VerifiedRouteLabel(
                                    gateway: verifiedRoute!,
                                    revision: routeRevision,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (showRouteSwitch) ...[
                      const SizedBox(width: GinkgoSpacing.sm),
                      GestureDetector(
                        key: const Key('today-switch-route-action'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => reauth(
                          targetRoute: alternateRoute,
                          accountHint: accountId,
                          reason:
                              '已切至$alternateTitle，已保留记住的账号密码，轻点登录即可重连。',
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: dark ? 0.22 : 0.12),
                            borderRadius: BorderRadius.circular(
                              GinkgoRadii.pill,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: GinkgoSpacing.sm,
                              vertical: GinkgoSpacing.xs,
                            ),
                            child: Text(
                              alternateShortLabel,
                              style: GinkgoTypography.caption.copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (trailingLabel != null) ...[
                      const SizedBox(width: GinkgoSpacing.sm),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: CupertinoTheme.of(
                            context,
                          ).primaryColor.withValues(alpha: dark ? 0.2 : 0.1),
                          borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.sm,
                            vertical: GinkgoSpacing.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                trailingLabel,
                                style: GinkgoTypography.caption.copyWith(
                                  color: CupertinoTheme.of(context).primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Icon(
                                CupertinoIcons.chevron_forward,
                                size: GinkgoSpacing.md,
                                color: CupertinoTheme.of(context).primaryColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
