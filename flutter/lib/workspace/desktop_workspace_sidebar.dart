import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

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
  final accountText = accountName ?? (isDemo ? '离线演示' : '校园工作台');
  return Container(
    padding: GinkgoSpacing.edgeInsetsDesktopBrand,
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: CupertinoColors.separator
              .resolveFrom(context)
              .withValues(alpha: 0.16),
          width: GinkgoSpacing.hairline,
        ),
      ),
    ),
    child: Row(
      children: [
        const GinkgoBrandBadge(size: GinkgoLayout.desktopBrandBadgeSize),
        const SizedBox(width: GinkgoSpacing.medium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ginkgo',
                style: TextStyle(
                  fontSize: AppleDesign.calloutSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: GinkgoSpacing.opticalIconInset),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      accountText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.caption2.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: GinkgoSpacing.compact),
                  Container(
                    width: GinkgoSpacing.compact,
                    height: GinkgoSpacing.compact,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDemo
                          ? GinkgoColors.connectionOffline
                          : GinkgoColors.connectionOnline,
                    ),
                  ),
                  const SizedBox(width: GinkgoSpacing.xs),
                  Text(
                    isDemo ? '演示' : '已连接',
                    style: GinkgoTypography.caption2.copyWith(
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                ],
              ),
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

  @override
  Widget build(BuildContext context) {
    final shortcut = defaultTargetPlatform == TargetPlatform.macOS
        ? '⌘K'
        : 'Ctrl+K';
    final fill = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsDesktopSidebarSearch,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: CupertinoButton(
          key: const Key('desktop-sidebar-command-trigger'),
          padding: EdgeInsets.zero,
          pressedOpacity: 1.0,
          onPressed: widget.onPressed,
          child: AnimatedContainer(
            duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
            curve: GinkgoMotion.decelerate,
            decoration: BoxDecoration(
              color: _hovered
                  ? Color.alphaBlend(
                      fill.withValues(alpha: 0.45),
                      GinkgoColors.secondaryGroupedBackground.resolveFrom(
                        context,
                      ),
                    )
                  : fill,
              borderRadius: BorderRadius.circular(GinkgoRadii.button),
              border: Border.all(
                color: GinkgoSurfaceTokens.borderColor(
                  context,
                  emphasized: _hovered,
                ),
                width: GinkgoSpacing.hairline,
              ),
            ),
            child: Padding(
              padding: GinkgoSpacing.edgeInsetsDesktopSidebarItem,
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.search,
                    size: GinkgoIconTokens.glyphSm,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                  const SizedBox(width: GinkgoSpacing.sm),
                  Expanded(
                    child: Text(
                      '快速跳转…',
                      style: GinkgoTypography.caption.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    shortcut,
                    style: GinkgoTypography.caption2.copyWith(
                      color: CupertinoColors.tertiaryLabel.resolveFrom(context),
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
}) => MouseRegion(
  cursor: SystemMouseCursors.click,
  child: CupertinoButton(
    key: ValueKey('desktop-sidebar-section-${section.name}'),
    padding: GinkgoSpacing.edgeInsetsDesktopSidebarItem,
    minimumSize: const Size(
      GinkgoLayout.desktopToolbarButtonWidth,
      GinkgoLayout.desktopToolbarButtonHeight,
    ),
    onPressed: onToggle,
    child: Row(
      children: [
        Expanded(
          child: Text(
            section.title,
            style: TextStyle(
              fontSize: GinkgoTypography.caption2.fontSize,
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
);

Widget workspaceSidebarItem(
  BuildContext context, {
  required WorkspaceDestination destination,
  required bool selected,
  required VoidCallback onPressed,
}) => Padding(
  padding: const EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.xs,
    vertical: GinkgoSpacing.opticalIconInset,
  ),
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
