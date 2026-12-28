import 'package:flutter/cupertino.dart';

/// Semantic colors for Ginkgo across light and dark brightness modes.
/// Aligned with Apple HIG (iOS / macOS) dynamic system materials.
abstract final class GinkgoColors {
  // Brand & Accent (light #15803d achieves >= 5.0:1 contrast with white for
  // crisp white-on-green filled buttons and WCAG AA text on white cards).
  static const accent = CupertinoDynamicColor.withBrightness(
    color: Color(0xff15803d),
    darkColor: Color(0xff47bd6b),
  );

  static const accentSubtle = CupertinoDynamicColor.withBrightness(
    color: Color(0x1a15803d),
    darkColor: Color(0x2447bd6b),
  );

  // Surfaces & Backgrounds
  static const secondaryGroupedBackground =
      CupertinoColors.secondarySystemGroupedBackground;
  static const tertiarySystemFill = CupertinoColors.tertiarySystemFill;

  // Separators & Borders
  static const separator = CupertinoColors.separator;

  // Text & Content
  static const label = CupertinoColors.label;
  static const secondaryLabel = CupertinoColors.secondaryLabel;
  static const tertiaryLabel = CupertinoColors.tertiaryLabel;

  // Status Colors (Success, Pending, Danger, Uncertain, Inactive)
  // Contrast calibrated to ensure WCAG AA readability on grouped surfaces.
  static const statusSuccess = CupertinoDynamicColor.withBrightness(
    color: Color(0xff125a2d),
    darkColor: Color(0xff72d991),
  );

  static const statusPending = CupertinoDynamicColor.withBrightness(
    color: Color(0xff713900),
    darkColor: Color(0xffffbd70),
  );

  static const statusDanger = CupertinoDynamicColor.withBrightness(
    color: Color(0xff982020),
    darkColor: Color(0xffffaaa4),
  );

  static const statusUncertain = CupertinoDynamicColor.withBrightness(
    color: Color(0xff4a4f58),
    darkColor: Color(0xffc4c8d0),
  );

  static const statusInactive = statusUncertain;

  // The timetable uses light type in both appearances.
  static const courseForest = CupertinoDynamicColor.withBrightness(
    color: Color(0xff10483e),
    darkColor: Color(0xff103930),
  );
  static const courseJade = CupertinoDynamicColor.withBrightness(
    color: Color(0xff296e59),
    darkColor: Color(0xff205443),
  );
  static const courseMint = Color(0xffd4f5e2);
  static const courseGold = Color(0xffffdf8a);

  // Resource Category Tints
  static const resourceBlue = CupertinoDynamicColor.withBrightness(
    color: Color(0xff0066cc),
    darkColor: Color(0xff69adff),
  );

  static const resourcePurple = CupertinoDynamicColor.withBrightness(
    color: Color(0xff7446b8),
    darkColor: Color(0xffcfadff),
  );

  static const resourceTeal = CupertinoDynamicColor.withBrightness(
    color: Color(0xff08777c),
    darkColor: Color(0xff66d9df),
  );

  static const connectionOnline = Color(0xff34c759);
  static const connectionOffline = CupertinoColors.systemOrange;

  // Brand Badge Surfaces (matching docs/images/ginkgo-mark.svg)
  static const brandSurface = CupertinoDynamicColor.withBrightness(
    color: Color(0xffe5e4d8),
    darkColor: Color(0xff1e2d22),
  );
  static const brandBorder = CupertinoDynamicColor.withBrightness(
    color: Color(0xff7d8d76),
    darkColor: Color(0xff44604a),
  );

  // Apple Wallet-inspired Campus Pass Card materials
  static const walletCardStart = CupertinoDynamicColor.withBrightness(
    color: Color(0xff134e2b),
    darkColor: Color(0xff0d2417),
  );
  static const walletCardMid = CupertinoDynamicColor.withBrightness(
    color: Color(0xff15803d),
    darkColor: Color(0xff143a26),
  );
  static const walletCardEnd = CupertinoDynamicColor.withBrightness(
    color: Color(0xff1c6e42),
    darkColor: Color(0xff194b30),
  );
  static const walletCardMaskedStart = CupertinoDynamicColor.withBrightness(
    color: Color(0xff1b4332),
    darkColor: Color(0xff0f2018),
  );
  static const walletCardMaskedEnd = CupertinoDynamicColor.withBrightness(
    color: Color(0xff23533d),
    darkColor: Color(0xff152b20),
  );
  static const walletCardWarmGlow = CupertinoDynamicColor.withBrightness(
    color: Color(0xffd97706),
    darkColor: Color(0xfff59e0b),
  );
  static const walletCardCream = Color(0xffe5e4d8);
}
