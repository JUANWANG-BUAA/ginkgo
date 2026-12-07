import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// Publishes the desktop content pane's available width and sidebar state so
/// headers, toolbars, and page bodies stay aligned without using full-window
/// [MediaQuery] widths.
class DesktopContentScope extends InheritedWidget {
  const DesktopContentScope({
    super.key,
    required this.paneWidth,
    required this.sidebarCollapsed,
    this.onExpandSidebar,
    required super.child,
  });

  final double paneWidth;
  final bool sidebarCollapsed;
  final VoidCallback? onExpandSidebar;

  static DesktopContentScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DesktopContentScope>();

  static double availableWidth(BuildContext context) =>
      maybeOf(context)?.paneWidth ?? MediaQuery.sizeOf(context).width;

  static bool canSplit(BuildContext context) =>
      GinkgoLayout.isDesktopPlatform(context) &&
      availableWidth(context) >= GinkgoLayout.desktopSplitBreakpoint;

  static double desktopInsetFor(
    BuildContext context, {
    double maxWidth = GinkgoLayout.desktopContentMaxWidth,
  }) {
    final scope = maybeOf(context);
    if (scope != null) return 0.0;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return screenWidth > maxWidth ? (screenWidth - maxWidth) / 2 : 0.0;
  }

  @override
  bool updateShouldNotify(DesktopContentScope oldWidget) =>
      oldWidget.paneWidth != paneWidth ||
      oldWidget.sidebarCollapsed != sidebarCollapsed ||
      oldWidget.onExpandSidebar != onExpandSidebar;
}
