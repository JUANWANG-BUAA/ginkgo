import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/tokens/colors.dart';
import 'package:ginkgo_mirror/design/tokens/components.dart';
import 'package:ginkgo_mirror/design/tokens/elevation.dart';
import 'package:ginkgo_mirror/design/tokens/radii.dart';
import 'package:ginkgo_mirror/design/tokens/spacing.dart';

/// Visual prominence levels for [GinkgoActionButton].
enum GinkgoButtonVariant { primary, tinted, subtle, ghost, destructive }

/// Visual styles for [GinkgoIconButton].
enum GinkgoIconButtonVariant { tonal, ghost }

/// Resolved visual decoration and foreground for an interactive button state.
class GinkgoButtonStyleSpec {
  const GinkgoButtonStyleSpec({
    required this.decoration,
    required this.foreground,
    required this.useLightSpinner,
    this.focusRingColor,
  });

  final BoxDecoration decoration;
  final Color foreground;
  final bool useLightSpinner;
  final Color? focusRingColor;
}

/// Calibrated button surface, specular gradient, hairline border, shadow,
/// focus ring, and disabled recipes across light and dark appearances.
abstract final class GinkgoButtonRecipes {
  static const double compactHeight = 36.0;
  static const double standardHeight = 42.0;
  static const double iconPlateSize = 36.0;
  static const double iconGlyphSize = 18.0;
  static const double glyphCompact = 15.0;
  static const double glyphStandard = 16.0;
  static const double spinnerSize = 16.0;
  static const double spinnerSizeProminent = 17.0;
  static const double focusRingWidth = 2.0;
  static const double focusRingSpread = 1.5;
  static const double pressedScaleDefault = 0.97;
  static const double pressedScaleIcon = 0.93;

  static const EdgeInsets paddingCompact = EdgeInsets.symmetric(
    horizontal: 13,
    vertical: 7,
  );
  static const EdgeInsets paddingStandard = EdgeInsets.symmetric(
    horizontal: 18,
    vertical: 10,
  );
  static const EdgeInsets paddingGhostCompact = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 7,
  );
  static const EdgeInsets paddingGhostStandard = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );
  static const EdgeInsets paddingPill = EdgeInsets.symmetric(
    horizontal: 13,
    vertical: 7,
  );
  static const EdgeInsets paddingFocusInset = EdgeInsets.all(2);

  static const Color _darkPrimaryAccent = Color(0xff1c7d41);
  static const Color _darkContrastInk = Color(0xff09140c);

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

  static Color _primaryFillBase(
    BuildContext context,
    Color resolvedTint,
    bool dark,
  ) {
    final defaultDarkAccent = GinkgoColors.accent.darkColor;
    if (dark && resolvedTint.toARGB32() == defaultDarkAccent.toARGB32()) {
      return _darkPrimaryAccent;
    }
    return resolvedTint;
  }

  static Color _contrastingForeground(Color fill) {
    return fill.computeLuminance() > 0.34
        ? _darkContrastInk
        : CupertinoColors.white;
  }

  static GinkgoButtonStyleSpec resolve(
    BuildContext context, {
    required GinkgoButtonVariant variant,
    required double radius,
    required bool enabled,
    required bool hovered,
    required bool pressed,
    required bool focused,
    required bool selected,
    Color? tint,
  }) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final defaultAccent = CupertinoTheme.of(context).primaryColor;
    final effectiveTint = CupertinoDynamicColor.resolve(
      variant == GinkgoButtonVariant.destructive
          ? (tint ?? GinkgoColors.statusDanger)
          : (tint ?? defaultAccent),
      context,
    );
    final surface = GinkgoColors.secondaryGroupedBackground.resolveFrom(
      context,
    );
    final separator = CupertinoColors.separator.resolveFrom(context);
    final borderRadius = BorderRadius.circular(radius);

    if (!enabled) {
      final isGhost = variant == GinkgoButtonVariant.ghost;
      final disabledFill = isGhost
          ? const Color(0x00000000)
          : Color.alphaBlend(
              CupertinoColors.quaternarySystemFill
                  .resolveFrom(context)
                  .withValues(alpha: dark ? 0.55 : 0.85),
              surface,
            );
      return GinkgoButtonStyleSpec(
        decoration: BoxDecoration(
          color: disabledFill,
          borderRadius: borderRadius,
          border: isGhost
              ? null
              : Border.all(
                  color: separator.withValues(alpha: dark ? 0.24 : 0.18),
                  width: GinkgoSpacing.hairline,
                ),
        ),
        foreground: CupertinoColors.tertiaryLabel.resolveFrom(context),
        useLightSpinner: false,
      );
    }

    final focusRing = focused ? effectiveTint.withValues(alpha: 0.45) : null;

    switch (variant) {
      case GinkgoButtonVariant.primary:
        final base = _primaryFillBase(context, effectiveTint, dark);
        final topColor = pressed
            ? _mix(base, CupertinoColors.black, 0.08)
            : hovered
            ? _mix(base, CupertinoColors.white, dark ? 0.17 : 0.15)
            : _mix(base, CupertinoColors.white, dark ? 0.10 : 0.09);
        final bottomColor = pressed
            ? _mix(base, CupertinoColors.black, 0.14)
            : hovered
            ? _mix(base, CupertinoColors.white, 0.03)
            : _mix(base, CupertinoColors.black, dark ? 0.07 : 0.06);
        final fg = _contrastingForeground(base);
        final shadows = pressed
            ? GinkgoElevation.xs
            : dark
            ? [
                BoxShadow(
                  color: base.withValues(alpha: hovered ? 0.30 : 0.18),
                  blurRadius: hovered ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: base.withValues(alpha: hovered ? 0.28 : 0.20),
                  blurRadius: hovered ? 14 : 10,
                  offset: Offset(0, hovered ? 4 : 3),
                ),
                const BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ];
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, bottomColor],
            ),
            borderRadius: borderRadius,
            border: Border.all(
              color: CupertinoColors.white.withValues(
                alpha: dark ? 0.20 : 0.28,
              ),
              width: GinkgoSpacing.hairline,
            ),
            boxShadow: shadows,
          ),
          foreground: fg,
          useLightSpinner: fg == CupertinoColors.white,
          focusRingColor: focusRing,
        );

      case GinkgoButtonVariant.tinted:
      case GinkgoButtonVariant.destructive:
        final restAlpha = selected
            ? (dark ? 0.28 : 0.16)
            : (dark ? 0.18 : 0.10);
        final alpha = pressed
            ? restAlpha + 0.09
            : hovered
            ? restAlpha + 0.05
            : restAlpha;
        final borderAlpha = selected
            ? (dark ? 0.50 : 0.40)
            : pressed
            ? (dark ? 0.46 : 0.36)
            : hovered
            ? (dark ? 0.40 : 0.32)
            : (dark ? 0.28 : 0.22);
        final fill = Color.alphaBlend(
          effectiveTint.withValues(alpha: alpha.clamp(0.0, 0.55)),
          surface,
        );
        final shadows = dark || pressed
            ? null
            : hovered
            ? GinkgoElevation.sm
            : GinkgoElevation.xs;
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: borderRadius,
            border: Border.all(
              color: effectiveTint.withValues(alpha: borderAlpha),
              width: selected ? 0.85 : GinkgoSpacing.hairline,
            ),
            boxShadow: shadows,
          ),
          foreground: effectiveTint,
          useLightSpinner: false,
          focusRingColor: focusRing,
        );

      case GinkgoButtonVariant.subtle:
        final fill = selected
            ? Color.alphaBlend(
                effectiveTint.withValues(
                  alpha: pressed
                      ? (dark ? 0.34 : 0.22)
                      : hovered
                      ? (dark ? 0.30 : 0.18)
                      : (dark ? 0.24 : 0.14),
                ),
                surface,
              )
            : pressed
            ? Color.alphaBlend(
                CupertinoColors.tertiarySystemFill
                    .resolveFrom(context)
                    .withValues(alpha: dark ? 0.95 : 0.90),
                surface,
              )
            : hovered
            ? Color.alphaBlend(
                CupertinoColors.tertiarySystemFill
                    .resolveFrom(context)
                    .withValues(alpha: dark ? 0.65 : 0.55),
                surface,
              )
            : surface;
        final borderColor = selected
            ? effectiveTint.withValues(alpha: dark ? 0.48 : 0.38)
            : separator.withValues(
                alpha: hovered ? (dark ? 0.48 : 0.38) : (dark ? 0.34 : 0.26),
              );
        final shadows = dark || pressed ? null : GinkgoElevation.xs;
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: borderRadius,
            border: Border.all(
              color: borderColor,
              width: selected ? 0.85 : GinkgoSpacing.hairline,
            ),
            boxShadow: shadows,
          ),
          foreground: selected
              ? effectiveTint
              : hovered
              ? CupertinoColors.label.resolveFrom(context)
              : CupertinoColors.secondaryLabel.resolveFrom(context),
          useLightSpinner: false,
          focusRingColor: focusRing,
        );

      case GinkgoButtonVariant.ghost:
        final fill = pressed
            ? effectiveTint.withValues(alpha: dark ? 0.22 : 0.14)
            : hovered
            ? effectiveTint.withValues(alpha: dark ? 0.14 : 0.08)
            : const Color(0x00000000);
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(color: fill, borderRadius: borderRadius),
          foreground: effectiveTint,
          useLightSpinner: false,
          focusRingColor: focusRing,
        );
    }
  }

  static GinkgoButtonStyleSpec resolveIconButton(
    BuildContext context, {
    required GinkgoIconButtonVariant variant,
    required bool circular,
    required bool enabled,
    required bool hovered,
    required bool pressed,
    required bool focused,
    Color? tint,
  }) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final surface = GinkgoColors.secondaryGroupedBackground.resolveFrom(
      context,
    );
    final separator = CupertinoColors.separator.resolveFrom(context);
    final accent = CupertinoDynamicColor.resolve(
      tint ?? CupertinoColors.label,
      context,
    );
    final shape = circular ? BoxShape.circle : BoxShape.rectangle;
    final radius = circular
        ? null
        : BorderRadius.circular(GinkgoRadii.button);

    if (!enabled) {
      return GinkgoButtonStyleSpec(
        decoration: BoxDecoration(
          color: variant == GinkgoIconButtonVariant.tonal
              ? CupertinoColors.quaternarySystemFill.resolveFrom(context)
              : const Color(0x00000000),
          shape: shape,
          borderRadius: radius,
          border: variant == GinkgoIconButtonVariant.tonal
              ? Border.all(
                  color: separator.withValues(alpha: 0.20),
                  width: GinkgoSpacing.hairline,
                )
              : null,
        ),
        foreground: CupertinoColors.tertiaryLabel.resolveFrom(context),
        useLightSpinner: false,
      );
    }

    final focusRing = focused
        ? CupertinoTheme.of(context).primaryColor.withValues(alpha: 0.45)
        : null;

    switch (variant) {
      case GinkgoIconButtonVariant.tonal:
        final fill = pressed
            ? Color.alphaBlend(
                CupertinoColors.tertiarySystemFill
                    .resolveFrom(context)
                    .withValues(alpha: 0.9),
                surface,
              )
            : hovered
            ? Color.alphaBlend(
                CupertinoColors.tertiarySystemFill
                    .resolveFrom(context)
                    .withValues(alpha: 0.55),
                surface,
              )
            : surface;
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(
            color: fill,
            shape: shape,
            borderRadius: radius,
            border: Border.all(
              color: separator.withValues(
                alpha: hovered ? (dark ? 0.52 : 0.44) : (dark ? 0.34 : 0.26),
              ),
              width: GinkgoSpacing.hairline,
            ),
            boxShadow: dark || pressed ? null : GinkgoElevation.xs,
          ),
          foreground: accent,
          useLightSpinner: false,
          focusRingColor: focusRing,
        );

      case GinkgoIconButtonVariant.ghost:
        final fill = pressed
            ? CupertinoColors.tertiarySystemFill
                  .resolveFrom(context)
                  .withValues(alpha: dark ? 0.85 : 0.72)
            : hovered
            ? CupertinoColors.tertiarySystemFill
                  .resolveFrom(context)
                  .withValues(alpha: dark ? 0.55 : 0.45)
            : const Color(0x00000000);
        return GinkgoButtonStyleSpec(
          decoration: BoxDecoration(
            color: fill,
            shape: shape,
            borderRadius: radius,
          ),
          foreground: tint != null
              ? accent
              : hovered
              ? CupertinoColors.label.resolveFrom(context)
              : CupertinoColors.secondaryLabel.resolveFrom(context),
          useLightSpinner: false,
          focusRingColor: focusRing,
        );
    }
  }

  /// Hairline outer border for [GinkgoSegmentedControl].
  static BoxDecoration segmentedTrackDecoration(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return BoxDecoration(
      color: CupertinoColors.tertiarySystemFill
          .resolveFrom(context)
          .withValues(alpha: dark ? 0.65 : 0.55),
      borderRadius: BorderRadius.circular(GinkgoRadii.compact),
      border: Border.all(
        color: CupertinoColors.separator
            .resolveFrom(context)
            .withValues(alpha: dark ? 0.32 : 0.22),
        width: GinkgoSpacing.hairline,
      ),
    );
  }

  /// Desktop modal dialog elevated card decoration.
  static BoxDecoration desktopModalDecoration(
    BuildContext context, {
    required double radius,
  }) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return BoxDecoration(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: GinkgoSurfaceTokens.borderColor(context, emphasized: true),
        width: GinkgoSurfaceTokens.borderWidth,
      ),
      boxShadow: dark
          ? [
              const BoxShadow(
                color: Color(0x66000000),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ]
          : GinkgoElevation.xxl,
    );
  }
}
