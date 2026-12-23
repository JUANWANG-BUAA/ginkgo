import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_controls.dart';
import 'package:ginkgo_mirror/widgets/apple_surfaces.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

class AppleRefreshPageHeader extends StatelessWidget {
  const AppleRefreshPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.leading,
    this.section = '空间资源',
    this.refreshLabel,
    this.busy = false,
    this.onRefresh,
    this.refreshKey,
    this.fitTitle = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? leading;
  final String section;
  final String? refreshLabel;
  final bool busy;
  final Future<void> Function()? onRefresh;

  /// A stable identity for the refresh action, used by tests and by pages
  /// that address the action directly.
  final Key? refreshKey;

  /// Keep a distinguishing suffix visible in the fixed-height phone header.
  final bool fitTitle;

  @override
  Widget build(BuildContext context) => ApplePageHeader(
    largeTitle: fitTitle && !AppleDesign.desktop(context)
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(title),
          )
        : Text(title),
    leading: leading,
    section: section,
    subtitle: subtitle,
    icon: icon,
    border: null,
    trailing: refreshLabel == null
        ? null
        : AppleToolbarButton(
            key: refreshKey,
            label: refreshLabel!,
            busy: busy,
            onPressed: busy || onRefresh == null ? null : () => onRefresh!(),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(busy),
              tween: Tween<double>(begin: 0.86, end: 1.0),
              duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
              curve: GinkgoMotion.spring,
              builder: (context, value, child) => Opacity(
                opacity: value.clamp(0.0, 1.0),
                child: Transform.scale(scale: value, child: child),
              ),
              child: busy
                  ? const GinkgoActivity(size: 17)
                  : const Icon(CupertinoIcons.refresh, size: 22),
            ),
          ),
  );
}

class AppleStatusSection extends StatelessWidget {
  const AppleStatusSection({
    super.key,
    required this.title,
    required this.description,
    this.action,
    this.onAction,
    this.error = false,
    this.animateSize = true,
  });

  final String title;
  final String description;
  final String? action;
  final VoidCallback? onAction;
  final bool error;
  final bool animateSize;

  @override
  Widget build(BuildContext context) => AppleSection(
    animateSize: animateSize,
    children: [
      AppleEmptyState(
        title: title,
        description: description,
        action: action ?? (onAction == null ? null : '重试'),
        onAction: onAction,
        error: error,
      ),
    ],
  );
}
