import 'package:flutter/cupertino.dart';

/// 4pt / 8pt spatial layout scale matching Apple Human Interface Guidelines.
abstract final class GinkgoSpacing {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const edgeInsetsFocusRow = EdgeInsets.symmetric(
    horizontal: base,
    vertical: 14,
  );
  static const edgeInsetsFocusMargin = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  // Insets
  static const pageInset = 16.0;
  static const desktopPageInset = 24.0;

  static const edgeInsetsPage = EdgeInsets.symmetric(horizontal: pageInset);
  static const edgeInsetsDesktopPage = EdgeInsets.fromLTRB(
    desktopPageInset,
    22,
    desktopPageInset,
    6,
  );
  static const edgeInsetsDesktopHeader = EdgeInsets.fromLTRB(
    desktopPageInset,
    14,
    desktopPageInset,
    12,
  );
  static const edgeInsetsCard = EdgeInsets.all(base);
  static const edgeInsetsListTile = EdgeInsets.symmetric(
    horizontal: base,
    vertical: 10,
  );
  static const edgeInsetsDesktopListTile = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 7,
  );
  static const edgeInsetsDesktopSidebarItem = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 5,
  );
  static const edgeInsetsDesktopSidebarSearch = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  );
  static const edgeInsetsDesktopBrand = EdgeInsets.fromLTRB(12, 10, 12, 10);
  static const edgeInsetsDesktopPickerHeader = EdgeInsets.fromLTRB(
    16,
    12,
    12,
    10,
  );
  static const edgeInsetsDesktopPickerRow = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 8,
  );
  static const edgeInsetsDesktopBento = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: md,
  );
  static const edgeInsetsDesktopTableHeader = EdgeInsets.symmetric(
    horizontal: base,
    vertical: sm,
  );
  static const edgeInsetsDesktopTableRow = EdgeInsets.symmetric(
    horizontal: base,
    vertical: md,
  );
  static const edgeInsetsDesktopInspector = EdgeInsets.all(base);
  static const edgeInsetsBadge = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 5,
  );
  static const edgeInsetsPickerAction = EdgeInsets.symmetric(horizontal: 12);
  static const edgeInsetsPickerCompactAction = EdgeInsets.symmetric(
    horizontal: 8,
  );
  static const edgeInsetsPickerTitle = EdgeInsets.only(top: 6);
  static const edgeInsetsSectionStart = EdgeInsets.only(top: 20);
  static const edgeInsetsDesktopSectionTitle = EdgeInsets.fromLTRB(
    base,
    0,
    base,
    xs,
  );
  static EdgeInsets desktopCourse(double? artworkWidth) => EdgeInsets.only(
    left: artworkWidth == null ? base : xl,
    top: base,
    bottom: base,
    right: artworkWidth ?? base,
  );
  static const edgeInsetsDesktopSectionStart = EdgeInsets.only(top: 14);
  static const desktopTrafficLightInset = 32.0;
  static const desktopLoginTopGap = 16.0;
  static const desktopLoginViewportThreshold = 820.0;
  static const edgeInsetsStatusGlyphAlignment = EdgeInsets.only(top: 2);
  static const edgeInsetsBalanceHero = EdgeInsets.symmetric(
    horizontal: pageInset,
    vertical: 20,
  );
  static const edgeInsetsFact = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 13,
  );

  static EdgeInsets summaryStart({
    required bool single,
    required bool desktop,
  }) => EdgeInsets.only(top: single ? 14 : (desktop ? 18 : 20));

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double compact = 5.0;
  static const double small = 6.0;
  static const double medium = 10.0;
  static const double inset = 14.0;
  static const double lg = 20.0;
  static const double spacious = 28.0;
  static const double touchTarget = 48.0;
  static const double hairline = 0.5;
  static const double opticalIconInset = 1.0;
  static const double meterBarHeight = 3.0;
  static const double factLabelWidth = 124.0;
  static const double metricColumnWidth = 108.0;
  static const double metricGridSpacing = 18.0;
  static const double bottomScrollClearance = 96.0;
  static const double wheelPickerHeight = 216.0;

  static const EdgeInsets edgeInsetsNavigationBack = EdgeInsets.symmetric(
    horizontal: 2,
  );
  static const EdgeInsets edgeInsetsWalletCard = EdgeInsets.all(lg);
  static const EdgeInsets edgeInsetsFreshnessHeader = EdgeInsets.fromLTRB(
    xxl,
    md,
    xxl,
    xs,
  );

  static EdgeInsets badgeInsets({
    required bool compact,
    required bool largeText,
  }) => EdgeInsets.symmetric(
    horizontal: compact ? 6 : 8,
    vertical: largeText ? 4 : (compact ? 2 : 3),
  );
}
