import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';

import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

/// Restored tabs can be the first screen a user sees. Keep the navigation
/// subtree mounted across status changes. Today has its own diagnostic strip.
class WorkspaceConnectionFrame extends StatelessWidget {
  const WorkspaceConnectionFrame({
    super.key,
    required this.destination,
    required this.child,
  });

  final String destination;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (destination == 'today') return child;
    final scope = SessionReauthScope.scopeOf(context);
    final state = scope?.offlineState ?? WorkspaceOfflineState.online;
    final visible = state != WorkspaceOfflineState.online;
    final avoidTrafficLights =
        visible &&
        defaultTargetPlatform == TargetPlatform.macOS &&
        DesktopContentScope.maybeOf(context)?.sidebarCollapsed == true;
    final restoring = state == WorkspaceOfflineState.syncing;
    final reason = scope?.offlineMessage;
    final message = restoring
        ? '离线缓存 · 正在恢复连接…'
        : reason == null || reason.isEmpty
        ? '离线缓存 · 暂未连接学校网络'
        : reason.contains('离线缓存')
        ? reason
        : '离线缓存 · $reason';
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: SafeArea(
        top: visible,
        bottom: false,
        left: visible,
        right: visible,
        minimum: avoidTrafficLights
            ? const EdgeInsets.only(top: GinkgoSpacing.desktopTrafficLightInset)
            : EdgeInsets.zero,
        child: Column(
          children: [
            if (visible)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: GinkgoSpacing.edgeInsetsPage,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: GinkgoButtonTokens.minTarget.height,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          restoring
                              ? CupertinoIcons.arrow_2_circlepath
                              : CupertinoIcons.wifi_slash,
                          size: GinkgoSpacing.base,
                          color: AppleDesign.statusPending.resolveFrom(context),
                        ),
                        const SizedBox(width: GinkgoSpacing.sm),
                        Expanded(
                          child: Text(
                            message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GinkgoTypography.footnote.copyWith(
                              color: CupertinoColors.label.resolveFrom(context),
                            ),
                          ),
                        ),
                        if (!restoring && scope?.onRetryRestore != null)
                          CupertinoButton(
                            minimumSize: GinkgoButtonTokens.minTarget,
                            padding: EdgeInsets.zero,
                            onPressed: scope!.onRetryRestore,
                            child: Text(
                              scope.restoreLabel,
                              style: GinkgoTypography.footnote.copyWith(
                                color: CupertinoTheme.of(context).primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(key: const ValueKey('workspace-page'), child: child),
          ],
        ),
      ),
    );
  }
}
