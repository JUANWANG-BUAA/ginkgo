import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/design/tokens/radii.dart';

/// Layout breakpoints and structural dimensions.
abstract final class GinkgoLayout {
  // Breakpoints
  static const double desktopBreakpoint = 760.0;

  // Sidebar & Navigation Dimensions
  static const double desktopSidebarWidth = 228.0;
  static const double desktopWindowControlsWidth = 80.0;
  static const double desktopSidebarCollapsedWidth = 0.0;
  static const double desktopBrandBadgeSize = 34.0;
  static const double desktopAboutBadgeSize = 30.0;
  static const double desktopLoginCompactBadgeSize = 64.0;

  // Content Dimensions & Max Bounds
  static const double rowHeight = 52.0;
  static const double desktopRowHeight = 40.0;
  static const double formMaxWidth = 420.0;
  static const double desktopContentMaxWidth = 960.0;
  static const double desktopWideContentMaxWidth = 1180.0;
  static const double desktopSplitBreakpoint = 840.0;
  static const double desktopDetailMinWidth = 420.0;
  static const double desktopAgendaMetaWidth = 220.0;
  static const double desktopAgendaSplitWidth = 460.0;
  static const double desktopMasterPaneWidth = 360.0;
  static const double desktopScheduleInspectorWidth = 320.0;
  static const double desktopTodaySideColumnWidth = 340.0;
  static const double desktopGradeScoreColWidth = 84.0;
  static const double desktopGradeCreditColWidth = 72.0;
  static const double desktopGradeTypeColWidth = 110.0;
  static const double desktopGradeCodeColWidth = 110.0;
  static const double desktopTableRowMinHeight = 44.0;
  static const double desktopPickerMaxWidth = 360.0;
  static const double desktopPickerMaxHeight = 440.0;
  static const double desktopCommandPaletteMaxWidth = 520.0;
  static const double desktopCommandPaletteMaxHeight = 464.0;
  static const double desktopDialogMaxWidth = 600.0;
  static const double desktopIconTileSize = 36.0;
  static const double desktopToolbarButtonWidth = 32.0;
  static const double desktopToolbarButtonHeight = 30.0;
  static const double desktopSidebarIndicatorWidth = 3.0;
  static const double desktopSidebarIndicatorHeight = 14.0;
  static const double desktopScrollbarThickness = 4.0;
  static const double walletCardMinHeight = 206.0;
  static const double walletCardDesktopMaxWidth = 400.0;
  static const double walletCardBorderWidth = 0.8;

  // Responsive Helpers
  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  static bool isDesktopPlatform(BuildContext context) =>
      isDesktop(context) &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  static double panelRadius(BuildContext context) =>
      isDesktop(context) ? GinkgoRadii.desktopCard : GinkgoRadii.group;
}
