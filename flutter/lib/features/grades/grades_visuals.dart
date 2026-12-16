import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';

import 'grades_presentation.dart';

/// Adaptive iOS Hero card for semester grades: switches between weighted
/// average + 4-band distribution and pass/fail credit summary, with an
/// integrated GPA simulator footer trigger.
class GradesInstrumentCard extends StatelessWidget {
  const GradesInstrumentCard({
    super.key,
    required this.data,
    required this.demo,
    this.onToggleSimulator,
  });

  final GradeResponse data;
  final bool demo;
  final VoidCallback? onToggleSimulator;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final summary = data.summary;
    final note = demo
        ? '离线演示'
        : '更新于 ${schoolTimestampLabel(data.fetchedAt)}';
    final passFailOnly = isPassFailOnlyTerm(data);

    if (passFailOnly) {
      final passedCount = countPassedGradeCourses(data.courses);
      return KeyedSubtree(
        key: const Key('grades-instrument-card'),
        child: MetricHeroCard(
          eyebrow: '本学期已获学分',
          trailing: const SoftStatusTag(
            label: '通过制成绩',
            tone: StatusTone.success,
            icon: CupertinoIcons.checkmark_seal_fill,
          ),
          primaryValue: academicNumber(summary.creditTotal),
          primaryUnit: '学分',
          subtitle: '已发布 ${summary.courseCount} 门课程 · 通过制不计入均分与 GPA',
          breakdown: [
            MetricBreakdownItem(
              label: '已发布课程',
              value: '${summary.courseCount} 门',
            ),
            MetricBreakdownItem(
              label: '已通过',
              value: '$passedCount 门',
              valueColor: passedCount == summary.courseCount
                  ? GinkgoColors.statusSuccess.resolveFrom(context)
                  : null,
            ),
          ],
          footer: onToggleSimulator == null
              ? null
              : _SimulatorFooterTrigger(
                  subtitle: '暂无百分制课程',
                  muted: true,
                  onPressed: onToggleSimulator!,
                ),
          sectionFooter: Text(note),
          semanticLabel: '本学期已获学分 ${academicNumber(summary.creditTotal)} 学分',
        ),
      );
    }

    final avg = summary.weightedAverage;
    final gpa = summary.gradePointAverage;
    final avgText = avg?.toStringAsFixed(1) ?? '未提供';
    final gpaText = gpa?.toStringAsFixed(2) ?? '未提供';
    final creditText = academicNumber(summary.creditTotal);

    var tier90 = 0;
    var tier80 = 0;
    var tier70 = 0;
    var tierBelow = 0;
    for (final course in data.courses) {
      final score = parseNumericGradeScore(course);
      if (score == null) continue;
      if (score >= 90) {
        tier90++;
      } else if (score >= 80) {
        tier80++;
      } else if (score >= 70) {
        tier70++;
      } else {
        tierBelow++;
      }
    }
    final scoredCount = tier90 + tier80 + tier70 + tierBelow;

    return KeyedSubtree(
      key: const Key('grades-instrument-card'),
      child: MetricHeroCard(
        eyebrow: '加权平均',
        trailing: SoftStatusTag(
          label: '已发布 ${summary.courseCount} 门',
          tone: StatusTone.accent,
          icon: CupertinoIcons.chart_bar_alt_fill,
        ),
        primaryValue: avgText,
        primaryColor: avg == null ? secondary : null,
        compactPrimary: avg == null,
        visual: scoredCount > 0
            ? _DistributionPanel(
                dark: dark,
                tier90: tier90,
                tier80: tier80,
                tier70: tier70,
                tierBelow: tierBelow,
                scoredCount: scoredCount,
              )
            : null,
        breakdown: [
          MetricBreakdownItem(
            label: '平均绩点',
            value: gpaText,
            valueColor: gpa == null
                ? secondary
                : GinkgoColors.accent.resolveFrom(context),
          ),
          MetricBreakdownItem(label: '总学分', value: creditText),
          if (scoredCount > 0)
            MetricBreakdownItem(
              label: '计分课程',
              value: '$scoredCount / ${summary.courseCount} 门',
              valueColor: secondary,
            ),
        ],
        footer: onToggleSimulator == null
            ? null
            : _SimulatorFooterTrigger(
                subtitle: '推免 / 奖学金自选口径',
                muted: false,
                onPressed: onToggleSimulator!,
              ),
        sectionFooter: Text(note),
        semanticLabel: '加权平均 $avgText，平均绩点 $gpaText，总学分 $creditText',
      ),
    );
  }
}

class _SimulatorFooterTrigger extends StatelessWidget {
  const _SimulatorFooterTrigger({
    required this.subtitle,
    required this.muted,
    required this.onPressed,
  });

  final String subtitle;
  final bool muted;
  final VoidCallback onPressed;

  static const double _stackBreakpoint = 270.0;
  static const double _largeScaleThreshold = 1.3;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoTheme.of(context).primaryColor;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final labelColor = muted
        ? secondary
        : CupertinoColors.label.resolveFrom(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return CupertinoButton(
      key: const Key('grades-simulator-toggle'),
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      onPressed: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: GinkgoSpacing.touchTarget),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < _stackBreakpoint ||
                scale >= _largeScaleThreshold;
            if (stacked) {
              return Row(
                children: [
                  Icon(
                    CupertinoIcons.slider_horizontal_3,
                    size: GinkgoIconTokens.glyphSm,
                    color: muted ? secondary : accent,
                  ),
                  const SizedBox(width: GinkgoSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '均分 / GPA 本地试算',
                          style: GinkgoTypography.subheadline.copyWith(
                            fontWeight: FontWeight.w600,
                            color: labelColor,
                          ),
                        ),
                        const SizedBox(height: GinkgoSpacing.xxs),
                        Text(
                          subtitle,
                          style: GinkgoTypography.caption.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: GinkgoSpacing.xs),
                  const CupertinoListTileChevron(),
                ],
              );
            }
            return Row(
              children: [
                Icon(
                  CupertinoIcons.slider_horizontal_3,
                  size: GinkgoIconTokens.glyphSm,
                  color: muted ? secondary : accent,
                ),
                const SizedBox(width: GinkgoSpacing.sm),
                Expanded(
                  child: Text(
                    '均分 / GPA 本地试算',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GinkgoTypography.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                ),
                const SizedBox(width: GinkgoSpacing.sm),
                Flexible(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: GinkgoTypography.caption.copyWith(color: secondary),
                  ),
                ),
                const SizedBox(width: GinkgoSpacing.xs),
                const CupertinoListTileChevron(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DistributionPanel extends StatelessWidget {
  const _DistributionPanel({
    required this.dark,
    required this.tier90,
    required this.tier80,
    required this.tier70,
    required this.tierBelow,
    required this.scoredCount,
  });

  final bool dark;
  final int tier90;
  final int tier80;
  final int tier70;
  final int tierBelow;
  final int scoredCount;

  static const Color _lightPanelBg = Color(0xFFF6F7FA);
  static const Color _darkPanelBg = Color(0xFF1A1F29);
  static const CupertinoDynamicColor _belowColor =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFD97706),
        darkColor: Color(0xFFF59E0B),
      );
  static const EdgeInsets _panelPadding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.md,
    vertical: GinkgoSpacing.small,
  );

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final successColor = GinkgoColors.statusSuccess.resolveFrom(context);
    final maxBucket = math.max(
      1,
      math.max(math.max(tier90, tier80), math.max(tier70, tierBelow)),
    );
    final pct90 = (tier90 * 100 / scoredCount).round();
    final buckets = [
      ('90+', tier90, successColor),
      ('80–89', tier80, GinkgoColors.resourceBlue.resolveFrom(context)),
      ('70–79', tier70, GinkgoColors.resourcePurple.resolveFrom(context)),
      ('<70', tierBelow, _belowColor.resolveFrom(context)),
    ];
    final labelWidth = measureDistributionColumnWidth(
      context,
      buckets.map((b) => b.$1),
      fontWeight: FontWeight.w500,
    );
    final trailingWidth = measureDistributionColumnWidth(
      context,
      buckets.map((b) => '${b.$2} 门'),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? _darkPanelBg : _lightPanelBg,
        borderRadius: BorderRadius.circular(GinkgoRadii.panel),
      ),
      child: Padding(
        padding: _panelPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '分数段分布',
                  style: GinkgoTypography.caption.copyWith(
                    color: secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '90+ 占比 $pct90%',
                  style: GinkgoTypography.caption.copyWith(
                    color: successColor,
                    fontWeight: FontWeight.w600,
                    fontFeatures: GinkgoTypography.tabularDigits,
                  ),
                ),
              ],
            ),
            const SizedBox(height: GinkgoSpacing.xs),
            for (final (label, count, color) in buckets)
              CompactDistributionBar(
                label: label,
                fraction: count / maxBucket,
                trailing: '$count 门',
                fillColor: color,
                dimmed: count == 0,
                showTrack: true,
                dense: true,
                fixedLabelWidth: labelWidth,
                fixedTrailingWidth: trailingWidth,
              ),
          ],
        ),
      ),
    );
  }
}
