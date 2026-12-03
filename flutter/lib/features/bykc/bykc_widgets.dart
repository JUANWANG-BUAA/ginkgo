import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

import 'package:ginkgo_mirror/application/bykc.dart';

/// A compact tag used for course categories, enrollment and results.
class BykcLabel extends StatelessWidget {
  const BykcLabel({
    super.key,
    required this.text,
    this.positive = false,
    this.tint,
  });
  final String text;
  final bool positive;
  final Color? tint;
  @override
  Widget build(BuildContext context) {
    final color =
        tint ??
        (positive
            ? CupertinoColors.systemGreen.resolveFrom(context)
            : CupertinoColors.secondaryLabel.resolveFrom(context));
    return Container(
      padding: GinkgoSpacing.badgeInsets(compact: true, largeText: false),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(GinkgoRadii.badge),
      ),
      child: Text(
        text,
        style: GinkgoTypography.caption.copyWith(
          color: color,
          fontWeight: (positive || tint != null)
              ? FontWeight.w600
              : FontWeight.w500,
        ),
      ),
    );
  }
}

/// One metadata line of a course card, such as its time or its classroom.
class BykcMetadata extends StatelessWidget {
  const BykcMetadata({
    super.key,
    required this.icon,
    required this.text,
    this.prominent = false,
    this.auxiliary = false,
  });
  final IconData icon;
  final String text;
  final bool prominent, auxiliary;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: GinkgoSpacing.edgeInsetsStatusGlyphAlignment,
        child: Icon(
          icon,
          size: 14,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      const SizedBox(width: GinkgoSpacing.sm),
      Expanded(
        child: Text(
          text,
          style: (auxiliary
                  ? GinkgoTypography.caption
                  : GinkgoTypography.subheadline)
              .copyWith(
                fontWeight: prominent ? FontWeight.w500 : FontWeight.w400,
                color: prominent
                    ? CupertinoColors.label.resolveFrom(context)
                    : CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
        ),
      ),
    ],
  );
}

/// The heading of one BYKC section, with an optional explanatory line.
class BykcSectionHeading extends StatelessWidget {
  const BykcSectionHeading({super.key, required this.title, this.detail});
  final String title;
  final String? detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      GinkgoSpacing.xl,
      GinkgoSpacing.xl,
      GinkgoSpacing.xl,
      GinkgoSpacing.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GinkgoTypography.headline.copyWith(
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: GinkgoSpacing.compact),
          Text(
            detail!,
            style: GinkgoTypography.subheadline.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ],
    ),
  );
}

/// One row of a rounded BYKC card group. The group keeps a continuous
/// surface and separates its rows with a hairline.
class BykcCardRow extends StatelessWidget {
  const BykcCardRow({
    super.key,
    required this.child,
    this.first = false,
    this.last = false,
  });

  /// The row content, drawn on the shared card surface.
  final Widget child;

  /// Whether this row opens the group, so its top corners are rounded.
  final bool first;

  /// Whether this row closes the group, so its bottom corners are rounded
  /// and no separator follows it.
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: GinkgoSpacing.edgeInsetsPage,
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(first ? 20 : 0),
        bottom: Radius.circular(last ? 20 : 0),
      ),
      child: ColoredBox(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        child: Column(
          children: [
            child,
            if (!last)
              Padding(
                padding: GinkgoSpacing.edgeInsetsPage,
                child: Container(
                  height: GinkgoSpacing.hairline,
                  color: CupertinoColors.separator
                      .resolveFrom(context)
                      .withValues(alpha: 0.2),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Progress of one required category reported by the school.
class BykcStatisticsCard extends StatelessWidget {
  const BykcStatisticsCard({super.key, required this.entry});
  final BykcStatisticsEntry entry;
  @override
  Widget build(BuildContext context) {
    final required = entry.requiredCount;
    final completed = entry.completed;
    final complete = entry.complete;
    final status = required == 0
        ? '本项暂无要求'
        : complete
        ? '已完成'
        : '还差 ${required - completed} 项';
    final color = complete
        ? CupertinoColors.systemGreen.resolveFrom(context)
        : CupertinoColors.activeBlue.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsFocusRow,
      child: Semantics(
        label:
            '${entry.category}，${entry.subcategory}，已完成 $completed 项，应完成 $required 项，$status',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: GinkgoSpacing.md,
                runSpacing: GinkgoSpacing.small,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    entry.subcategory,
                    style: const TextStyle(
                      fontSize: AppleDesign.bodyCondensedSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$completed / $required',
                    style: GinkgoTypography.headline.copyWith(
                      color: complete
                          ? color
                          : CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GinkgoSpacing.compact),
              Text(
                status,
                style: GinkgoTypography.caption.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
              if (required > 0) ...[
                const SizedBox(height: GinkgoSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                  child: SizedBox(
                    height: GinkgoSpacing.meterBarHeight,
                    child: ColoredBox(
                      color: CupertinoColors.tertiarySystemFill.resolveFrom(
                        context,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: (completed / required).clamp(0.0, 1.0),
                          child: ColoredBox(color: color),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
