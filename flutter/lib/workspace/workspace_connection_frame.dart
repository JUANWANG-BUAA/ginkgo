import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/workspace/workspace_types.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell_controller.dart'
    show WorkspaceShell;

import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_button.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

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
            GinkgoReveal(
              visible: visible,
              child: Semantics(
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
                          GinkgoActionButton(
                            label: scope!.restoreLabel,
                            icon: CupertinoIcons.arrow_clockwise,
                            variant: GinkgoButtonVariant.ghost,
                            onPressed: scope.onRetryRestore,
                          ),
                      ],
                    ),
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

/// A tab's initial route builder lives as long as its keyed Navigator. The
/// navigator can move between desktop and mobile, so the builder must not
/// capture either shell's State. Resolve actions from the currently mounted
/// shell, including after a second resize with a detail route still open.
class WorkspacePageScope extends InheritedWidget {
  const WorkspacePageScope({
    super.key,
    required this.configuration,
    required this.buildRoot,
    required super.child,
  });

  final WorkspaceShell configuration;
  final Widget Function(BuildContext, WorkspaceDestination) buildRoot;

  static WidgetBuilder builderFor(WorkspaceDestination destination) =>
      (context) => context
          .dependOnInheritedWidgetOfExactType<WorkspacePageScope>()!
          .buildRoot(context, destination);

  @override
  bool updateShouldNotify(WorkspacePageScope oldWidget) =>
      buildRoot != oldWidget.buildRoot ||
      configuration != oldWidget.configuration;
}
