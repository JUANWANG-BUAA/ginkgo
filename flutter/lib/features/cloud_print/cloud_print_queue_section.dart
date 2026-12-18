import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

class CloudPrintQueueSection extends StatelessWidget {
  const CloudPrintQueueSection({
    super.key,
    required this.controller,
    required this.onRetryLoad,
    required this.onPreviewJob,
    required this.onRequestDelete,
  });

  final CloudPrintController controller;
  final VoidCallback onRetryLoad;
  final ValueChanged<CloudPrintJob> onPreviewJob;
  final ValueChanged<CloudPrintJob> onRequestDelete;

  @override
  Widget build(BuildContext context) {
    final jobs = controller.jobs;
    final failure = controller.jobsFailure;
    final deleteNotice = controller.deleteNotice;

    return AppleSection(
      header: const Text('待打印队列'),
      footer: const Text('点击文档可逐页预览；需到自助文印机刷卡或扫码打印。'),
      children: [
        if (deleteNotice != null)
          Padding(
            padding: GinkgoSpacing.edgeInsetsListTile,
            child: Row(
              children: [
                _DeleteOutcomeBadge(state: deleteNotice.state),
                const SizedBox(width: GinkgoSpacing.sm),
                Expanded(
                  child: Text(
                    deleteNotice.message,
                    style: GinkgoTypography.footnote.copyWith(
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                CupertinoButton(
                  key: const Key('cloud-print-dismiss-delete-notice'),
                  padding: EdgeInsets.zero,
                  minimumSize: GinkgoButtonTokens.minTarget,
                  onPressed: controller.clearDeleteNotice,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    semanticLabel: '关闭提示',
                  ),
                ),
              ],
            ),
          ),
        if (controller.loadingJobs && jobs == null)
          const Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Center(child: GinkgoActivity(size: GinkgoIconTokens.glyphLg)),
          )
        else if (failure != null)
          AppleEmptyState(
            title: '待打印队列读取失败',
            description:
                '${cloudPrintFailureMessage(failure)}\n诊断代码：${failure.name}',
            error: true,
            action: '重试读取',
            onAction: onRetryLoad,
          ),
        if (jobs != null) ...[
          if (failure != null)
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Text(
                '以下为上次成功读取的队列快照，可能已过期。',
                style: GinkgoTypography.footnote.copyWith(
                  color: GinkgoColors.statusPending.resolveFrom(context),
                ),
              ),
            ),
          if (jobs.isEmpty)
            const AppleEmptyState(
              title: '待打印队列为空',
              description: '当前账号暂无待打印文档，上传后会显示在此处。',
              icon: CupertinoIcons.doc_text,
            )
          else
            for (final job in jobs)
              _QueueJobTile(
                job: job,
                deleting: controller.deletingJobId == job.id,
                busyAnyDelete: controller.deletingJobId != null,
                uncertainDelete: controller.isDeleteUncertain(job.id),
                onTap: () => onPreviewJob(job),
                onDelete: () => onRequestDelete(job),
              ),
        ],
      ],
    );
  }
}

class _QueueJobTile extends StatelessWidget {
  const _QueueJobTile({
    required this.job,
    required this.deleting,
    required this.busyAnyDelete,
    required this.uncertainDelete,
    required this.onTap,
    required this.onDelete,
  });

  final CloudPrintJob job;
  final bool deleting;
  final bool busyAnyDelete;
  final bool uncertainDelete;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final metaParts = <String>[
      '${job.date} ${job.time}',
      if (job.pages != null) '${job.pages} 页' else '页数未提供',
      '${job.copies} 份',
    ];
    return AppleListTile(
      key: Key('cloud-print-job-${job.id}'),
      leading: const GinkgoIconTile(
        icon: CupertinoIcons.doc_richtext,
        size: GinkgoIconTokens.md,
        iconSize: GinkgoIconTokens.glyphMd,
        color: GinkgoColors.resourceBlue,
      ),
      title: Text(job.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(metaParts.join(' · ')),
          if (uncertainDelete) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            const GinkgoBadge(
              label: '删除待核实',
              icon: CupertinoIcons.question_circle_fill,
              color: GinkgoColors.statusPending,
              compact: true,
            ),
          ],
        ],
      ),
      onTap: onTap,
      trailing: deleting
          ? const GinkgoActivity(size: GinkgoIconTokens.glyphMd)
          : CupertinoButton(
              key: Key('cloud-print-delete-${job.id}'),
              padding: EdgeInsets.zero,
              minimumSize: GinkgoButtonTokens.minTarget,
              onPressed: busyAnyDelete || uncertainDelete ? null : onDelete,
              child: Icon(
                CupertinoIcons.trash,
                color: GinkgoColors.statusDanger.resolveFrom(context),
                semanticLabel: '删除 ${job.name}',
              ),
            ),
    );
  }
}

class _DeleteOutcomeBadge extends StatelessWidget {
  const _DeleteOutcomeBadge({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) => switch (state) {
    'accepted' => const GinkgoBadge(
      label: '已删除',
      icon: CupertinoIcons.checkmark_circle_fill,
      color: GinkgoColors.statusSuccess,
      compact: true,
    ),
    'rejected' => const GinkgoBadge(
      label: '已拒绝',
      icon: CupertinoIcons.xmark_octagon_fill,
      color: GinkgoColors.statusDanger,
      compact: true,
    ),
    'uncertain' => const GinkgoBadge(
      label: '待核实',
      icon: CupertinoIcons.question_circle_fill,
      color: GinkgoColors.statusPending,
      compact: true,
    ),
    _ => const GinkgoBadge(
      label: '未提交',
      icon: CupertinoIcons.minus_circle_fill,
      color: GinkgoColors.statusUncertain,
      compact: true,
    ),
  };
}
