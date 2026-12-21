import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';

/// Soft, restrained pill tag for real status shifts, alerts, and filter scopes.
class SoftStatusTag extends StatelessWidget {
  const SoftStatusTag({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    this.showDot = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool showDot;

  static const double _dotSize = 6.0;
  static const double _iconSize = 12.0;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.sm,
    vertical: GinkgoSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final Color fg;
    final Color bg;
    switch (tone) {
      case StatusTone.success:
        fg = GinkgoColors.statusSuccess.resolveFrom(context);
        bg = (dark ? const Color(0xFF47BD6B) : const Color(0xFF15803D))
            .withValues(alpha: dark ? 0.20 : 0.10);
      case StatusTone.pending:
        fg = GinkgoColors.statusPending.resolveFrom(context);
        bg = (dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706))
            .withValues(alpha: dark ? 0.22 : 0.12);
      case StatusTone.danger:
        fg = GinkgoColors.statusDanger.resolveFrom(context);
        bg = (dark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
            .withValues(alpha: dark ? 0.22 : 0.11);
      case StatusTone.accent:
        fg = GinkgoColors.accent.resolveFrom(context);
        bg = GinkgoColors.accent
            .resolveFrom(context)
            .withValues(alpha: dark ? 0.22 : 0.12);
      case StatusTone.uncertain:
      case StatusTone.neutral:
        fg = GinkgoColors.statusUncertain.resolveFrom(context);
        bg = (dark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280))
            .withValues(alpha: dark ? 0.18 : 0.10);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
      ),
      child: Padding(
        padding: _padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: _iconSize, color: fg),
              const SizedBox(width: GinkgoSpacing.xs),
            ] else if (showDot) ...[
              Container(
                width: _dotSize,
                height: _dotSize,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: GinkgoSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Single-direction pill progress bar with optional secondary segment.
///
/// Omits itself when [ratio] is `null`; renders an empty track when `0.0`;
/// ensures tiny positive values (`< 0.02`) remain visibly legible.
class SemanticProgressBar extends StatelessWidget {
  const SemanticProgressBar({
    super.key,
    required this.ratio,
    this.secondaryRatio,
    this.fillColor,
    this.secondaryColor,
    this.height = GinkgoSpacing.small,
    this.semanticLabel,
    this.semanticValue,
  });

  final double? ratio;
  final double? secondaryRatio;
  final Color? fillColor;
  final Color? secondaryColor;
  final double height;
  final String? semanticLabel;
  final String? semanticValue;

  static const Color _lightTrack = Color(0xFFE5E7EB);
  static const Color _darkTrack = Color(0xFF2C2C2E);
  static const double _minVisibleRatio = 0.02;

  @override
  Widget build(BuildContext context) {
    final value = ratio;
    if (value == null) return const SizedBox.shrink();
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final trackColor = dark ? _darkTrack : _lightTrack;
    final primaryColor = fillColor ?? GinkgoColors.accent.resolveFrom(context);
    final secColor =
        secondaryColor ??
        (dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706));

    final clampedPrimary = value.clamp(0.0, 1.0);
    final clampedSecondary = (secondaryRatio ?? 0.0).clamp(
      0.0,
      1.0 - clampedPrimary,
    );

    final animDuration = GinkgoMotion.resolve(context, GinkgoMotion.standard);
    final Widget bar;
    if (clampedSecondary <= 0 &&
        (clampedPrimary == 0 || clampedPrimary >= _minVisibleRatio)) {
      final fillChild = TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clampedPrimary),
        duration: animDuration,
        curve: GinkgoMotion.spring,
        builder: (context, animatedRatio, _) {
          if (animatedRatio <= 0) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: animatedRatio.clamp(0.0, 1.0),
              child: AnimatedContainer(
                duration: animDuration,
                curve: GinkgoMotion.decelerate,
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          );
        },
      );
      bar = ClipRRect(
        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: ColoredBox(color: trackColor, child: fillChild),
        ),
      );
    } else {
      bar = LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 0.0;
          final children = <Widget>[];
          var cursor = 0.0;

          if (clampedPrimary > 0 && maxWidth > 0) {
            final rawW = maxWidth * clampedPrimary;
            final width = clampedPrimary < _minVisibleRatio
                ? rawW.clamp(height, maxWidth)
                : rawW;
            children.add(
              AnimatedPositioned(
                duration: animDuration,
                curve: GinkgoMotion.spring,
                left: 0,
                top: 0,
                bottom: 0,
                width: width,
                child: AnimatedContainer(
                  duration: animDuration,
                  curve: GinkgoMotion.decelerate,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                  ),
                ),
              ),
            );
            cursor = width;
          }

          if (clampedSecondary > 0 && maxWidth > 0) {
            final gap = cursor > 0 ? GinkgoSpacing.xxs : 0.0;
            final left = (cursor + gap).clamp(0.0, maxWidth);
            final avail = (maxWidth - left).clamp(0.0, maxWidth);
            final rawW = maxWidth * clampedSecondary;
            final width = (clampedSecondary < _minVisibleRatio
                    ? rawW.clamp(height, avail)
                    : rawW)
                .clamp(0.0, avail);
            if (width > 0) {
              children.add(
                AnimatedPositioned(
                  duration: animDuration,
                  curve: GinkgoMotion.spring,
                  left: left,
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: AnimatedContainer(
                    duration: animDuration,
                    curve: GinkgoMotion.decelerate,
                    decoration: BoxDecoration(
                      color: secColor,
                      borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                    ),
                  ),
                ),
              );
            }
          }

          return ClipRRect(
            borderRadius: BorderRadius.circular(GinkgoRadii.pill),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: ColoredBox(
                color: trackColor,
                child: Stack(children: children),
              ),
            ),
          );
        },
      );
    }

    if (semanticLabel == null) return ExcludeSemantics(child: bar);
    final pct = (clampedPrimary * 100).round();
    return Semantics(
      label: semanticLabel,
      value: semanticValue ?? '$pct%',
      child: ExcludeSemantics(child: bar),
    );
  }
}

/// Key-value item displayed in [MetricBreakdownRow].
class MetricBreakdownItem {
  const MetricBreakdownItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;
}

/// Responsive breakdown footer: side-by-side equal columns on normal widths,
/// reflowing to vertical key-value rows at large text scales or `< 320dp`.
class MetricBreakdownRow extends StatelessWidget {
  const MetricBreakdownRow({super.key, required this.items});

  final List<MetricBreakdownItem> items;

  static const double _narrowBreakpoint = 320.0;
  static const double _largeTextThreshold = 1.3;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final dividerColor = GinkgoSurfaceTokens.dividerColor(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            textScale >= _largeTextThreshold ||
            constraints.maxWidth < _narrowBreakpoint;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: GinkgoSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: GinkgoTypography.footnote.copyWith(
                          color: secondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: GinkgoSpacing.md),
                    Text(
                      items[i].value,
                      style: GinkgoTypography.callout.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: GinkgoTypography.tabularDigits,
                        color: items[i].valueColor ?? labelColor,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GinkgoSpacing.md,
                    ),
                    child: Container(
                      width: GinkgoSpacing.hairline,
                      color: dividerColor,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        items[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.caption.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: GinkgoSpacing.xxs),
                      Text(
                        items[i].value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.callout.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: GinkgoTypography.tabularDigits,
                          color: items[i].valueColor ?? labelColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
