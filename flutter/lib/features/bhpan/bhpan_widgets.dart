import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_primitives.dart';

/// Displays real-time personal cloud storage usage bar cleanly inline.
class BhpanQuotaCard extends StatelessWidget {
  const BhpanQuotaCard({
    super.key,
    required this.quota,
    required this.loading,
    this.failure,
    this.onRetry,
  });

  final BhpanQuota? quota;
  final bool loading;
  final FailureCode? failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;
    final ratio = quota?.usageRatio;
    final barColor = ratio != null && ratio > 0.85
        ? GinkgoColors.statusPending.resolveFrom(context)
        : accent;

    final detailText = quota != null
        ? '已用 ${formatBhpanBytes(quota!.usedBytes)} · 剩余 '
              '${formatBhpanBytes(quota!.remainingBytes)} / '
              '${formatBhpanBytes(quota!.allocatedBytes)}'
        : loading
        ? '正在查询空间配额…'
        : failure != null
        ? '空间配额读取失败：${bhpanFailureMessage(failure!)}'
        : '下拉或点击刷新读取空间配额';

    return Padding(
      key: const Key('bhpan-quota-card'),
      padding: GinkgoSpacing.edgeInsetsListTile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  detailText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GinkgoTypography.footnote.copyWith(
                    color: quota == null && failure != null
                        ? GinkgoColors.statusDanger.resolveFrom(context)
                        : labelColor,
                  ),
                ),
              ),
              if (ratio != null) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                Text(
                  '${(ratio * 100).toStringAsFixed(1)}%',
                  style: GinkgoTypography.footnote.copyWith(
                    color: secondaryColor,
                    fontFeatures: GinkgoTypography.tabularDigits,
                  ),
                ),
              ] else if (failure != null && !loading && onRetry != null) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                GinkgoActionButton(
                  label: '重试',
                  icon: CupertinoIcons.arrow_clockwise,
                  variant: GinkgoButtonVariant.ghost,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            SemanticProgressBar(
              ratio: ratio,
              fillColor: barColor,
              semanticLabel: '云盘已用空间 ${(ratio * 100).toStringAsFixed(1)}%',
            ),
          ],
        ],
      ),
    );
  }
}

/// Active upload/download progress card with cancel / dismiss controls.
class BhpanTransferBanner extends StatelessWidget {
  const BhpanTransferBanner({
    super.key,
    required this.task,
    required this.onCancel,
    required this.onDismiss,
  });

  final BhpanTransferTask task;
  final VoidCallback onCancel;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;

    final statusColor = switch (task.phase) {
      BhpanTransferPhase.completed => GinkgoColors.statusSuccess,
      BhpanTransferPhase.failed => GinkgoColors.statusDanger,
      BhpanTransferPhase.uncertain => GinkgoColors.statusPending,
      BhpanTransferPhase.cancelled => GinkgoColors.statusInactive,
      _ => accent,
    };
    final statusIcon = switch (task.phase) {
      BhpanTransferPhase.completed => CupertinoIcons.checkmark_circle_fill,
      BhpanTransferPhase.failed => CupertinoIcons.exclamationmark_circle_fill,
      BhpanTransferPhase.uncertain => CupertinoIcons.question_circle_fill,
      BhpanTransferPhase.cancelled => CupertinoIcons.xmark_circle_fill,
      _ =>
        task.isUpload
            ? CupertinoIcons.arrow_up_circle_fill
            : CupertinoIcons.arrow_down_circle_fill,
    };
    final saving =
        task.phase == BhpanTransferPhase.downloading && !task.canCancel;
    final badge = GinkgoBadge(
      label: saving
          ? '正在保存'
          : task.channel != null && task.isUpload
          ? '${task.channel!.label}·${task.phase.label}'
          : task.phase.label,
      icon: statusIcon,
      color: statusColor,
    );
    final showProgressBar = task.phase != BhpanTransferPhase.downloading;

    return Semantics(
      liveRegion: true,
      child: AppleSection(
        header: Text(task.isUpload ? '上传任务' : '下载任务'),
        children: [
          Padding(
            key: const Key('bhpan-transfer-banner'),
            padding: GinkgoSpacing.edgeInsetsCard,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                final nameText = Text(
                  task.name,
                  maxLines: stacked ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: GinkgoTypography.callout.copyWith(
                    color: labelColor,
                    fontWeight: FontWeight.w600,
                  ),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stacked) ...[
                      Align(alignment: Alignment.centerLeft, child: badge),
                      const SizedBox(height: GinkgoSpacing.xs),
                      nameText,
                    ] else
                      Row(
                        children: [
                          Expanded(child: nameText),
                          const SizedBox(width: GinkgoSpacing.sm),
                          badge,
                        ],
                      ),
                    if (showProgressBar) ...[
                      const SizedBox(height: GinkgoSpacing.sm),
                      SemanticProgressBar(
                        ratio: task.progress,
                        fillColor: CupertinoDynamicColor.resolve(
                          statusColor,
                          context,
                        ),
                        semanticLabel:
                            '传输进度 ${(task.progress * 100).round()}%',
                      ),
                    ],
                    const SizedBox(height: GinkgoSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.message ??
                                (task.phase == BhpanTransferPhase.downloading &&
                                        task.transferredBytes == 0
                                    ? '正在准备下载…'
                                    : '${formatBhpanBytes(task.transferredBytes)} / '
                                          '${formatBhpanBytes(task.totalBytes)}'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GinkgoTypography.footnote.copyWith(
                              color: secondaryColor,
                            ),
                          ),
                        ),
                        if (!task.phase.isTerminal && task.canCancel)
                          GinkgoActionButton(
                            buttonKey: const Key('bhpan-transfer-cancel'),
                            label: '取消',
                            variant: GinkgoButtonVariant.ghost,
                            onPressed: onCancel,
                          )
                        else if (task.phase.isTerminal)
                          GinkgoActionButton(
                            buttonKey: const Key('bhpan-transfer-dismiss'),
                            label: '关闭',
                            variant: GinkgoButtonVariant.ghost,
                            onPressed: onDismiss,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays the last mutation result with clear distinction between accepted,
/// rejected, notSubmitted, and uncertain states.
class BhpanMutationBanner extends StatelessWidget {
  const BhpanMutationBanner({
    super.key,
    required this.response,
    required this.onDismiss,
  });

  final MutationResponse response;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final (badgeColor, icon, title) = switch (response.state) {
      'accepted' => (
        GinkgoColors.statusSuccess,
        CupertinoIcons.checkmark_circle_fill,
        '操作已完成',
      ),
      'uncertain' => (
        GinkgoColors.statusPending,
        CupertinoIcons.question_circle_fill,
        '结果待核实',
      ),
      'rejected' => (
        GinkgoColors.statusDanger,
        CupertinoIcons.exclamationmark_triangle_fill,
        '云盘已拒绝',
      ),
      _ => (
        GinkgoColors.statusInactive,
        CupertinoIcons.info_circle_fill,
        '未提交',
      ),
    };
    final badge = GinkgoBadge(label: title, icon: icon, color: badgeColor);
    final dismiss = GinkgoActionButton(
      buttonKey: const Key('bhpan-mutation-dismiss'),
      label: '知道了',
      variant: GinkgoButtonVariant.ghost,
      onPressed: onDismiss,
    );
    final message = Text(
      response.message,
      style: GinkgoTypography.footnote.copyWith(color: labelColor),
    );
    return Semantics(
      liveRegion: true,
      child: AppleSection(
        children: [
          Padding(
            key: const Key('bhpan-mutation-banner'),
            padding: GinkgoSpacing.edgeInsetsCard,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3;
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(child: badge),
                          dismiss,
                        ],
                      ),
                      const SizedBox(height: GinkgoSpacing.xs),
                      message,
                    ],
                  );
                }
                return Row(
                  children: [
                    badge,
                    const SizedBox(width: GinkgoSpacing.sm),
                    Expanded(child: message),
                    dismiss,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Auto-scrolling breadcrumb strip shared between file browser and share views.
class BhpanBreadcrumbBar extends StatefulWidget {
  const BhpanBreadcrumbBar({
    super.key,
    required this.breadcrumbs,
    required this.onSelect,
    this.onNavigateUp,
    this.keyPrefix = 'bhpan-crumb',
    this.navUpKey,
  });

  final List<BhpanBreadcrumb> breadcrumbs;
  final ValueChanged<int> onSelect;
  final VoidCallback? onNavigateUp;
  final String keyPrefix;
  final Key? navUpKey;

  @override
  State<BhpanBreadcrumbBar> createState() => _BhpanBreadcrumbBarState();
}

class _BhpanBreadcrumbBarState extends State<BhpanBreadcrumbBar> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(BhpanBreadcrumbBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.breadcrumbs.length != widget.breadcrumbs.length ||
        (widget.breadcrumbs.isNotEmpty &&
            oldWidget.breadcrumbs.isNotEmpty &&
            oldWidget.breadcrumbs.last.id != widget.breadcrumbs.last.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final target = _scroll.position.maxScrollExtent;
        final duration = GinkgoMotion.resolve(context, GinkgoMotion.standard);
        if (duration == Duration.zero) {
          _scroll.jumpTo(target);
        } else {
          _scroll.animateTo(
            target,
            duration: duration,
            curve: GinkgoMotion.decelerate,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;
    final crumbs = widget.breadcrumbs;
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (crumbs.length > 1 && widget.onNavigateUp != null)
            GinkgoIconButton(
              buttonKey: widget.navUpKey,
              icon: CupertinoIcons.chevron_left,
              label: '返回上一级目录',
              variant: GinkgoIconButtonVariant.tonal,
              tint: accent,
              onPressed: widget.onNavigateUp,
            ),
          for (var i = 0; i < crumbs.length; i++) ...[
            if (i > 0)
              Icon(
                CupertinoIcons.chevron_forward,
                size: GinkgoIconTokens.glyphXs,
                color: secondaryColor,
              ),
            MouseRegion(
              cursor: i == crumbs.length - 1
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              child: CupertinoButton(
                key: ValueKey('${widget.keyPrefix}-$i'),
                padding: const EdgeInsets.symmetric(
                  horizontal: GinkgoSpacing.xs,
                ),
                minimumSize: GinkgoButtonTokens.minTarget,
                onPressed: i == crumbs.length - 1
                    ? null
                    : () => widget.onSelect(i),
                child: Text(
                  crumbs[i].name,
                  style: GinkgoTypography.footnote.copyWith(
                    color: i == crumbs.length - 1 ? labelColor : accent,
                    fontWeight: i == crumbs.length - 1
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renders one folder or file row with file-type iconography, metadata, and
/// an accessible overflow menu trigger.
class BhpanItemTile extends StatelessWidget {
  const BhpanItemTile({
    super.key,
    required this.item,
    this.subtitleOverride,
    this.onTap,
    required this.onMore,
  });

  final BhpanItem item;
  final String? subtitleOverride;
  final VoidCallback? onTap;
  final VoidCallback onMore;

  (IconData, Color) _iconFor(BuildContext context, BhpanItem item) {
    if (item.isFolder) {
      return (CupertinoIcons.folder_fill, GinkgoColors.resourceBlue);
    }
    return switch (item.extensionLower) {
      'pdf' => (CupertinoIcons.doc_richtext, CupertinoColors.systemRed),
      'doc' || 'docx' => (
        CupertinoIcons.doc_text_fill,
        GinkgoColors.resourceBlue,
      ),
      'xls' || 'xlsx' || 'csv' => (
        CupertinoIcons.table_fill,
        GinkgoColors.resourceTeal,
      ),
      'ppt' || 'pptx' => (
        CupertinoIcons.rectangle_on_rectangle_angled,
        CupertinoColors.systemOrange,
      ),
      'jpg' || 'jpeg' || 'png' || 'heic' => (
        CupertinoIcons.photo_fill,
        GinkgoColors.resourcePurple,
      ),
      'zip' || 'rar' || '7z' || 'gz' || 'tar' => (
        CupertinoIcons.archivebox_fill,
        GinkgoColors.resourceTeal,
      ),
      _ => (
        CupertinoIcons.doc_fill,
        CupertinoTheme.of(context).primaryColor,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tint) = _iconFor(context, item);
    final meta =
        subtitleOverride ??
        (item.isFolder
            ? '文件夹 · ${formatBhpanTimestamp(item.modifiedAt)}'
            : '${item.sizeBytes != null ? formatBhpanBytes(item.sizeBytes!) : '大小未知'} · '
                  '${formatBhpanTimestamp(item.modifiedAt)}'
                  '${item.canSendToCloudPrint ? ' · 可直印' : ''}');

    return AppleListTile(
      key: ValueKey('bhpan-item-${item.id}'),
      leading: GinkgoIconTile(
        icon: icon,
        size: GinkgoIconTokens.md,
        iconSize: GinkgoIconTokens.glyphMd,
        color: tint,
      ),
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(meta, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: GinkgoIconButton(
        buttonKey: ValueKey('bhpan-more-${item.id}'),
        icon: CupertinoIcons.ellipsis,
        label: '更多操作：${item.name}',
        variant: GinkgoIconButtonVariant.ghost,
        onPressed: onMore,
      ),
      onTap: onTap ?? onMore,
    );
  }
}
