import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

/// Compact interactive progress & scope card for [HomeworkPage] built on
/// [GinkgoCard].
///
/// Surfaces semester identity, completion rate, course scope management,
/// actionable counts (`待提交`, `已截止`, `已提交`), and a matching proportional bar.
class HomeworkTelemetryCard extends StatelessWidget {
  const HomeworkTelemetryCard({
    super.key,
    required this.pending,
    required this.submitted,
    required this.overdue,
    required this.unknown,
    required this.overduePending,
    required this.termCode,
    required this.demo,
    this.selectedFilter = 0,
    this.onSelectFilter,
    this.onManageRange,
  });

  final int pending;
  final int submitted;
  final int overdue;
  final int unknown;
  final int overduePending;
  final String termCode;
  final bool demo;
  final int selectedFilter;
  final ValueChanged<int>? onSelectFilter;
  final VoidCallback? onManageRange;

  static const double _barHeight = 6.0;
  static const double _dotSize = 7.0;
  static const double _largeScaleThreshold = 1.3;

  @override
  Widget build(BuildContext context) {
    final total = pending + submitted + unknown;
    final activePending = (pending - overduePending).clamp(0, pending);
    final completionRatio = total == 0
        ? 0.0
        : (submitted / total).clamp(0.0, 1.0);
    final complete = total > 0 && submitted == total;
    final pct = complete ? 100 : (completionRatio * 100).round().clamp(0, 99);

    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final trackColor = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final dividerColor = GinkgoSurfaceTokens.dividerColor(context);

    final doneColor = AppleDesign.statusSuccess.resolveFrom(context);
    final activeColor = AppleDesign.statusPending.resolveFrom(context);
    final urgentColor = GinkgoColors.statusDanger.resolveFrom(context);

    final termLabel = formatSchoolTerm(termCode);
    final eyebrow = termLabel.isNotEmpty ? termLabel : '本学期作业';
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final stackHeader = scale >= _largeScaleThreshold;

    final Widget statusTag = total == 0
        ? const SoftStatusTag(
            label: '无作业',
            icon: CupertinoIcons.tray,
            tone: StatusTone.neutral,
          )
        : _CompletionRatePill(pct: pct, complete: complete);

    final rangeButton = onManageRange == null
        ? null
        : GinkgoActionButton(
            key: const Key('homework-course-range'),
            label: '课程范围',
            icon: CupertinoIcons.slider_horizontal_3,
            variant: GinkgoButtonVariant.subtle,
            compact: true,
            pill: true,
            onPressed: onManageRange,
          );

    final kpis = [
      _MetricChip(
        dotColor: activeColor,
        label: '待提交',
        value: '$activePending',
        valueColor: labelColor,
        labelColor: secondary,
        selected: selectedFilter == 0,
        onTap: onSelectFilter == null ? null : () => onSelectFilter!(0),
      ),
      _MetricChip(
        dotColor: overduePending > 0 ? urgentColor : secondary,
        label: '已截止',
        value: '$overduePending',
        valueColor: overduePending > 0 ? urgentColor : secondary,
        labelColor: secondary,
        selected: selectedFilter == 2,
        onTap: onSelectFilter == null ? null : () => onSelectFilter!(2),
      ),
      _MetricChip(
        dotColor: doneColor,
        label: '已提交',
        value: '$submitted',
        valueColor: labelColor,
        labelColor: secondary,
        selected: selectedFilter == 1,
        onTap: onSelectFilter == null ? null : () => onSelectFilter!(1),
      ),
    ];

    return GinkgoCard(
      key: const Key('homework-telemetry-card'),
      margin: const EdgeInsets.fromLTRB(
        GinkgoSpacing.pageInset,
        GinkgoSpacing.sm,
        GinkgoSpacing.pageInset,
        GinkgoSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: GinkgoSpacing.pageInset,
        vertical: GinkgoSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: GinkgoSpacing.sm,
            runSpacing: GinkgoSpacing.xs,
            children: [
              Wrap(
                spacing: GinkgoSpacing.sm,
                runSpacing: GinkgoSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    eyebrow,
                    style: GinkgoTypography.footnote.copyWith(
                      fontWeight: FontWeight.w600,
                      color: secondary,
                    ),
                  ),
                  statusTag,
                ],
              ),
              ?rangeButton,
            ],
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          ColoredBox(
            color: dividerColor,
            child: const SizedBox(height: GinkgoSpacing.hairline),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          if (stackHeader)
            Wrap(
              spacing: GinkgoSpacing.base,
              runSpacing: GinkgoSpacing.sm,
              children: kpis,
            )
          else
            Row(
              children: [
                for (final chip in kpis) Expanded(child: chip),
              ],
            ),
          const SizedBox(height: GinkgoSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(GinkgoRadii.pill),
            child: SizedBox(
              height: _barHeight,
              child: ColoredBox(
                color: trackColor,
                child: total == 0
                    ? const SizedBox.shrink()
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (activePending > 0)
                            Expanded(
                              flex: activePending,
                              child: ColoredBox(color: activeColor),
                            ),
                          if (overduePending > 0)
                            Expanded(
                              flex: overduePending,
                              child: ColoredBox(color: urgentColor),
                            ),
                          if (submitted > 0)
                            Expanded(
                              flex: submitted,
                              child: ColoredBox(color: doneColor),
                            ),
                          if (unknown > 0)
                            Expanded(
                              flex: unknown,
                              child: ColoredBox(
                                color: secondary.withValues(alpha: 0.45),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.dotColor,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
    this.selected = false,
    this.onTap,
  });

  final Color dotColor;
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: HomeworkTelemetryCard._dotSize,
                height: HomeworkTelemetryCard._dotSize,
              ),
            ),
            const SizedBox(width: GinkgoSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.caption2.copyWith(
                  color: selected ? dotColor : labelColor,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: GinkgoSpacing.xs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GinkgoTypography.headline.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w700,
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      alignment: Alignment.centerLeft,
      onPressed: onTap,
      child: content,
    );
  }
}

class _CompletionRatePill extends StatelessWidget {
  const _CompletionRatePill({required this.pct, required this.complete});

  final int pct;
  final bool complete;

  static const double _iconSize = 12.0;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.sm,
    vertical: GinkgoSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final fg = complete
        ? GinkgoColors.statusSuccess.resolveFrom(context)
        : GinkgoColors.accent.resolveFrom(context);
    final bg = complete
        ? (dark ? const Color(0xFF47BD6B) : const Color(0xFF15803D))
              .withValues(alpha: dark ? 0.20 : 0.10)
        : fg.withValues(alpha: dark ? 0.22 : 0.12);

    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(GinkgoRadii.pill),
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                complete
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.chart_pie,
                size: _iconSize,
                color: fg,
              ),
              const SizedBox(width: GinkgoSpacing.xs),
              Flexible(
                child: Text(
                  '已完成',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GinkgoTypography.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: GinkgoSpacing.xs),
              Text(
                '$pct%',
                maxLines: 1,
                style: GinkgoTypography.caption.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: GinkgoTypography.tabularDigits,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
