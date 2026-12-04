import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

/// iOS-style unread capsule: semantic label, no color-only meaning.
class ReminderBadge extends StatelessWidget {
  const ReminderBadge({super.key, required this.count, required this.child});
  final int count;
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      if (count > 0)
        Positioned(
          right: -9,
          top: -7,
          child: Semantics(
            label: '$count 条未读提醒',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.xs, vertical: GinkgoSpacing.opticalIconInset),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: BoxDecoration(
                color: CupertinoColors.systemRed.resolveFrom(context),
                borderRadius: BorderRadius.circular(GinkgoRadii.compact),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: CupertinoColors.white,
                  fontSize: GinkgoTypography.tabLabel.fontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
