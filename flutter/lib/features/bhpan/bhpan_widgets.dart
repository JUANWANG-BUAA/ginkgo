import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

/// Displays real-time personal cloud storage usage bar cleanly inline.
class BhpanQuotaCard extends StatelessWidget {
  const BhpanQuotaCard({
    super.key,
    required this.quota,
    required this.loading,
  });

  final BhpanQuota? quota;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final trackColor = CupertinoColors.systemFill.resolveFrom(context);
    final accent = GinkgoColors.accent.resolveFrom(context);

    final ratio = quota?.usageRatio ?? 0.0;
    final detailText = quota == null
        ? (loading ? '正在查询空间配额…' : '刷新以读取空间配额')
        : '剩余 ${formatBhpanBytes(quota!.remainingBytes)} · '
              '共 ${formatBhpanBytes(quota!.allocatedBytes)}';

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
                  style: GinkgoTypography.footnote.copyWith(color: labelColor),
                ),
              ),
              if (quota != null) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                Text(
                  '${(ratio * 100).toStringAsFixed(1)}%',
                  style: GinkgoTypography.footnote.copyWith(
                    color: secondaryColor,
                    fontFeatures: GinkgoTypography.tabularDigits,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: GinkgoSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(GinkgoRadii.pill),
            child: Container(
              height: GinkgoSpacing.xs,
              color: trackColor,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio.clamp(0.0, 1.0),
                child: Container(color: accent),
              ),
            ),
          ),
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
    final accent = GinkgoColors.accent.resolveFrom(context);
    final trackColor = CupertinoColors.systemFill.resolveFrom(context);

    final statusColor = switch (task.phase) {
      BhpanTransferPhase.completed => GinkgoColors.statusSuccess,
      BhpanTransferPhase.failed => GinkgoColors.statusDanger,
      BhpanTransferPhase.uncertain => GinkgoColors.statusPending,
      BhpanTransferPhase.cancelled => GinkgoColors.statusInactive,
      _ => GinkgoColors.accent,
    };
    final statusIcon = switch (task.phase) {
      BhpanTransferPhase.completed => CupertinoIcons.checkmark_circle_fill,
      BhpanTransferPhase.failed => CupertinoIcons.exclamationmark_circle_fill,
      BhpanTransferPhase.uncertain => CupertinoIcons.question_circle_fill,
      BhpanTransferPhase.cancelled => CupertinoIcons.xmark_circle_fill,
      _ => task.isUpload
          ? CupertinoIcons.arrow_up_circle_fill
          : CupertinoIcons.arrow_down_circle_fill,
    };

    return AppleSection(
      header: Text(task.isUpload ? '上传任务' : '下载任务'),
      children: [
        Padding(
          key: const Key('bhpan-transfer-banner'),
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.callout.copyWith(
                        color: labelColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: GinkgoSpacing.sm),
                  GinkgoBadge(
                    label: task.channel != null && task.isUpload
                        ? '${task.channel!.label}·${task.phase.label}'
                        : task.phase.label,
                    icon: statusIcon,
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                child: Container(
                  height: GinkgoSpacing.xs,
                  color: trackColor,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: task.progress,
                    child: Container(color: accent),
                  ),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.message ??
                          '${formatBhpanBytes(task.transferredBytes)} / '
                              '${formatBhpanBytes(task.totalBytes)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.footnote.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                  ),
                  if (!task.phase.isTerminal)
                    CupertinoButton(
                      key: const Key('bhpan-transfer-cancel'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: GinkgoSpacing.sm,
                      ),
                      minimumSize: const Size(
                        GinkgoSpacing.touchTarget,
                        GinkgoSpacing.touchTarget,
                      ),
                      onPressed: onCancel,
                      child: const Text('取消'),
                    )
                  else
                    CupertinoButton(
                      key: const Key('bhpan-transfer-dismiss'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: GinkgoSpacing.sm,
                      ),
                      minimumSize: const Size(
                        GinkgoSpacing.touchTarget,
                        GinkgoSpacing.touchTarget,
                      ),
                      onPressed: onDismiss,
                      child: const Text('关闭'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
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
    return AppleSection(
      children: [
        Padding(
          key: const Key('bhpan-mutation-banner'),
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Row(
            children: [
              GinkgoBadge(label: title, icon: icon, color: badgeColor),
              const SizedBox(width: GinkgoSpacing.sm),
              Expanded(
                child: Text(
                  response.message,
                  style: GinkgoTypography.footnote.copyWith(color: labelColor),
                ),
              ),
              CupertinoButton(
                key: const Key('bhpan-mutation-dismiss'),
                padding: const EdgeInsets.symmetric(
                  horizontal: GinkgoSpacing.xs,
                ),
                minimumSize: const Size(
                  GinkgoSpacing.touchTarget,
                  GinkgoSpacing.touchTarget,
                ),
                onPressed: onDismiss,
                child: const Text('知道了'),
              ),
            ],
          ),
        ),
      ],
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

  (IconData, Color) _iconFor(BhpanItem item) {
    if (item.isFolder) {
      return (CupertinoIcons.folder_fill, GinkgoColors.resourceBlue);
    }
    return switch (item.extensionLower) {
      'pdf' => (CupertinoIcons.doc_richtext, GinkgoColors.statusDanger),
      'doc' || 'docx' => (CupertinoIcons.doc_text_fill, GinkgoColors.accent),
      'xls' || 'xlsx' || 'csv' => (
        CupertinoIcons.table_fill,
        GinkgoColors.statusSuccess,
      ),
      'ppt' || 'pptx' => (
        CupertinoIcons.rectangle_on_rectangle_angled,
        GinkgoColors.statusPending,
      ),
      'jpg' || 'jpeg' || 'png' || 'heic' => (
        CupertinoIcons.photo_fill,
        GinkgoColors.resourcePurple,
      ),
      'zip' || 'rar' || '7z' || 'gz' || 'tar' => (
        CupertinoIcons.archivebox_fill,
        GinkgoColors.resourceTeal,
      ),
      _ => (CupertinoIcons.doc_fill, GinkgoColors.resourceBlue),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tint) = _iconFor(item);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final meta =
        subtitleOverride ??
        (item.isFolder
            ? '文件夹 · ${formatBhpanTimestamp(item.modifiedAt)}'
            : '${formatBhpanBytes(item.sizeBytes ?? 0)} · '
                  '${formatBhpanTimestamp(item.modifiedAt)}'
                  '${item.canSendToCloudPrint ? ' · 可直印' : ''}');

    return AppleListTile(
      key: ValueKey('bhpan-item-${item.id}'),
      leading: GinkgoIconTile(
        icon: icon,
        size: GinkgoSpacing.xxl,
        iconSize: GinkgoSpacing.lg,
        color: tint,
      ),
      leadingSize: GinkgoSpacing.xxl,
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(meta, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: CupertinoButton(
        key: ValueKey('bhpan-more-${item.id}'),
        padding: EdgeInsets.zero,
        minimumSize: const Size(
          GinkgoSpacing.touchTarget,
          GinkgoSpacing.touchTarget,
        ),
        onPressed: onMore,
        child: Icon(
          CupertinoIcons.ellipsis,
          color: secondaryColor,
          semanticLabel: '更多操作：${item.name}',
        ),
      ),
      onTap: onTap ?? onMore,
    );
  }
}
