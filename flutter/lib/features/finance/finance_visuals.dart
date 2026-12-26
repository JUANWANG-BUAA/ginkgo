import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/finance.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

/// Strips stray leading/trailing `*` markers from upstream finance project titles.
String cleanFinanceTitle(String? raw) {
  final cleaned = raw?.trim().replaceAll(RegExp(r'^\*+|\*+$'), '').trim() ?? '';
  return cleaned.isEmpty ? '发放记录' : cleaned;
}

/// Canonical `YYYY-MM` bucket key for a finance entry.
String financeMonthKeyOf(FinanceIncomeEntry entry) {
  final raw = entry.recordedDate?.trim() ?? '';
  if (raw.length >= 7 && raw[4] == '-') {
    return raw.substring(0, 7);
  }
  if (entry.year != null && entry.month != null) {
    return '${entry.year}-${entry.month!.padLeft(2, '0')}';
  }
  return entry.year?.trim().isNotEmpty == true ? entry.year!.trim() : '其他';
}

/// Formats `YYYY-MM` into `YYYY年M月`.
String formatFinanceMonthHeading(String key) {
  final match = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(key);
  if (match == null) return key;
  final year = match.group(1)!;
  final month = int.tryParse(match.group(2)!) ?? 0;
  return month > 0 ? '$year年$month月' : key;
}

final _recordedDate = RegExp(r'^\d{4}-\d{2}-\d{2}');

String _sortKey(FinanceIncomeEntry entry) {
  final raw = entry.recordedDate?.trim() ?? '';
  if (_recordedDate.hasMatch(raw)) {
    return raw.substring(0, 10);
  }
  if (entry.year != null && entry.month != null) {
    return '${entry.year}-${entry.month!.padLeft(2, '0')}-00';
  }
  if (entry.year != null) return '${entry.year}-00-00';
  return '';
}

/// Sorts finance entries strictly descending by recorded date (tie-break by id desc).
List<FinanceIncomeEntry> sortFinanceEntriesDesc(
  List<FinanceIncomeEntry> entries,
) {
  final keyed = [for (final entry in entries) (_sortKey(entry), entry)];
  keyed.sort((a, b) {
    final cmp = b.$1.compareTo(a.$1);
    if (cmp != 0) return cmp;
    return b.$2.id.compareTo(a.$2.id);
  });
  return [for (final row in keyed) row.$2];
}

/// Each amount has independent coverage. Never infer tax from a difference,
/// or treat a missing payment as a zero or a gross payment.
int? _completeSum(
  List<FinanceIncomeEntry> entries,
  int? Function(FinanceIncomeEntry) amount,
) {
  var sum = 0;
  for (final entry in entries) {
    final value = amount(entry);
    if (value == null) return null;
    sum += value;
  }
  return sum;
}

/// Computed once per successful report. Filters only change the detail rows.
class FinanceSummary {
  FinanceSummary(List<FinanceIncomeEntry> entries)
    : groups = groupFinanceByMonth(sortFinanceEntriesDesc(entries)),
      count = entries.length,
      gross = _completeSum(entries, (e) => e.grossMinor),
      tax = _completeSum(entries, (e) => e.taxMinor),
      net = _completeSum(entries, (e) => e.netMinor);

  final List<FinanceMonthGroup> groups;
  final int count;
  final int? gross, tax, net;
}

/// One monthly group of strictly-sorted finance entries.
class FinanceMonthGroup {
  const FinanceMonthGroup({
    required this.key,
    required this.heading,
    required this.entries,
    required this.totalNet,
  });

  final String key;
  final String heading;
  final List<FinanceIncomeEntry> entries;
  final int? totalNet;
}

/// Groups already-sorted entries by month descending.
List<FinanceMonthGroup> groupFinanceByMonth(List<FinanceIncomeEntry> sorted) {
  final grouped = <String, List<FinanceIncomeEntry>>{};
  for (final e in sorted) {
    grouped.putIfAbsent(financeMonthKeyOf(e), () => []).add(e);
  }
  final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final k in keys)
      FinanceMonthGroup(
        key: k,
        heading: formatFinanceMonthHeading(k),
        entries: List<FinanceIncomeEntry>.unmodifiable(grouped[k]!),
        totalNet: _completeSum(grouped[k]!, (e) => e.netMinor),
      ),
  ];
}

/// Honest date span label for the finance summary eyebrow.
String financePeriodLabel(List<FinanceMonthGroup> groups) {
  if (groups.isEmpty) return '统计周期';
  String formatYm(String k, {required bool includeYear}) {
    final m = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(k);
    if (m == null) return k;
    final month = int.tryParse(m.group(2)!) ?? 0;
    if (month <= 0) return k;
    return includeYear ? '${m.group(1)}年$month月' : '$month月';
  }

  final newest = groups.first.key;
  final oldest = groups.last.key;
  if (newest == oldest) return formatYm(newest, includeYear: true);
  final sameYear =
      newest.length >= 4 &&
      oldest.length >= 4 &&
      newest.substring(0, 4) == oldest.substring(0, 4);
  return '${formatYm(oldest, includeYear: true)}–'
      '${formatYm(newest, includeYear: !sameYear)}';
}

/// Summary hero card for [FinancePage] with optional tax composition bar.
class FinanceSummaryHeroCard extends StatelessWidget {
  const FinanceSummaryHeroCard({
    super.key,
    required this.summary,
    required this.showAmounts,
  });

  final FinanceSummary summary;
  final bool showAmounts;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final totalGross = summary.gross;
    final totalTax = summary.tax;
    final totalNet = summary.net;
    final showComposition =
        showAmounts &&
        totalGross != null &&
        totalGross > 0 &&
        totalTax != null &&
        totalTax > 0 &&
        totalNet != null &&
        totalNet >= 0 &&
        totalGross == totalNet + totalTax;
    final netRatio = showComposition ? totalNet / totalGross : 0.0;
    final taxRatio = showComposition ? totalTax / totalGross : 0.0;
    final netPct = (netRatio * 100).round();
    final taxPct = 100 - netPct;
    final taxPctText = taxPct == 0 ? '<1%' : '$taxPct%';
    final period = financePeriodLabel(summary.groups);

    return MetricHeroCard(
      eyebrow: '累计实发 · $period',
      primaryValue: formatCnyCompact(
        totalNet,
        visible: showAmounts,
        empty: '实发待确认',
      ),
      visual: showComposition
          ? SemanticProgressBar(
              ratio: netRatio,
              secondaryRatio: taxRatio,
              fillColor: GinkgoColors.accent.resolveFrom(context),
              secondaryColor: dark
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFFD97706),
              height: GinkgoSpacing.xs,
              semanticLabel: '实发与代扣税占比',
              semanticValue: '实发 $netPct%',
            )
          : null,
      visualLeadingCaption: showComposition ? '实发占比 $netPct%' : null,
      visualTrailingCaption: showComposition ? '代扣税占比 $taxPctText' : null,
      breakdown: [
        MetricBreakdownItem(
          label: '应发总额',
          value: formatCnyCompact(
            totalGross,
            visible: showAmounts,
            empty: '待确认',
          ),
        ),
        MetricBreakdownItem(
          label: '代扣税额',
          value: formatCnyCompact(totalTax, visible: showAmounts, empty: '待确认'),
        ),
        MetricBreakdownItem(label: '发放笔数', value: '${summary.count} 笔'),
      ],
    );
  }
}

/// Interactive monthly distribution card with honest scope labeling, tap-to-filter,
/// expand/collapse for > 4 months, and count-only mode when amounts are hidden.
class FinanceMonthlyDistributionCard extends StatelessWidget {
  const FinanceMonthlyDistributionCard({
    super.key,
    required this.groups,
    required this.showAmounts,
    required this.expanded,
    required this.selectedMonth,
    required this.onToggleExpanded,
    required this.onSelectMonth,
  });

  final List<FinanceMonthGroup> groups;
  final bool showAmounts;
  final bool expanded;
  final String? selectedMonth;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String?> onSelectMonth;

  static const int _collapsedCount = 4;
  static const double _accessoryIconSize = 14.0;
  static const double _trailingReserveExtra =
      _accessoryIconSize + GinkgoSpacing.xs + GinkgoSpacing.xs;
  static const EdgeInsets _captionPadding = EdgeInsets.only(
    left: GinkgoSpacing.base,
    top: GinkgoSpacing.md,
    right: GinkgoSpacing.base,
    bottom: GinkgoSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const SizedBox.shrink();
    final hasMore = groups.length > _collapsedCount;
    final visible = expanded || !hasMore
        ? groups
        : groups.take(_collapsedCount).toList(growable: false);

    final scopeText = hasMore && !expanded
        ? '近 ${visible.length} / 共 ${groups.length} 个月'
        : '共 ${groups.length} 个月';
    // Missing or negative amounts cannot be compared as non-negative bars.
    final byAmount =
        showAmounts && groups.every((group) => (group.totalNet ?? -1) >= 0);
    final titleText = byAmount ? '月度发放（$scopeText）' : '月度入账笔数（$scopeText）';
    final accent = GinkgoColors.accent.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final trailingTexts = [
      for (final g in visible)
        byAmount ? formatCnyCompact(g.totalNet) : '${g.entries.length} 笔',
    ];
    final fixedLabelWidth = measureDistributionColumnWidth(
      context,
      visible.map((g) => g.key),
      fontWeight: FontWeight.w700,
      extraWidth: GinkgoSpacing.xs,
    );
    final fixedTrailingWidth = measureDistributionColumnWidth(
      context,
      trailingTexts,
      fontWeight: FontWeight.w600,
      extraWidth: _trailingReserveExtra,
    );

    final maxVal = byAmount
        ? visible.fold<int>(1, (p, g) => g.totalNet! > p ? g.totalNet! : p)
        : visible.fold<int>(
            1,
            (p, g) => g.entries.length > p ? g.entries.length : p,
          );

    return AppleSection(
      header: Wrap(
        spacing: GinkgoSpacing.sm,
        runSpacing: GinkgoSpacing.xs,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(titleText),
          if (!byAmount)
            const SoftStatusTag(
              label: '按笔数',
              icon: CupertinoIcons.number,
              tone: StatusTone.neutral,
            ),
          Text(
            selectedMonth == null ? '点击月份筛选' : '已选 $selectedMonth',
            style: GinkgoTypography.caption.copyWith(
              fontWeight: FontWeight.w500,
              fontFeatures: GinkgoTypography.tabularDigits,
              color: selectedMonth == null ? secondary : accent,
            ),
          ),
        ],
      ),
      children: [
        Padding(
          padding: _captionPadding,
          child: Text(
            byAmount ? '柱长按所列月份峰值比例对比' : '柱长按所列月份入账笔数对比',
            style: GinkgoTypography.caption.copyWith(color: secondary),
          ),
        ),
        for (var i = 0; i < visible.length; i++)
          CompactDistributionBar(
            key: ValueKey('finance-month-bar-${visible[i].key}'),
            label: visible[i].key,
            fixedLabelWidth: fixedLabelWidth,
            fixedTrailingWidth: fixedTrailingWidth,
            fraction: byAmount
                ? (visible[i].totalNet! / maxVal).clamp(0.0, 1.0)
                : (visible[i].entries.length / maxVal).clamp(0.0, 1.0),
            trailing: trailingTexts[i],
            trailingAccessory: SizedBox(
              width: _accessoryIconSize,
              child: Center(
                child: Icon(
                  selectedMonth == visible[i].key
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.chevron_right,
                  size: _accessoryIconSize,
                  color: selectedMonth == visible[i].key ? accent : secondary,
                ),
              ),
            ),
            selected: selectedMonth == visible[i].key,
            dimmed: selectedMonth != null && selectedMonth != visible[i].key,
            onTap: () => onSelectMonth(
              selectedMonth == visible[i].key ? null : visible[i].key,
            ),
          ),
        if (hasMore)
          CupertinoButton(
            key: const Key('finance-month-expand'),
            padding: EdgeInsets.zero,
            minimumSize: GinkgoButtonTokens.minTarget,
            onPressed: onToggleExpanded,
            child: Center(
              child: Text(
                expanded ? '收起月份' : '展开全部 ${groups.length} 个月',
                style: GinkgoTypography.footnote.copyWith(
                  fontWeight: FontWeight.w600,
                  color: GinkgoColors.accent.resolveFrom(context),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
