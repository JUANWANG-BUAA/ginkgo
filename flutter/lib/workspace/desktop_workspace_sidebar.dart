import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

/// 品牌区与侧栏条目：桌面壳的静态与轻交互部分，不持有导航状态。
Widget workspaceBrandIdentity(
  BuildContext context, {
  required String? accountName,
  required bool isDemo,
  VoidCallback? onCollapseSidebar,
}) {
  final account = accountName?.trim();
  final state = SessionReauthScope.scopeOf(context)?.offlineState;
  final status = isDemo
      ? '离线演示'
      : switch (state) {
          WorkspaceOfflineState.syncing => '正在同步',
          WorkspaceOfflineState.offline => '离线缓存',
          _ => null,
        };
  final subtitle = [
    ?status,
    if (account != null && account.isNotEmpty) account,
  ].join(' · ');
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.4;
  final accountLabel = Text(
    subtitle.isEmpty ? '校园工作台' : subtitle,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: GinkgoTypography.caption.copyWith(
      color: CupertinoColors.secondaryLabel.resolveFrom(context),
    ),
  );
  return Padding(
    padding: GinkgoSpacing.edgeInsetsDesktopBrand,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const GinkgoBrandBadge(size: GinkgoLayout.desktopBrandBadgeSize),
            const SizedBox(width: GinkgoSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Ginkgo',
                      style: GinkgoTypography.body.copyWith(
                        color: CupertinoColors.label.resolveFrom(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!large) ...[
                    const SizedBox(height: GinkgoSpacing.opticalIconInset),
                    accountLabel,
                  ],
                ],
              ),
            ),
            if (onCollapseSidebar != null)
              GinkgoIconButton(
                buttonKey: const Key('desktop-sidebar-collapse'),
                icon: CupertinoIcons.sidebar_left,
                label: defaultTargetPlatform == TargetPlatform.macOS
                    ? '收起侧栏 (⌘\\)'
                    : '收起侧栏 (Ctrl+\\)',
                variant: GinkgoIconButtonVariant.ghost,
                onPressed: onCollapseSidebar,
              ),
          ],
        ),
        if (large) accountLabel,
      ],
    ),
  );
}

Widget workspaceSidebarSearchTrigger(
  BuildContext context, {
  required VoidCallback onPressed,
}) => _SidebarSearchTrigger(onPressed: onPressed);

class _SidebarSearchTrigger extends StatefulWidget {
  const _SidebarSearchTrigger({required this.onPressed});
  final VoidCallback onPressed;

  @override
  State<_SidebarSearchTrigger> createState() => _SidebarSearchTriggerState();
}

class _SidebarSearchTriggerState extends State<_SidebarSearchTrigger> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final shortcut = defaultTargetPlatform == TargetPlatform.macOS
        ? '⌘K'
        : 'Ctrl+K';
    final accent = CupertinoTheme.of(context).primaryColor;
    final surface = GinkgoColors.secondaryGroupedBackground.resolveFrom(
      context,
    );
    return Padding(
      padding: GinkgoSpacing.edgeInsetsDesktopSidebarSearch,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: CupertinoButton(
          key: const Key('desktop-sidebar-command-trigger'),
          padding: EdgeInsets.zero,
          onFocusChange: (value) => setState(() => _focused = value),
          minimumSize: const Size.square(GinkgoSpacing.touchTarget),
          onPressed: widget.onPressed,
          child: AnimatedContainer(
            duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
            curve: GinkgoMotion.decelerate,
            decoration: BoxDecoration(
              color: _hovered
                  ? Color.alphaBlend(accent.withValues(alpha: 0.05), surface)
                  : surface,
              borderRadius: BorderRadius.circular(GinkgoRadii.button),
              border: Border.all(
                color: _focused
                    ? accent
                    : GinkgoSurfaceTokens.borderColor(
                        context,
                        emphasized: _hovered,
                      ),
                width: GinkgoSpacing.hairline,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GinkgoSpacing.medium,
                vertical: GinkgoSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.search,
                    size: GinkgoIconTokens.glyphMd,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                  const SizedBox(width: GinkgoSpacing.sm),
                  Expanded(
                    child: Text(
                      '快速跳转…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.footnote.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ),
                  if (MediaQuery.textScalerOf(context)
                          .scale(GinkgoTypography.caption.fontSize!) <=
                      GinkgoSpacing.base)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(GinkgoSpacing.xs),
                        color: CupertinoColors.tertiarySystemFill.resolveFrom(
                          context,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.compact,
                          vertical: GinkgoSpacing.opticalIconInset,
                        ),
                        child: Text(
                          shortcut,
                          style: GinkgoTypography.caption2.copyWith(
                            fontWeight: FontWeight.w500,
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget workspaceSidebarSectionHeader(
  BuildContext context, {
  required WorkspaceSection section,
  required bool collapsed,
  required VoidCallback onToggle,
}) => Semantics(
  expanded: !collapsed,
  header: true,
  child: MouseRegion(
    cursor: SystemMouseCursors.click,
    child: CupertinoButton(
      key: ValueKey('desktop-sidebar-section-${section.name}'),
      padding: GinkgoSpacing.edgeInsetsDesktopSidebarItem,
      minimumSize: const Size.square(GinkgoSpacing.touchTarget),
      onPressed: onToggle,
      child: Row(
        children: [
          Expanded(
            child: Text(
              section.title,
              style: TextStyle(
                fontSize: GinkgoTypography.caption.fontSize,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
          GinkgoRotateChevron(
            rotated: !collapsed,
            icon: CupertinoIcons.chevron_right,
            size: GinkgoIconTokens.glyphXs,
          ),
        ],
      ),
    ),
  ),
);

Widget workspaceSidebarItem(
  BuildContext context, {
  required WorkspaceDestination destination,
  required bool selected,
  required VoidCallback onPressed,
}) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.xs),
  child: AppleNavigationItem(
    key: ValueKey('desktop-sidebar-${destination.id}'),
    title: destination.title,
    unreadCount: ReminderScope.of(context)?.unread(destination.id) ?? 0,
    icon: destination.icon,
    selected: selected,
    onPressed: onPressed,
  ),
);

Widget workspaceSidebarFooter(
  BuildContext context, {
  required bool Function(String id) isSelected,
  required void Function(String id) onSelect,
}) => Container(
  decoration: BoxDecoration(
    border: Border(
      top: BorderSide(
        color: CupertinoColors.separator
            .resolveFrom(context)
            .withValues(alpha: 0.16),
        width: GinkgoSpacing.hairline,
      ),
    ),
  ),
  padding: const EdgeInsets.all(GinkgoSpacing.sm),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final destination in footerDestinations)
        workspaceSidebarItem(
          context,
          destination: destination,
          selected: isSelected(destination.id),
          onPressed: () => onSelect(destination.id),
        ),
    ],
  ),
);
