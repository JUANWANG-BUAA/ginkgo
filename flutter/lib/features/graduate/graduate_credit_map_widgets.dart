import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate_credit_map.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

import 'graduate_presentation.dart';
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
            ? GinkgoColors.statusPending.resolveFrom(context)
            : CupertinoColors.secondaryLabel.resolveFrom(context),
      ),
    ),
  );
}

/// Cleans stray upstream separator prefixes (e.g. `; 所属合并组: ...`) without
/// altering the underlying academic wording.
String _cleanRowDetail(String raw) =>
    raw.trim().replaceFirst(RegExp(r'^[;；,，\s]+'), '');

/// One node of the credit map: supports top-level category header rows,
/// indented child subgroup rows inside grouped sections, and standalone cards.
class GraduateCreditMapNodeCard extends StatefulWidget {
  const GraduateCreditMapNodeCard({
    super.key,
    required this.node,
    this.summary = false,
    this.collapsible = false,
    this.displayTitle,
    this.indented = false,
    this.embedded = false,
    this.onOpenCategory,
  });

  final GraduateCreditNode node;
  final bool summary;
  final bool collapsible;
  final String? displayTitle;
  final bool indented;
  final bool embedded;
  final VoidCallback? onOpenCategory;

  @override
  State<GraduateCreditMapNodeCard> createState() =>
      _GraduateCreditMapNodeCardState();
}

class _GraduateCreditMapNodeCardState extends State<GraduateCreditMapNodeCard> {
  late bool _expanded;

  static const EdgeInsets _indentedPadding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.base,
    vertical: GinkgoSpacing.md,
  );
  static const EdgeInsets _standaloneMargin = EdgeInsets.only(
    left: GinkgoSpacing.pageInset,
    right: GinkgoSpacing.pageInset,
    bottom: GinkgoSpacing.sm,
  );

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
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = GinkgoColors.accent.resolveFrom(context);
    final successColor = GinkgoColors.statusSuccess.resolveFrom(context);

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

    final met =
        progress != null &&
        progress.remaining != null &&
        progress.remaining! <= 0;
    final hasPending = (progress?.pending ?? 0) > 0;
    final titleText = widget.displayTitle ?? node.title;
    final ratioText = progress == null
        ? null
        : widget.indented
        ? '${graduateCreditLabel(progress.earned)} / ${graduateCreditLabel(progress.requiredCredits)}'
        : '${graduateCreditLabel(progress.earned)} / ${graduateCreditLabel(progress.requiredCredits)} 学分';

    final titleStyle = widget.indented
        ? GinkgoTypography.subheadline.copyWith(
            fontWeight: FontWeight.w600,
            color: labelColor,
          )
        : GinkgoTypography.headline.copyWith(
            fontWeight: FontWeight.w700,
            color: labelColor,
          );

    final headerCore = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Text(titleText, style: titleStyle)),
            if (ratioText != null) ...[
              const SizedBox(width: GinkgoSpacing.sm),
              Text(
                ratioText,
                style:
                    (widget.indented
                            ? GinkgoTypography.footnote
                            : GinkgoTypography.callout)
                        .copyWith(
                          fontWeight: FontWeight.w600,
                          color: met ? successColor : labelColor,
                          fontFeatures: GinkgoTypography.tabularDigits,
                        ),
              ),
            ],
            if (met)
              const Padding(
                padding: EdgeInsets.only(left: GinkgoSpacing.xs),
                child: SoftStatusTag(
                  label: '已达标',
                  tone: StatusTone.success,
                  icon: CupertinoIcons.checkmark_circle_fill,
                ),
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
          if (progress.ratio case final ratio?) ...[
            SizedBox(
              height: widget.indented
                  ? GinkgoSpacing.small
                  : GinkgoSpacing.sm,
            ),
            GraduateCreditBar(
              value: ratio,
              pendingValue: pendingRatio,
              valueColor: accent,
              height: widget.indented ? GinkgoSpacing.xs : GinkgoSpacing.small,
              borderRadius: GinkgoRadii.pill,
              semanticLabel: '$titleText，已认定学分占要求比例',
            ),
          ],
          SizedBox(
            height: widget.indented ? GinkgoSpacing.small : GinkgoSpacing.sm,
          ),
          GraduateStatRow([
            GraduateStat(
              '尚需',
              graduateCreditLabel(progress.remaining),
              weight: FontWeight.w500,
              color: met ? successColor : secondary,
            ),
            if (hasPending)
              GraduateStat(
                '待考核',
                graduateCreditLabel(progress.pending),
                weight: FontWeight.w600,
                color: graduatePendingLegendColor.resolveFrom(context),
              ),
            if (courseCount > 0)
              GraduateStat(
                widget.indented ? '课程' : '包含课程',
                '$courseCount 门',
                color: secondary,
              ),
          ]),
        ] else if (courseCount > 0) ...[
          const SizedBox(height: GinkgoSpacing.xs),
          Text(
            '$courseCount 条课程记录',
            style: GinkgoTypography.footnote.copyWith(color: secondary),
          ),
        ],
      ],
    );

    final railColor = met
        ? successColor
        : (hasPending
              ? graduatePendingLegendColor.resolveFrom(context)
              : GinkgoSurfaceTokens.dividerColor(context));

    final buttonContent = widget.indented
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: railColor,
                    borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                  ),
                  child: const SizedBox(width: GinkgoSpacing.meterBarHeight),
                ),
                const SizedBox(width: GinkgoSpacing.medium),
                Expanded(child: headerCore),
              ],
            ),
          )
        : headerCore;

    final cardBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CupertinoButton(
          padding: widget.indented
              ? _indentedPadding
              : GinkgoSpacing.edgeInsetsCard,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: widget.collapsible && hasExpandableContent
              ? () => setState(() => _expanded = !_expanded)
              : null,
          child: DefaultTextStyle(
            style: CupertinoTheme.of(context).textTheme.textStyle,
            child: buttonContent,
          ),
        ),
        if (_expanded && hasExpandableContent) ...[
          Padding(
            padding: GinkgoSpacing.edgeInsetsPage,
            child: Container(
              height: GinkgoSpacing.hairline,
              color: GinkgoSurfaceTokens.dividerColor(context),
            ),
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
    );

    if (widget.embedded) {
      return KeyedSubtree(
        key: ValueKey('credit-node-${node.sourceIndex}'),
        child: cardBody,
      );
    }

    return Padding(
      key: ValueKey('credit-node-${node.sourceIndex}'),
      padding: _standaloneMargin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
            context,
          ),
          borderRadius: BorderRadius.circular(GinkgoRadii.group),
        ),
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(GinkgoRadii.group),
          child: cardBody,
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
              true => const SoftStatusTag(
                label: '已完成',
                tone: StatusTone.success,
                icon: CupertinoIcons.checkmark_circle_fill,
              ),
              false => const SoftStatusTag(
                label: '未完成',
                tone: StatusTone.pending,
                showDot: true,
              ),
              null => const SoftStatusTag(
                label: '待确认',
                tone: StatusTone.uncertain,
              ),
            }
          : null,
    );
  }
}
