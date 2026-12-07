import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// Shared two-pane desktop Master-Detail shell with hairline divider and
/// optional Escape dismissal of the active detail selection.
class DesktopSplitPane extends StatelessWidget {
  const DesktopSplitPane({
    super.key,
    required this.master,
    required this.detail,
    this.masterWidth = GinkgoLayout.desktopMasterPaneWidth,
    this.onEscape,
  });

  final Widget master;
  final Widget detail;
  final double masterWidth;
  final VoidCallback? onEscape;

  @override
  Widget build(BuildContext context) {
    final escape = onEscape;
    final detailPane = escape == null
        ? detail
        : CallbackShortcuts(
            key: const Key('split-detail-active'),
            bindings: {const SingleActivator(LogicalKeyboardKey.escape): escape},
            child: Focus(autofocus: true, child: detail),
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: masterWidth, child: master),
        Container(
          width: GinkgoSpacing.hairline,
          color: GinkgoSurfaceTokens.dividerColor(context),
        ),
        Expanded(child: detailPane),
      ],
    );
  }
}

/// Calm empty state displayed in the detail pane before an item is selected.
class DesktopDetailEmptyState extends StatelessWidget {
  const DesktopDetailEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: GinkgoSpacing.edgeInsetsDesktopInspector,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: GinkgoLayout.desktopMasterPaneWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: GinkgoIconTokens.lg,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
            const SizedBox(height: GinkgoSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GinkgoTypography.headline.copyWith(
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GinkgoTypography.desktopSubtitle.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
