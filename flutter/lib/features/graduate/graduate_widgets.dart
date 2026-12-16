import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

import 'graduate_presentation.dart';

/// Credit values the school did not provide stay "未确认"; they never read as
/// a confirmed zero.
String graduateCreditLabel(num? value) =>
    value == null ? '未确认' : academicNumber(value);

/// One labeled statistic in a quiet row. A value may keep its own weight and
/// color so a pending amount never reads like a confirmed one.
class GraduateStat {
  const GraduateStat(this.label, this.value, {this.weight, this.color});

  final String label, value;
  final FontWeight? weight;
  final Color? color;
}

/// A wrapping row of labeled statistics.
class GraduateStatRow extends StatelessWidget {
  const GraduateStatRow(
    this.stats, {
    super.key,
    this.spacing = GinkgoSpacing.md,
    this.runSpacing = GinkgoSpacing.small,
  });

  final List<GraduateStat> stats;
  final double spacing, runSpacing;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: spacing,
    runSpacing: runSpacing,
    children: [
      for (final stat in stats)
        Text(
          '${stat.label} ${stat.value}',
          style: GinkgoTypography.footnote.copyWith(
            fontWeight: stat.weight,
            color: stat.color,
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        ),
    ],
  );
}

/// Credit ratio bar: the recognized portion over an optional pending portion,
/// on a quiet track. Shared by the execution report and the credit map.
class GraduateCreditBar extends StatelessWidget {
  const GraduateCreditBar({
    super.key,
    required this.value,
    this.pendingValue = 0,
    this.valueColor,
    this.pendingColor,
    this.height = GinkgoSpacing.compact,
    this.borderRadius = GinkgoRadii.pill,
    this.semanticLabel,
  });

  /// Recognized share of the requirement, 0 to 1.
  final double value;

  /// Pending share of the requirement, drawn behind the recognized portion.
  final double pendingValue;
  final Color? valueColor, pendingColor;
  final double height, borderRadius;
  final String? semanticLabel;

  static const Color _lightTrack = Color(0xFFE5E7EB);
  static const Color _darkTrack = Color(0xFF2C2C2E);

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final trackColor = dark ? _darkTrack : _lightTrack;
    final resolvedMain = valueColor ?? GinkgoColors.accent.resolveFrom(context);
    final resolvedPending =
        pendingColor ?? graduatePendingBarColor.resolveFrom(context);
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: trackColor)),
            if (pendingValue > 0)
              FractionallySizedBox(
                widthFactor: (value + pendingValue).clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadius),
                    color: resolvedPending,
                  ),
                  child: SizedBox(height: height),
                ),
              ),
            if (value > 0)
              FractionallySizedBox(
                widthFactor: value.clamp(0.0, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadius),
                    color: resolvedMain,
                  ),
                  child: SizedBox(height: height),
                ),
              ),
          ],
        ),
      ),
    );
    if (semanticLabel == null) return bar;
    return Semantics(
      label: semanticLabel,
      value: '${(value * 100).round()}%',
      child: bar,
    );
  }
}

/// Three-item dot legend explaining recognized, pending, and remaining colors.
class GraduateCreditLegend extends StatelessWidget {
  const GraduateCreditLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final items = [
      (color: GinkgoColors.accent.resolveFrom(context), label: '已认定'),
      (color: graduatePendingLegendColor.resolveFrom(context), label: '待考核/在修'),
      (
        color: dark ? const Color(0xFF48484A) : const Color(0xFFD1D5DB),
        label: '尚需',
      ),
    ];

    return Wrap(
      spacing: GinkgoSpacing.md,
      runSpacing: GinkgoSpacing.xs,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(
                  width: GinkgoSpacing.small,
                  height: GinkgoSpacing.small,
                ),
              ),
              const SizedBox(width: GinkgoSpacing.xs),
              Text(
                item.label,
                style: GinkgoTypography.caption.copyWith(color: secondary),
              ),
            ],
          ),
      ],
    );
  }
}

/// Numeric fields are projected by Rust; pending credits never reduce the gap.
class GraduateCreditProgress extends StatelessWidget {
  const GraduateCreditProgress({super.key, required this.progress});

  final GraduateProgress progress;

  @override
  Widget build(BuildContext context) {
    final required = progress.requiredCredits;
    final earned = progress.earned;
    final pending = progress.pending;
    final ratio = progress.earnedRatio;
    final remaining = progress.remaining;
    final pct = ratio == null ? null : (ratio * 100).round();
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final successColor = GinkgoColors.statusSuccess.resolveFrom(context);
    final dividerColor = GinkgoSurfaceTokens.dividerColor(context);
    final met = remaining != null && remaining <= 0;

    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '培养方案学分进度',
                  style: GinkgoTypography.footnote.copyWith(
                    fontWeight: FontWeight.w500,
                    color: secondary,
                  ),
                ),
              ),
              const SizedBox(width: GinkgoSpacing.sm),
              SoftStatusTag(
                label: pct == null ? '待确认' : '$pct% 已认定',
                tone: pct == null
                    ? StatusTone.uncertain
                    : (met ? StatusTone.success : StatusTone.accent),
              ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.xs),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: graduateCreditLabel(earned),
                  style: GinkgoTypography.largeTitle.copyWith(
                    fontSize: GinkgoTypography.metricProminentSize,
                    fontWeight: FontWeight.w700,
                    color: labelColor,
                    fontFeatures: GinkgoTypography.tabularDigits,
                  ),
                ),
                TextSpan(
                  text: ' / ${graduateCreditLabel(required)} 学分',
                  style: GinkgoTypography.callout.copyWith(
                    fontWeight: FontWeight.w500,
                    color: secondary,
                    fontFeatures: GinkgoTypography.tabularDigits,
                  ),
                ),
              ],
            ),
          ),
          if (ratio != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            GraduateCreditBar(
              value: ratio,
              pendingValue: progress.pendingRatio,
              semanticLabel: '已认定学分占要求的比例',
            ),
            const SizedBox(height: GinkgoSpacing.sm),
            const GraduateCreditLegend(),
          ],
          const SizedBox(height: GinkgoSpacing.md),
          ColoredBox(
            color: dividerColor,
            child: const SizedBox(height: GinkgoSpacing.hairline),
          ),
          const SizedBox(height: GinkgoSpacing.md),
          MetricBreakdownRow(
            items: [
              MetricBreakdownItem(
                label: '方案已认定',
                value: graduateCreditLabel(earned),
                valueColor: earned == null ? secondary : successColor,
              ),
              MetricBreakdownItem(
                label: '要求学分',
                value: graduateCreditLabel(required),
              ),
              if (pending != null)
                MetricBreakdownItem(
                  label: '待考核',
                  value: graduateCreditLabel(pending),
                  valueColor: pending > 0
                      ? GinkgoColors.statusPending.resolveFrom(context)
                      : secondary,
                ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.md),
          Wrap(
            spacing: GinkgoSpacing.sm,
            runSpacing: GinkgoSpacing.xs,
            children: [
              SoftStatusTag(
                label: '尚需 ${graduateCreditLabel(remaining)}',
                tone: met ? StatusTone.success : StatusTone.neutral,
              ),
              if (required == 0)
                const SoftStatusTag(
                  label: '本项无最低学分要求',
                  tone: StatusTone.neutral,
                )
              else if (required == null || earned == null)
                const SoftStatusTag(
                  label: '学分信息不完整',
                  tone: StatusTone.uncertain,
                  icon: CupertinoIcons.question_circle,
                ),
              if (pending != null && pending > 0)
                SoftStatusTag(
                  label: '待考核 ${graduateCreditLabel(pending)}',
                  tone: StatusTone.pending,
                  icon: CupertinoIcons.clock,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A collapsible block. The page owns the expanded state so a reload can
/// restore it.
class GraduateDisclosure extends StatefulWidget {
  const GraduateDisclosure({
    super.key,
    required this.title,
    this.subtitle,
    this.summary,
    this.initiallyExpanded = false,
    this.onExpanded,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final Widget? summary;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpanded;
  final List<Widget> children;

  @override
  State<GraduateDisclosure> createState() => _GraduateDisclosureState();
}

class _GraduateDisclosureState extends State<GraduateDisclosure> {
  late bool expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppleListTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: GinkgoTypography.bodyCondensed.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.subtitle != null) ...[
              const SizedBox(height: GinkgoSpacing.compact),
              Text(
                widget.subtitle!,
                style: GinkgoTypography.footnote.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
            if (widget.summary != null) ...[
              const SizedBox(height: GinkgoSpacing.medium),
              widget.summary!,
            ],
          ],
        ),
        trailing: Icon(
          expanded ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
          size: GinkgoIconTokens.chevron,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
        onTap: () {
          setState(() => expanded = !expanded);
          widget.onExpanded?.call(expanded);
        },
      ),
      if (expanded) ...widget.children,
    ],
  );
}

/// One category of the execution report: its credit position and the way into
/// the courses it contains.
class GraduateCategoryRow extends StatelessWidget {
  const GraduateCategoryRow({
    super.key,
    required this.section,
    required this.onCourses,
    required this.expanded,
    required this.onExpanded,
  });

  final GraduateSection section;
  final VoidCallback onCourses;
  final bool expanded;
  final ValueChanged<bool> onExpanded;

  @override
  Widget build(BuildContext context) {
    final progress = section.progress;
    final required = progress?.requiredCredits;
    final earned = progress?.earned;
    final remaining = progress?.remaining;
    final pending = progress?.pending;
    final count = section.rows.where((row) => row.isCourse).length;
    return GraduateDisclosure(
      key: ValueKey(section.title),
      initiallyExpanded: expanded,
      onExpanded: onExpanded,
      title: section.title,
      subtitle: progress == null
          ? '$count 条课程记录'
          : '已认定 ${academicNumber(earned)} / 要求 ${academicNumber(required)} 学分',
      summary: progress == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (progress.earnedRatio case final ratio?) ...[
                  GraduateCreditBar(
                    value: ratio,
                    pendingValue: progress.pendingRatio,
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                ],
                GraduateStatRow([
                  GraduateStat('尚需', graduateCreditLabel(remaining)),
                  if (pending != null && pending > 0)
                    GraduateStat(
                      '待考核',
                      academicNumber(pending),
                      weight: FontWeight.w500,
                      color: GinkgoColors.statusPending.resolveFrom(context),
                    ),
                ]),
              ],
            ),
      children: [
        for (final row in section.rows.where((row) => !row.isCourse))
          AcademicFactRow(label: row.title, value: row.detail),
        if (count > 0)
          AppleListTile(
            title: Text(
              '查看本类课程',
              style: GinkgoTypography.callout.copyWith(
                color: CupertinoTheme.of(context).primaryColor,
              ),
            ),
            additionalInfo: Text('$count 条'),
            trailing: const CupertinoListTileChevron(),
            onTap: onCourses,
          ),
      ],
    );
  }
}
