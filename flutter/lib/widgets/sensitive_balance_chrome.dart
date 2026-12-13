import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Shared desktop/mobile trailing toolbar for read-only balance & amount pages
/// (campus card, finance, network account): optional privacy visibility toggle
/// paired with a refresh action.
class SensitiveBalanceToolbar extends StatelessWidget {
  const SensitiveBalanceToolbar({
    super.key,
    required this.desktop,
    required this.busy,
    required this.refreshKey,
    required this.refreshLabel,
    required this.onRefresh,
    this.showToggle = false,
    this.revealed = true,
    this.toggleKey,
    this.hideLabel = '隐藏金额',
    this.showLabel = '显示金额',
    this.onToggleVisibility,
  });

  final bool desktop;
  final bool busy;
  final Key refreshKey;
  final String refreshLabel;
  final VoidCallback onRefresh;
  final bool showToggle;
  final bool revealed;
  final Key? toggleKey;
  final String hideLabel;
  final String showLabel;
  final VoidCallback? onToggleVisibility;

  static const Size _toolbarTapSize = Size(48, 48);

  Widget _button({
    required Key? key,
    required String label,
    required VoidCallback? onPressed,
    required Widget icon,
    bool isBusy = false,
  }) => desktop
      ? AppleToolbarButton(
          key: key,
          label: label,
          busy: isBusy,
          onPressed: onPressed,
          child: icon,
        )
      : CupertinoButton(
          key: key,
          padding: EdgeInsets.zero,
          minimumSize: _toolbarTapSize,
          onPressed: onPressed,
          child: icon,
        );

  @override
  Widget build(BuildContext context) {
    final toggleLabel = revealed ? hideLabel : showLabel;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showToggle && onToggleVisibility != null) ...[
          _button(
            key: toggleKey,
            label: toggleLabel,
            onPressed: onToggleVisibility,
            icon: Icon(
              revealed ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
              semanticLabel: toggleLabel,
            ),
          ),
          if (desktop) const SizedBox(width: GinkgoSpacing.xs),
        ],
        _button(
          key: refreshKey,
          label: refreshLabel,
          isBusy: busy,
          onPressed: busy ? null : onRefresh,
          icon: busy
              ? const CupertinoActivityIndicator(radius: 9)
              : Icon(CupertinoIcons.refresh, semanticLabel: refreshLabel),
        ),
      ],
    );
  }
}

/// Adaptive grouped Cupertino scaffold shared by secondary account pages:
/// desktop uses an inline [ApplePageHeader] sliver, while mobile uses a compact
/// [CupertinoNavigationBar] over a safe-area [ListView].
class AdaptiveGroupedPageScaffold extends StatelessWidget {
  const AdaptiveGroupedPageScaffold({
    super.key,
    required this.title,
    required this.section,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.trailingBuilder,
  });

  final String title;
  final String section;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final Widget? Function(bool desktop)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    final desktop = AppleDesign.desktop(context);
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    final trailing = trailingBuilder?.call(desktop);

    if (desktop) {
      return CupertinoPageScaffold(
        backgroundColor: background,
        child: CustomScrollView(
          slivers: [
            ApplePageHeader(
              largeTitle: Text(title),
              section: section,
              subtitle: subtitle,
              icon: icon,
              trailing: trailing,
            ),
            SliverList.list(children: children),
          ],
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(title),
        trailing: trailing,
      ),
      child: SafeArea(child: ListView(children: children)),
    );
  }
}
