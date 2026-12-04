import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate_credit_map.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

import 'graduate_widgets.dart';

class GraduateCreditMapNotice extends StatelessWidget {
  const GraduateCreditMapNotice(this.text, {super.key, this.warning = false});
  final String text;
  final bool warning;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: GinkgoSpacing.xl,
      vertical: GinkgoSpacing.md,
    ),
    child: Text(
      text,
      style: GinkgoTypography.footnote.copyWith(
        color: warning
            ? AppleDesign.statusUncertain.resolveFrom(context)
            : CupertinoColors.secondaryLabel.resolveFrom(context),
      ),
    ),
  );
}

/// Cleans stray upstream separator prefixes (e.g. `; 所属合并组: ...`) without
/// altering the underlying academic wording.
String _cleanRowDetail(String raw) =>
    raw.trim().replaceFirst(RegExp(r'^[;；,，\s]+'), '');

/// One node of the credit map: compact progress header with collapsible detail
/// rows so long cultivation plans stay scannable without repeating metrics.
class GraduateCreditMapNodeCard extends StatefulWidget {
  const GraduateCreditMapNodeCard({
    super.key,
    required this.node,
    this.summary = false,
    this.collapsible = false,
    this.onOpenCategory,
  });

  final GraduateCreditNode node;
  final bool summary;
  final bool collapsible;
  final VoidCallback? onOpenCategory;

  @override
  State<GraduateCreditMapNodeCard> createState() =>
      _GraduateCreditMapNodeCardState();
}

class _GraduateCreditMapNodeCardState extends State<GraduateCreditMapNodeCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = !widget.collapsible || widget.summary;
  }

  @override
  void didUpdateWidget(covariant GraduateCreditMapNodeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsible != widget.collapsible ||
        oldWidget.summary != widget.summary) {
      _expanded = !widget.collapsible || widget.summary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final node = widget.node;
    final progress = node.progress;
    final filteredRows = [
      for (final row in node.rows)
        if (!(progress != null && row.title.trim() == '类别要求与进度')) row,
    ];
    final courseCount = node.rows.where((row) => row.isCourse).length;
    final hasExpandableContent =
        filteredRows.isNotEmpty ||
        (widget.onOpenCategory != null && courseCount > 0);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;

    final pendingRatio =
        (progress != null &&
            progress.requiredCredits != null &&
            progress.requiredCredits! > 0 &&
            progress.pending != null &&
            progress.pending! > 0)
        ? (progress.pending! / progress.requiredCredits!).clamp(0.0, 1.0)
        : 0.0;

    if (widget.summary) {
      return AppleSection(
        key: ValueKey('credit-node-${node.sourceIndex}'),
        header: const Text('培养方案总览'),
        children: [
          if (progress != null)
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AcademicMetricGrid(
                    maxColumns: 2,
                    children: [
                      AcademicMetric(
                        label: '要求学分',
                        value: graduateCreditLabel(progress.requiredCredits),
                      ),
                      AcademicMetric(
                        label: '方案已认定',
                        value: graduateCreditLabel(progress.earned),
                        prominent: true,
                      ),
                      AcademicMetric(
                        label: '待考核',
                        value: graduateCreditLabel(progress.pending),
                      ),
                      AcademicMetric(
                        label: '尚需',
                        value: graduateCreditLabel(progress.remaining),
                      ),
                    ],
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  Text(
                    progress.stateLabel,
                    style: GinkgoTypography.footnote.copyWith(color: secondary),
                  ),
                  if (progress.ratio case final ratio?) ...[
                    const SizedBox(height: GinkgoSpacing.md),
                    GraduateCreditBar(
                      value: ratio,
                      pendingValue: pendingRatio,
                      valueColor: accent,
                      height: GinkgoSpacing.small,
                      borderRadius: GinkgoRadii.pill,
                      semanticLabel: '${node.title}，已认定学分占要求比例',
                    ),
                  ],
                ],
              ),
            ),
          for (final row in filteredRows) _buildDetailRow(context, row),
        ],
      );
    }

    return Padding(
      key: ValueKey('credit-node-${node.sourceIndex}'),
      padding: const EdgeInsets.only(
        left: GinkgoSpacing.pageInset,
        right: GinkgoSpacing.pageInset,
        bottom: GinkgoSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
            context,
          ),
          borderRadius: BorderRadius.circular(GinkgoRadii.group),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GinkgoRadii.group),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoButton(
                padding: GinkgoSpacing.edgeInsetsCard,
                onPressed: widget.collapsible && hasExpandableContent
                    ? () => setState(() => _expanded = !_expanded)
                    : null,
                child: DefaultTextStyle(
                  style: CupertinoTheme.of(context).textTheme.textStyle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              node.title,
                              style: GinkgoTypography.headline.copyWith(
                                color: CupertinoColors.label.resolveFrom(
                                  context,
                                ),
                              ),
                            ),
                          ),
                          if (progress != null &&
                              progress.remaining != null &&
                              progress.remaining! <= 0)
                            const Padding(
                              padding: EdgeInsets.only(left: GinkgoSpacing.sm),
                              child: StatusChip.done('已达标', compact: true),
                            ),
                          if (widget.collapsible && hasExpandableContent) ...[
                            const SizedBox(width: GinkgoSpacing.sm),
                            Icon(
                              _expanded
                                  ? CupertinoIcons.chevron_up
                                  : CupertinoIcons.chevron_down,
                              size: GinkgoSpacing.md,
                              color: secondary,
                            ),
                          ],
                        ],
                      ),
                      if (progress != null) ...[
                        const SizedBox(height: GinkgoSpacing.xs),
                        Text(
                          '已认定 ${graduateCreditLabel(progress.earned)} / '
                          '要求 ${graduateCreditLabel(progress.requiredCredits)} 学分',
                          style: GinkgoTypography.footnote.copyWith(
                            color: secondary,
                          ),
                        ),
                        if (progress.ratio case final ratio?) ...[
                          const SizedBox(height: GinkgoSpacing.sm),
                          GraduateCreditBar(
                            value: ratio,
                            pendingValue: pendingRatio,
                            valueColor: accent,
                            height: GinkgoSpacing.small,
                            borderRadius: GinkgoRadii.pill,
                            semanticLabel: '${node.title}，已认定学分占要求比例',
                          ),
                        ],
                        const SizedBox(height: GinkgoSpacing.sm),
                        GraduateStatRow([
                          GraduateStat(
                            '尚需',
                            graduateCreditLabel(progress.remaining),
                            weight: FontWeight.w500,
                          ),
                          GraduateStat(
                            '待考核',
                            graduateCreditLabel(progress.pending),
                            weight: FontWeight.w500,
                            color: (progress.pending ?? 0) > 0
                                ? AppleDesign.statusPending.resolveFrom(context)
                                : AppleDesign.statusInactive.resolveFrom(
                                    context,
                                  ),
                          ),
                          if (courseCount > 0)
                            GraduateStat(
                              '课程',
                              '$courseCount 门',
                              color: secondary,
                            ),
                        ]),
                      ] else if (courseCount > 0) ...[
                        const SizedBox(height: GinkgoSpacing.xs),
                        Text(
                          '$courseCount 条课程记录',
                          style: GinkgoTypography.footnote.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_expanded && hasExpandableContent) ...[
                Container(
                  height: GinkgoSpacing.hairline,
                  color: CupertinoColors.separator
                      .resolveFrom(context)
                      .withValues(alpha: 0.35),
                ),
                for (final row in filteredRows) _buildDetailRow(context, row),
                if (widget.onOpenCategory != null && courseCount > 0)
                  AppleListTile(
                    title: Text(
                      '查看本类课程',
                      style: GinkgoTypography.callout.copyWith(color: accent),
                    ),
                    additionalInfo: Text('$courseCount 条'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: widget.onOpenCategory,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, GraduateCreditRow row) {
    final cleaned = _cleanRowDetail(row.detail);
    return AppleListTile(
      title: Text(row.title),
      subtitle: cleaned.isEmpty ? null : Text(cleaned),
      trailing: row.isCourse
          ? switch (row.completed) {
              true => const StatusChip.done('已完成', compact: true),
              false => const StatusChip.pending('未完成', compact: true),
              null => const StatusChip.unknown('待确认', compact: true),
            }
          : null,
    );
  }
}
