import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_button.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_icon_button.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

/// Phone pages keep the native collapsing title. Wide windows use the same
/// section / title / description hierarchy as Swift's AcademicPageHeader.
class ApplePageHeader extends StatelessWidget {
  const ApplePageHeader({
    super.key,
    required this.largeTitle,
    this.trailing,
    this.leading,
    this.previousPageTitle,
    this.border,
    this.section,
    this.subtitle,
    this.icon,
  });
  final Widget largeTitle;
  final Widget? trailing;
  final Widget? leading;
  final String? previousPageTitle;
  final Border? border;

  /// Explicit desktop identity. Callers own the section, subtitle and icon;
  /// the header never infers them from the title.
  final String? section;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (!AppleDesign.desktop(context)) {
      return CupertinoSliverNavigationBar(
        // The compact bar has less space than the expanded title, especially
        // with a back label. Never reuse the icon row in that fixed-height slot.
        middle: DefaultTextStyle.merge(
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          child: largeTitle,
        ),
        alwaysShowMiddle: false,
        largeTitle: icon == null
            ? largeTitle
            : Row(
                children: [
                  GinkgoIconTile(icon: icon!, size: 34, iconSize: 20),
                  const SizedBox(width: GinkgoSpacing.md),
                  Expanded(child: largeTitle),
                ],
              ),
        leading: leading,
        automaticallyImplyLeading: leading == null,
        previousPageTitle: previousPageTitle,
        border: border,
        trailing: trailing,
      );
    }
    final resolvedSection = section ?? 'Ginkgo';
    final resolvedSubtitle = subtitle;
    final resolvedIcon = icon;
    final canPop = Navigator.of(context).canPop();
    final accent = CupertinoTheme.of(context).primaryColor;
    final scope = DesktopContentScope.maybeOf(context);
    return PinnedHeaderSliver(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
          border: Border(
            bottom: BorderSide(
              color: GinkgoSurfaceTokens.dividerColor(context),
              width: GinkgoSpacing.hairline,
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            key: const Key('desktop-page-heading'),
            padding: GinkgoSpacing.edgeInsetsDesktopHeader,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (scope != null) _SidebarHandle(scope),
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: GinkgoSpacing.sm),
                ] else if (canPop) ...[
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: CupertinoButton(
                      key: const Key('desktop-page-back'),
                      padding: const EdgeInsets.all(GinkgoSpacing.sm),
                      minimumSize: GinkgoButtonTokens.minTarget,
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Semantics(
                        label: '返回上一页',
                        child: const Icon(
                          CupertinoIcons.chevron_left,
                          size: GinkgoIconTokens.glyphLg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: GinkgoSpacing.sm),
                ],
                if (resolvedIcon != null) ...[
                  GinkgoIconTile(
                    icon: resolvedIcon,
                    size: GinkgoLayout.desktopIconTileSize,
                    iconSize: GinkgoIconTokens.glyphMd,
                    color: accent,
                  ),
                  const SizedBox(width: GinkgoSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resolvedSection,
                        style: GinkgoTypography.caption.copyWith(
                          fontWeight: FontWeight.w500,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
                      const SizedBox(height: GinkgoSpacing.xxs),
                      Semantics(
                        header: true,
                        child: DefaultTextStyle.merge(
                          style: const TextStyle(
                            fontSize: GinkgoTypography.desktopHeadingSize,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                          child: largeTitle,
                        ),
                      ),
                      if (resolvedSubtitle != null) ...[
                        const SizedBox(height: GinkgoSpacing.xxs),
                        Text(
                          resolvedSubtitle,
                          style: GinkgoTypography.desktopSubtitle.copyWith(
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: GinkgoSpacing.base),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Reserve horizontal space for the Mac window controls as the sidebar moves.
// A top inset would push the whole page down when folding the sidebar.
class _SidebarHandle extends StatelessWidget {
  const _SidebarHandle(this.scope);
  final DesktopContentScope scope;

  @override
  Widget build(BuildContext context) {
    final isMac = defaultTargetPlatform == TargetPlatform.macOS;
    final shown = scope.sidebarCollapsed && scope.onExpandSidebar != null;
    final reduce =
        GinkgoMotion.isReducedMotion(context) ||
        !TickerMode.valuesOf(context).enabled;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: shown ? 1 : 0),
      duration: reduce ? Duration.zero : GinkgoMotion.standard,
      curve: GinkgoMotion.disclosure,
      child: Padding(
        padding: isMac
            ? const EdgeInsets.only(
                left:
                    GinkgoLayout.desktopWindowControlsWidth -
                    GinkgoSpacing.desktopPageInset,
                right: GinkgoSpacing.sm,
              )
            : const EdgeInsets.only(right: GinkgoSpacing.sm),
        child: GinkgoIconButton(
          buttonKey: const Key('desktop-sidebar-expand'),
          label: isMac ? '显示侧栏 (⌘\\)' : '显示侧栏 (Ctrl+\\)',
          icon: CupertinoIcons.sidebar_left,
          onPressed: shown ? scope.onExpandSidebar : null,
        ),
      ),
      builder: (context, t, child) {
        final width = reduce ? (shown ? 1.0 : 0.0) : t;
        if (width == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: Alignment.centerRight,
            widthFactor: width,
            child: IgnorePointer(
              ignoring: !shown || width < 0.9,
              child: Opacity(
                opacity: const Interval(0.45, 1).transform(width),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AppleEmptyState extends StatelessWidget {
  const AppleEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.action,
    this.onAction,
    this.error = false,
    this.icon,
  });
  final String title, description;
  final String? action;
  final VoidCallback? onAction;
  final bool error;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      vertical: GinkgoSpacing.xl,
      horizontal: GinkgoSpacing.base,
    ),
    child: Column(
      children: [
        Icon(
          icon ??
              (error
                  ? CupertinoIcons.exclamationmark_triangle
                  : CupertinoIcons.tray),
          size: 44,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
        const SizedBox(height: GinkgoSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: GinkgoTypography.focusTitleSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (description.trim().isNotEmpty) ...[
          const SizedBox(height: GinkgoSpacing.sm),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppleDesign.calloutSize,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: GinkgoSpacing.sm),
          GinkgoActionButton(
            label: action!,
            icon: error ? CupertinoIcons.arrow_clockwise : null,
            variant: GinkgoButtonVariant.tinted,
            onPressed: onAction,
          ),
        ],
      ],
    ),
  );
}

/// Modern inset groups use a continuous corner, a quiet content surface and
/// full row separators. Glass is reserved for navigation and transient menus.
class AppleSection extends StatelessWidget {
  const AppleSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.animateSize = true,
    this.compactHeader = false,
  });
  final List<Widget> children;
  final Widget? header, footer;
  final bool animateSize;
  final bool compactHeader;
  @override
  Widget build(BuildContext context) => Padding(
    padding: GinkgoLayout.isDesktopPlatform(context)
        ? GinkgoSpacing.edgeInsetsDesktopSectionStart
        : compactHeader
        ? const EdgeInsets.only(top: GinkgoSpacing.sm)
        : GinkgoSpacing.edgeInsetsSectionStart,
    // The section is a semantic boundary with explicit children. Without it
    // Flutter folds every row, header and footer of the section into one
    // node whose label is their concatenated text and whose bounds cover the
    // whole card, so screen readers and automation aim at the card instead of
    // the control the user sees.
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: GinkgoLayout.isDesktopPlatform(context)
                  ? GinkgoSpacing.edgeInsetsDesktopSectionTitle
                  : const EdgeInsets.only(
                      left: GinkgoSpacing.xxl,
                      right: GinkgoSpacing.xxl,
                      bottom: GinkgoSpacing.sm,
                    ),
              child: Semantics(
                header: true,
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: AppleDesign.calloutSize,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                  child: header!,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppleDesign.pageInset,
            ),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(
                GinkgoSurfaceTokens.cardRadius(context),
              ),
              child: _AppleGroupResize(
                enabled: animateSize,
                child: DecoratedBox(
                  decoration: GinkgoSurfaceTokens.cardDecoration(
                    context,
                    elevated: !AppleDesign.desktop(context),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < children.length; i++) ...[
                        children[i],
                        if (i != children.length - 1)
                          Padding(
                            padding: GinkgoSpacing.edgeInsetsPage,
                            child: Container(
                              height: GinkgoSpacing.hairline,
                              color: GinkgoSurfaceTokens.dividerColor(context),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(
                left: GinkgoSpacing.xxl,
                top: GinkgoSpacing.small,
                right: GinkgoSpacing.xxl,
              ),
              child: DefaultTextStyle.merge(
                style: GinkgoTypography.footnote.copyWith(
                  height: 1.4,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                child: footer!,
              ),
            ),
        ],
      ),
    ),
  );
}

class AppleListTile extends StatelessWidget {
  const AppleListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.additionalInfo,
    this.leading,
    this.trailing,
    this.onTap,
    this.minimumHeight = AppleDesign.rowHeight,
    this.leadingSize = 30,
  });
  final Widget title;
  final Widget? subtitle, additionalInfo, leading, trailing;
  final VoidCallback? onTap;
  final double minimumHeight;
  final double leadingSize;
  @override
  Widget build(BuildContext context) {
    final desktopPlatform = GinkgoLayout.isDesktopPlatform(context);
    final effectiveMinHeight =
        desktopPlatform && minimumHeight == AppleDesign.rowHeight
        ? GinkgoLayout.desktopRowHeight
        : minimumHeight;
    final tile = ConstrainedBox(
      constraints: BoxConstraints(minHeight: effectiveMinHeight),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Reserve full text width on narrow screens and at large system text
          // sizes instead of squeezing the subtitle beside unbounded metadata.
          final stackInfo =
              additionalInfo != null &&
              constraints.maxWidth /
                      (MediaQuery.textScalerOf(context).scale(17) / 17) <
                  360;
          final titleWidget = desktopPlatform
              ? DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: GinkgoTypography.desktopBodySize,
                  ),
                  child: _wrapText(title),
                )
              : _wrapText(title);
          final subtitleWidget = subtitle == null
              ? null
              : (desktopPlatform
                    ? DefaultTextStyle.merge(
                        style: const TextStyle(
                          fontSize: GinkgoTypography.desktopSubtitleSize,
                        ),
                        child: _wrapText(subtitle!),
                      )
                    : _wrapText(subtitle!));
          return PressFeedback(
            enabled: onTap != null,
            child: CupertinoListTile(
              title: titleWidget,
              subtitle: stackInfo
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ?subtitleWidget,
                        if (subtitleWidget != null)
                          const SizedBox(height: GinkgoSpacing.xs),
                        DefaultTextStyle(
                          style: CupertinoTheme.of(context).textTheme.textStyle
                              .copyWith(
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                              ),
                          softWrap: true,
                          overflow: TextOverflow.visible,
                          child: additionalInfo!,
                        ),
                      ],
                    )
                  : subtitleWidget,
              additionalInfo: stackInfo ? null : additionalInfo,
              leading: leading,
              trailing: trailing == null
                  ? null
                  : Semantics(container: true, child: trailing),
              onTap: onTap,
              padding: AppPreferencesScope.of(context).compactLists
                  ? const EdgeInsets.symmetric(
                      horizontal: GinkgoSpacing.base,
                      vertical: GinkgoSpacing.small,
                    )
                  : (desktopPlatform
                        ? GinkgoSpacing.edgeInsetsDesktopListTile
                        : GinkgoSpacing.edgeInsetsListTile),
              leadingToTitle: 12,
              leadingSize: leading is GinkgoIconTile && leadingSize == 30
                  ? (leading as GinkgoIconTile).size
                  : leadingSize,
            ),
          );
        },
      ),
    );
    return Semantics(
      // One node per row: the title and subtitle read together and the row's own
      // tap action stays on it. A trailing control keeps its own node, so it
      // cannot replace the row's action in the merged row.
      container: true,
      child: desktopPlatform && onTap != null
          ? _DesktopHoverTile(child: tile)
          : tile,
    );
  }

  Widget _wrapText(Widget child) => Builder(
    builder: (context) => DefaultTextStyle(
      style: DefaultTextStyle.of(context).style,
      softWrap: true,
      overflow: TextOverflow.visible,
      child: child,
    ),
  );
}

class _DesktopHoverTile extends StatefulWidget {
  const _DesktopHoverTile({required this.child});

  final Widget child;

  @override
  State<_DesktopHoverTile> createState() => _DesktopHoverTileState();
}

class _DesktopHoverTileState extends State<_DesktopHoverTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: AnimatedContainer(
      duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
      curve: GinkgoMotion.decelerate,
      decoration: BoxDecoration(
        color: _hovered
            ? CupertinoColors.tertiarySystemFill
                  .resolveFrom(context)
                  .withValues(alpha: 0.4)
            : CupertinoColors.systemBackground
                  .resolveFrom(context)
                  .withValues(alpha: 0),
      ),
      child: widget.child,
    ),
  );
}

class _AppleGroupResize extends StatelessWidget {
  const _AppleGroupResize({required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: GinkgoMotion.smooth,
      curve: GinkgoMotion.gentleSpring,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}
