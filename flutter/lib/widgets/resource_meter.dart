import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';

/// A space availability snapshot. Uses a unified "available" forward direction
/// with 4-tier threshold coloring (`>=50%` ample, `20-49%` tight, `<20%` low,
/// `0` full) and omits the progress bar when totals are missing.
class ResourceMeter extends StatelessWidget {
  const ResourceMeter({
    super.key,
    required this.label,
    required this.available,
    required this.total,
    required this.unit,
    this.detail,
    this.onTap,
  });

  final String label, unit;
  final String? detail;
  final int? available, total;
  final VoidCallback? onTap;

  static const EdgeInsets _chevronPadding = EdgeInsets.only(
    left: GinkgoSpacing.sm,
    top: GinkgoSpacing.xxs,
  );
  static const EdgeInsets _subBaselinePadding = EdgeInsets.only(
    bottom: GinkgoSpacing.xxs,
  );

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final free = available;
    final capacity = total;
    final known = free != null && capacity != null;
    final countsLabel = free == null
        ? (capacity == null ? '官网未提供数量' : '可用数量未提供 · 共 $capacity $unit')
        : capacity == null
        ? '$unit可用 · 总量未提供'
        : '$unit可用 · 共 $capacity $unit';
    final ratio = known && capacity > 0
        ? (free / capacity).clamp(0.0, 1.0)
        : null;
    final pct = ratio == null ? null : (ratio * 100).round();

    final (String tagLabel, StatusTone tone, Color barColor) = ratio == null
        ? (
            '未提供',
            StatusTone.neutral,
            CupertinoColors.secondaryLabel.resolveFrom(context),
          )
        : free == 0
        ? (
            '已满',
            StatusTone.danger,
            dark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
          )
        : ratio < 0.20
        ? (
            '紧张 · $pct%',
            StatusTone.danger,
            dark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
          )
        : ratio < 0.50
        ? (
            '偏紧 · $pct%',
            StatusTone.pending,
            dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
          )
        : (
            '充裕 · $pct%',
            StatusTone.success,
            GinkgoColors.accent.resolveFrom(context),
          );

    final numberColor = ratio == null
        ? CupertinoColors.secondaryLabel.resolveFrom(context)
        : free == 0 || ratio < 0.20
        ? GinkgoColors.statusDanger.resolveFrom(context)
        : ratio < 0.50
        ? GinkgoColors.statusPending.resolveFrom(context)
        : GinkgoColors.statusSuccess.resolveFrom(context);

    final content = Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GinkgoTypography.headline.copyWith(
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              const SizedBox(width: GinkgoSpacing.sm),
              SoftStatusTag(label: tagLabel, tone: tone),
              if (onTap != null)
                const Padding(
                  padding: _chevronPadding,
                  child: CupertinoListTileChevron(),
                ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          Wrap(
            spacing: GinkgoSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                free == null ? '—' : '$free',
                style: GinkgoTypography.title.copyWith(
                  height: 1.1,
                  color: numberColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: GinkgoTypography.tabularDigits,
                ),
              ),
              Padding(
                padding: _subBaselinePadding,
                child: Text(
                  countsLabel,
                  style: GinkgoTypography.footnote.copyWith(
                    fontFeatures: GinkgoTypography.tabularDigits,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            SemanticProgressBar(
              ratio: ratio,
              fillColor: barColor,
              semanticLabel: '$label 空闲比例',
              semanticValue: '$pct%',
            ),
          ],
          if (detail != null) ...[
            const SizedBox(height: GinkgoSpacing.small),
            Text(
              detail!,
              style: GinkgoTypography.footnote.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
          if (known && capacity == 0) ...[
            const SizedBox(height: GinkgoSpacing.small),
            Text(
              '暂未提供此类资源',
              style: GinkgoTypography.footnote.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
    );
    return onTap == null
        ? content
        : CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: onTap,
            child: DefaultTextStyle(
              style: CupertinoTheme.of(context).textTheme.textStyle,
              child: content,
            ),
          );
  }
}
