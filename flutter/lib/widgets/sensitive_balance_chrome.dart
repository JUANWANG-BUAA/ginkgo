import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Shared desktop/mobile trailing toolbar for read-only secondary pages:
/// optional privacy visibility toggle paired with a refresh action.
///
/// Privacy eye semantics match visible state directly:
/// - `revealed == true`: open eye (`CupertinoIcons.eye`)
/// - `revealed == false`: slashed eye (`CupertinoIcons.eye_slash`)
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

  static const double _iconSize = 21.0;
  static const double _busyIndicatorSize = 17.0;

  Widget _button({
    required Key? key,
    required String label,
    String? hint,
    bool? toggled,
    required VoidCallback? onPressed,
    required Widget icon,
    bool isBusy = false,
  }) {
    if (desktop) {
      return AppleToolbarButton(
        key: key,
        label: label,
        busy: isBusy,
        onPressed: onPressed,
        child: icon,
      );
    }
    final btn = CupertinoButton(
      key: key,
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      onPressed: onPressed,
      child: icon,
    );
    if (toggled == null) return btn;
    return Semantics(
      label: label,
      hint: hint,
      toggled: toggled,
      button: true,
      child: ExcludeSemantics(child: btn),
    );
  }

  @override
  Widget build(BuildContext context) {
    final toggleLabel = revealed ? hideLabel : showLabel;
    final toggleHint = revealed ? '当前已显示，双击隐藏' : '当前已隐藏，双击显示';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showToggle && onToggleVisibility != null) ...[
          _button(
            key: toggleKey,
            label: toggleLabel,
            hint: toggleHint,
            toggled: revealed,
            onPressed: onToggleVisibility,
            icon: Icon(
              revealed ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
              size: _iconSize,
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
              ? const GinkgoActivity(size: _busyIndicatorSize)
              : Icon(
                  CupertinoIcons.refresh,
                  size: _iconSize,
                  semanticLabel: refreshLabel,
                ),
        ),
      ],
    );
  }
}

/// Adaptive grouped Cupertino scaffold shared by secondary account/metric pages:
/// desktop uses an inline [ApplePageHeader] sliver, while mobile uses a compact
/// [CupertinoNavigationBar] over a safe-area [CustomScrollView] with optional
/// pull-to-refresh.
class AdaptiveGroupedPageScaffold extends StatelessWidget {
  const AdaptiveGroupedPageScaffold({
    super.key,
    required this.title,
    required this.section,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.trailingBuilder,
    this.pinnedHeader,
    this.onRefresh,
    this.scrollKey,
  });

  final String title;
  final String section;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final Widget? Function(bool desktop)? trailingBuilder;
  final Widget? pinnedHeader;
  final Future<void> Function()? onRefresh;
  final Key? scrollKey;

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
          key: scrollKey,
          slivers: [
            ApplePageHeader(
              largeTitle: Text(title),
              section: section,
              subtitle: subtitle,
              icon: icon,
              trailing: trailing,
            ),
            if (onRefresh != null)
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
            if (pinnedHeader != null) PinnedHeaderSliver(child: pinnedHeader!),
            SliverList.list(children: children),
          ],
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: background,
      navigationBar: CupertinoNavigationBar(
        middle: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: trailing,
      ),
      child: SafeArea(
        child: CustomScrollView(
          key: scrollKey,
          slivers: [
            if (onRefresh != null)
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
            if (pinnedHeader != null) PinnedHeaderSliver(child: pinnedHeader!),
            SliverList.list(children: children),
          ],
        ),
      ),
    );
  }
}
