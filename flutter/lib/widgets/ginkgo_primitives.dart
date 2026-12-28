import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/desktop_feedback.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

export 'package:ginkgo_mirror/widgets/ginkgo_button.dart';
export 'package:ginkgo_mirror/widgets/ginkgo_icon_button.dart';

/// Shared visual surface for standalone cards and grouped panels.
class GinkgoCard extends StatelessWidget {
  const GinkgoCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius,
    this.accent,
    this.tinted = false,
    this.emphasized = false,
    this.elevated = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? radius;
  final Color? accent;
  final bool tinted;
  final bool emphasized;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final resolvedRadius = radius ?? GinkgoSurfaceTokens.cardRadius(context);
    final resolvedAccent = accent == null
        ? null
        : CupertinoDynamicColor.resolve(accent!, context);
    Widget body = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    body = DecoratedBox(
      decoration: GinkgoSurfaceTokens.cardDecoration(
        context,
        radius: resolvedRadius,
        accent: resolvedAccent,
        tinted: tinted,
        emphasized: emphasized,
        elevated: elevated,
      ),
      child: body,
    );
    body = ClipRSuperellipse(
      borderRadius: BorderRadius.circular(resolvedRadius),
      child: body,
    );
    if (onTap != null) {
      body = PressFeedback(
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: onTap,
          child: body,
        ),
      );
    }
    return margin == null ? body : Padding(padding: margin!, child: body);
  }
}

/// Layered progressive-disclosure row for actionable school items (assignments,
/// deadlines, upcoming classes). Separates urgency signal, primary title, and
/// supporting metadata into three clear visual tiers.
class GinkgoProgressiveRow extends StatelessWidget {
  const GinkgoProgressiveRow({
    super.key,
    required this.title,
    this.subtitle,
    this.meta,
    this.badgeLabel,
    this.badgeIcon,
    this.extraBadges = const [],
    this.accent,
    this.subtitleDotColor,
    this.emphasized = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? meta;
  final String? badgeLabel;
  final IconData? badgeIcon;
  final List<Widget> extraBadges;
  final Color? accent;
  final Color? subtitleDotColor;
  final bool emphasized;
  final VoidCallback? onTap;

  static const double _subtitleDotSize = 7.0;

  @override
  Widget build(BuildContext context) {
    final resolvedAccent = CupertinoDynamicColor.resolve(
      accent ?? CupertinoTheme.of(context).primaryColor,
      context,
    );
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final largeText = MediaQuery.textScalerOf(context).scale(17) > 24;
    final hasHeaderRow =
        badgeLabel != null || meta != null || extraBadges.isNotEmpty;

    final desktop = GinkgoLayout.isDesktopPlatform(context);
    Widget row(bool split) {
      final badge = badgeLabel == null
          ? null
          : GinkgoBadge(
              label: badgeLabel!,
              icon: badgeIcon ?? CupertinoIcons.clock_fill,
              color: resolvedAccent,
              compact: true,
            );
      final date = meta == null
          ? null
          : Text(
              meta!,
              style: GinkgoTypography.caption.copyWith(
                color: secondary,
                fontWeight: FontWeight.w500,
                fontFeatures: GinkgoTypography.tabularDigits,
              ),
            );
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GinkgoLayout.rowHeight),
        child: Padding(
          padding: emphasized
              ? GinkgoSpacing.edgeInsetsFocusRow
              : GinkgoSpacing.edgeInsetsListTile,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasHeaderRow && !split) ...[
                      Wrap(
                        spacing: GinkgoSpacing.sm,
                        runSpacing: GinkgoSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [?badge, ...extraBadges, ?date],
                      ),
                      const SizedBox(height: GinkgoSpacing.small),
                    ],
                    Text(
                      title,
                      maxLines: largeText ? null : 2,
                      overflow: largeText
                          ? TextOverflow.clip
                          : TextOverflow.ellipsis,
                      style:
                          (emphasized
                                  ? GinkgoTypography.headline
                                  : GinkgoTypography.bodyCondensed)
                              .copyWith(
                                fontWeight: FontWeight.w600,
                                color: labelColor,
                                height: 1.3,
                              ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: GinkgoSpacing.xs),
                      if (subtitleDotColor != null)
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: CupertinoDynamicColor.resolve(
                                    subtitleDotColor!,
                                    context,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const SizedBox(
                                  width: _subtitleDotSize,
                                  height: _subtitleDotSize,
                                ),
                              ),
                            ),
                            const SizedBox(width: GinkgoSpacing.small),
                            Expanded(
                              child: Text(
                                subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GinkgoTypography.footnote.copyWith(
                                  color: secondary,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GinkgoTypography.footnote.copyWith(
                            color: secondary,
                            height: 1.35,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              if (split) ...[
                const SizedBox(width: GinkgoSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: GinkgoLayout.desktopAgendaMetaWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      ?badge,
                      if (badge != null && date != null)
                        const SizedBox(height: GinkgoSpacing.xs),
                      ?date,
                    ],
                  ),
                ),
              ],
              if (onTap != null) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                const ExcludeSemantics(child: CupertinoListTileChevron()),
              ],
            ],
          ),
        ),
      );
    }

    final body = desktop
        ? LayoutBuilder(
            builder: (context, constraints) => row(
              hasHeaderRow &&
                  extraBadges.isEmpty &&
                  !largeText &&
                  constraints.maxWidth >=
                      MediaQuery.textScalerOf(context)
                          .scale(GinkgoLayout.desktopAgendaSplitWidth),
            ),
          )
        : row(false);
    final control = PressFeedback(
      pressedScale: desktop ? .992 : .978,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: onTap,
        child: body,
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        enabled: onTap == null ? null : true,
        child: onTap == null
            ? body
            : desktop
            ? DesktopFeedback(
                duration: GinkgoMotion.quick,
                builder: (context, t, child) => ColoredBox(
                  color: resolvedAccent.withValues(alpha: .065 * t),
                  child: child,
                ),
                child: control,
              )
            : control,
      ),
    );
  }
}
