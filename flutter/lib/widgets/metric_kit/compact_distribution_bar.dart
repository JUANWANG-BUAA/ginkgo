import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// Measures the widest rendered width among [labels] using the active
/// `TextScaler` so sibling [CompactDistributionBar] rows share exact track bounds
/// without clipping in either proportional UI fonts or monospace test fonts.
double measureDistributionColumnWidth(
  BuildContext context,
  Iterable<String> labels, {
  TextStyle? style,
  FontWeight fontWeight = FontWeight.w600,
  double extraWidth = 0.0,
}) {
  final effectiveStyle = (style ?? GinkgoTypography.footnote).copyWith(
    fontWeight: fontWeight,
    fontFeatures: GinkgoTypography.tabularDigits,
  );
  final scaler = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  var maxWidth = 0.0;
  for (final text in labels) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: effectiveStyle),
      maxLines: 1,
      textDirection: direction,
      textScaler: scaler,
    )..layout();
    if (painter.width > maxWidth) {
      maxWidth = painter.width;
    }
    painter.dispose();
  }
  return maxWidth <= 0 ? 0.0 : maxWidth.ceilToDouble() + extraWidth;
}

/// Compact horizontal relative bar row for monthly finance totals or reading
/// room populations. Reflows cleanly to two lines at large text scales or narrow widths.
class CompactDistributionBar extends StatelessWidget {
  const CompactDistributionBar({
    super.key,
    required this.label,
    required this.fraction,
    required this.trailing,
    this.fillColor,
    this.selected = false,
    this.dimmed = false,
    this.showTrack = false,
    this.fixedLabelWidth,
    this.fixedTrailingWidth,
    this.trailingAccessory,
    this.onTap,
    this.dense = false,
  });

  final String label;
  final double fraction;
  final String trailing;
  final Color? fillColor;
  final bool selected;
  final bool dimmed;
  final bool showTrack;
  final double? fixedLabelWidth;
  final double? fixedTrailingWidth;
  final Widget? trailingAccessory;
  final VoidCallback? onTap;
  final bool dense;

  static const double _barHeight = 6.0;
  static const double _tracklessBarHeight = 8.0;
  static const double _axisWidth = 1.5;
  static const double _minPositiveBarWidth = 6.0;
  static const double _narrowBreakpoint = 320.0;
  static const double _largeTextThreshold = 1.3;
  static const double _rowMinHeight = 40.0;
  static const double _denseRowMinHeight = 26.0;
  static const EdgeInsets _rowPadding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.base,
    vertical: GinkgoSpacing.sm,
  );
  static const EdgeInsets _denseRowPadding = EdgeInsets.symmetric(
    vertical: GinkgoSpacing.xs,
  );

  Widget _buildBar(
    BuildContext context, {
    required double clampedFraction,
    required Color effectiveColor,
    required Color trackColor,
  }) {
    if (showTrack) {
      final barTrack = ColoredBox(
        color: trackColor,
        child: clampedFraction <= 0
            ? const SizedBox.shrink()
            : Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: clampedFraction,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: effectiveColor,
                      borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
        child: SizedBox(
          height: _barHeight,
          width: double.infinity,
          child: barTrack,
        ),
      );
    }

    final axisColor = GinkgoSurfaceTokens.dividerColor(context);
    final axisTick = ColoredBox(
      color: axisColor,
      child: const SizedBox(
        width: _axisWidth,
        height: GinkgoSpacing.inset,
      ),
    );
    return Row(
      children: [
        axisTick,
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxW = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 0.0;
              if (clampedFraction <= 0 || maxW <= 0) {
                return const SizedBox(height: _tracklessBarHeight);
              }
              final fillW = math.max(
                _minPositiveBarWidth,
                maxW * clampedFraction,
              ).clamp(0.0, maxW);
              return Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: fillW,
                  height: _tracklessBarHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: effectiveColor,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(GinkgoRadii.pill),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final trackColor = dark
        ? const Color(0xFF2C2C2E)
        : const Color(0xFFE5E7EB);
    final baseColor = fillColor ?? GinkgoColors.accent.resolveFrom(context);
    final effectiveColor = dimmed
        ? baseColor.withValues(alpha: 0.35)
        : baseColor;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final clampedFraction = fraction.clamp(0.0, 1.0);

    final bar = _buildBar(
      context,
      clampedFraction: clampedFraction,
      effectiveColor: effectiveColor,
      trackColor: trackColor,
    );

    final labelWidget = Text(
      label,
      maxLines: textScale >= _largeTextThreshold ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: GinkgoTypography.footnote.copyWith(
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontFeatures: GinkgoTypography.tabularDigits,
        color: selected ? baseColor : (dimmed ? secondary : labelColor),
      ),
    );

    final trailingText = Text(
      trailing,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: GinkgoTypography.footnote.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: GinkgoTypography.tabularDigits,
        color: selected ? baseColor : (dimmed ? secondary : labelColor),
      ),
    );

    final trailingWidget = trailingAccessory == null
        ? trailingText
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(child: trailingText),
              const SizedBox(width: GinkgoSpacing.xs),
              trailingAccessory!,
            ],
          );

    final effectiveMinHeight = onTap != null
        ? GinkgoSpacing.touchTarget
        : (dense ? _denseRowMinHeight : _rowMinHeight);
    final effectivePadding = onTap == null && dense
        ? _denseRowPadding
        : _rowPadding;

    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: effectiveMinHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? baseColor.withValues(alpha: dark ? 0.14 : 0.07)
              : null,
        ),
        child: Padding(
          padding: effectivePadding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stack =
                  textScale >= _largeTextThreshold ||
                  constraints.maxWidth < _narrowBreakpoint;
              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(child: labelWidget),
                        const SizedBox(width: GinkgoSpacing.md),
                        trailingWidget,
                      ],
                    ),
                    const SizedBox(height: GinkgoSpacing.small),
                    bar,
                  ],
                );
              }
              final safeLabelW = fixedLabelWidth?.clamp(
                0.0,
                constraints.maxWidth * 0.35,
              );
              final safeTrailingW = fixedTrailingWidth?.clamp(
                0.0,
                constraints.maxWidth * 0.45,
              );
              return Row(
                children: [
                  if (safeLabelW != null)
                    SizedBox(width: safeLabelW, child: labelWidget)
                  else
                    Expanded(flex: 4, child: labelWidget),
                  const SizedBox(width: GinkgoSpacing.md),
                  Expanded(flex: 5, child: bar),
                  const SizedBox(width: GinkgoSpacing.md),
                  if (safeTrailingW != null)
                    SizedBox(
                      width: safeTrailingW,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: trailingWidget,
                      ),
                    )
                  else
                    trailingWidget,
                ],
              );
            },
          ),
        ),
      ),
    );

    if (onTap == null) return body;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      onPressed: onTap,
      child: DefaultTextStyle(
        style: CupertinoTheme.of(context).textTheme.textStyle,
        child: body,
      ),
    );
  }
}
