import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

/// 学校提交方式的中文名。未识别的取值原样保留，便于排查协议变化。
String homeworkSubmitMethodLabel(String method) =>
    const {
      'file': '文件',
      'text': '文本',
      'url': '链接',
      'audio': '录音',
      'annotation': '注释',
    }[method] ??
    method;

/// 附件种类的中文名。
String homeworkAttachmentKindLabel(String kind) =>
    const {
      'teacher': '教师附件',
      'rubric': '评分标准',
      'submitted': '已提交文件',
      'annotation': '注释文件',
      'feedback': '评阅附件',
    }[kind] ??
    kind;

/// 提交能力的中文名。
String homeworkCapabilityLabel(String capability) =>
    const {
      'textSubmit': '文本作答',
      'urlSubmit': '链接作答',
      'groupSubmit': '小组作答',
      'fileUpload': '文件上传',
      'fileSubmit': '文件提交',
      'fileReconcile': '结果回查',
    }[capability] ??
    '提交能力';

/// 提交能力状态的中文名。
String homeworkCapabilityStateLabel(String state) =>
    const {
      'unknown': '尚未确认',
      'unsupported': '暂不支持',
      'protocolChanged': '学校协议已变化，相关能力已停用',
      'tempUnavailable': '暂时不可用',
      'authRequired': '需要重新登录',
    }[state] ??
    '状态未知';

/// 作业提交方式与次数摘要（统一使用 iOS Key-Value 键值行，替代倒置排版）。
class HomeworkSubmitSummary extends StatelessWidget {
  const HomeworkSubmitSummary({super.key, required this.data});

  final HomeworkFileWorkspace data;

  @override
  Widget build(BuildContext context) {
    final methodText = data.methods.isEmpty
        ? '未知'
        : data.methods.map(homeworkSubmitMethodLabel).join('、');
    final limitText = data.limit == 9999
        ? '不限次数'
        : '上限 ${data.limit ?? "未知"} 次';
    final countText = '已提交 ${data.count ?? "未知"} 次 / $limitText';
    return Column(
      children: [
        SpocMetadataRow(
          label: '提交方式',
          value: methodText,
          icon: CupertinoIcons.doc_on_doc,
        ),
        SpocMetadataRow(
          label: '提交次数',
          value: countText,
          icon: CupertinoIcons.arrow_up_to_line,
        ),
      ],
    );
  }
}

/// 作业附件列表：使用真实文件类型图标 + 类型徽标 + 克制的保存入口。
class HomeworkAttachmentList extends StatelessWidget {
  const HomeworkAttachmentList({
    super.key,
    required this.attachments,
    required this.busy,
    required this.onDownload,
  });

  final List<HomeworkFileAttachment> attachments;
  final bool busy;
  final ValueChanged<HomeworkFileAttachment> onDownload;

  static const double _largeScaleThreshold = 1.3;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Column(
      children: [
        for (final attachment in attachments)
          Builder(
            builder: (context) {
              final visual = spocFileVisual(attachment.name);
              final kindLabel = homeworkAttachmentKindLabel(attachment.kind);
              final saveBtn = GinkgoActionButton(
                label: '保存',
                icon: CupertinoIcons.arrow_down_circle,
                variant: GinkgoButtonVariant.tinted,
                tint: visual.color,
                compact: true,
                onPressed: busy ? null : () => onDownload(attachment),
              );
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GinkgoSpacing.pageInset,
                  vertical: GinkgoSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: GinkgoIconTile(
                            icon: visual.icon,
                            size: GinkgoIconTokens.md,
                            iconSize: GinkgoIconTokens.glyphMd,
                            color: visual.color,
                          ),
                        ),
                        const SizedBox(width: GinkgoSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                attachment.name,
                                maxLines: scale >= _largeScaleThreshold
                                    ? null
                                    : 2,
                                overflow: scale >= _largeScaleThreshold
                                    ? null
                                    : TextOverflow.ellipsis,
                                style: GinkgoTypography.bodyCondensed.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: labelColor,
                                ),
                              ),
                              const SizedBox(height: GinkgoSpacing.xs),
                              Wrap(
                                spacing: GinkgoSpacing.sm,
                                runSpacing: GinkgoSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  GinkgoBadge(
                                    label: visual.badge,
                                    icon: visual.icon,
                                    color: visual.color,
                                    compact: true,
                                  ),
                                  Text(
                                    kindLabel,
                                    style: GinkgoTypography.caption.copyWith(
                                      color: secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (scale < _largeScaleThreshold) ...[
                          const SizedBox(width: GinkgoSpacing.sm),
                          saveBtn,
                        ],
                      ],
                    ),
                    if (scale >= _largeScaleThreshold) ...[
                      const SizedBox(height: GinkgoSpacing.sm),
                      Align(alignment: Alignment.centerLeft, child: saveBtn),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// 不可用的提交能力说明。能力不可用时必须说明原因，避免用户反复重试。
class HomeworkCapabilityNotes extends StatelessWidget {
  const HomeworkCapabilityNotes({
    super.key,
    required this.capabilities,
    required this.methods,
  });

  final List<HomeworkCapabilityEvidence> capabilities;
  final List<String> methods;

  @override
  Widget build(BuildContext context) {
    final notes = capabilities.where(
      (c) =>
          c.state != 'available' &&
          (methods.contains(
                const {
                  'textSubmit': 'text',
                  'urlSubmit': 'url',
                  'groupSubmit': 'group',
                }[c.capability],
              ) ||
              const {
                'fileUpload',
                'fileSubmit',
                'fileReconcile',
              }.contains(c.capability)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final capability in notes)
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Text(
              '${homeworkCapabilityLabel(capability.capability)}：'
              '${homeworkCapabilityStateLabel(capability.state)}\n'
              '${capability.reason}',
              style: GinkgoTypography.subheadline.copyWith(
                color: AppleDesign.statusPending.resolveFrom(context),
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

/// 个人文件作答的上传与提交操作区。
///
/// 上传后仍需确认提交；存在待确认提交、能力被阻断或已提交时禁用操作。
class HomeworkSubmitActions extends StatelessWidget {
  const HomeworkSubmitActions({
    super.key,
    required this.limitBytes,
    required this.receipt,
    required this.uncertain,
    required this.busy,
    required this.blocked,
    required this.onUpload,
    required this.onSubmit,
  });

  final int limitBytes;
  final HomeworkFileReceipt? receipt;
  final bool uncertain;
  final bool busy;
  final bool blocked;
  final VoidCallback onUpload;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final disabled = busy || blocked;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);

    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '个人文件作答 · 单文件上限 ${formatSpocByteSize(limitBytes)}\n'
            '上传后仍需确认提交，直接离开不会提交作业。',
            style: GinkgoTypography.footnote.copyWith(
              height: 1.45,
              color: secondary,
            ),
          ),
          const SizedBox(height: GinkgoSpacing.md),
          CupertinoButton.filled(
            minimumSize: GinkgoButtonTokens.minTarget,
            padding: GinkgoButtonTokens.paddingStandard,
            onPressed: disabled ? null : onUpload,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.cloud_upload_fill, size: GinkgoIconTokens.glyphMd),
                SizedBox(width: GinkgoSpacing.sm),
                Text('选择并上传文件'),
              ],
            ),
          ),
          if (receipt != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            DecoratedBox(
              decoration: GinkgoSurfaceTokens.cardDecoration(
                context,
                accent: GinkgoColors.accent,
                tinted: true,
                elevated: false,
              ),
              child: Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Row(
                  children: [
                    GinkgoIconTile(
                      icon: spocFileVisual(receipt!.name).icon,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: GinkgoColors.accent,
                    ),
                    const SizedBox(width: GinkgoSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '待提交文件：${receipt!.name}',
                            style: GinkgoTypography.subheadline.copyWith(
                              fontWeight: FontWeight.w600,
                              color: labelColor,
                            ),
                          ),
                          const SizedBox(height: GinkgoSpacing.xs),
                          Text(
                            '文件大小 · ${formatSpocByteSize(receipt!.size)}',
                            style: GinkgoTypography.caption.copyWith(
                              color: secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (receipt != null && !uncertain) ...[
            const SizedBox(height: GinkgoSpacing.md),
            CupertinoButton.filled(
              minimumSize: GinkgoButtonTokens.minTarget,
              padding: GinkgoButtonTokens.paddingStandard,
              onPressed: disabled ? null : onSubmit,
              child: const Text('提交作业'),
            ),
          ],
        ],
      ),
    );
  }
}

/// 本机待确认提交的提示与回查入口。
///
/// 记录仅用于回查，不保存文件内容；确认结果前禁止重新上传或提交。
class HomeworkPendingSubmissionNotice extends StatelessWidget {
  const HomeworkPendingSubmissionNotice({
    super.key,
    required this.count,
    required this.busy,
    required this.onReconcile,
  });

  final int count;
  final bool busy;
  final ValueChanged<int> onReconcile;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: GinkgoSpacing.edgeInsetsCard,
        child: Text('发现本机待确认提交。记录仅用于回查，不保存文件内容；确认结果前禁止重新上传或提交。'),
      ),
      for (var index = 0; index < count; index++)
        Padding(
          padding: const EdgeInsets.only(
            left: GinkgoSpacing.base,
            right: GinkgoSpacing.base,
            bottom: GinkgoSpacing.sm,
          ),
          child: GinkgoActionButton(
            label: '回查待确认提交 ${index + 1}',
            icon: CupertinoIcons.arrow_2_circlepath,
            variant: GinkgoButtonVariant.tinted,
            tint: AppleDesign.statusPending,
            onPressed: busy ? null : () => onReconcile(index),
          ),
        ),
    ],
  );
}

/// 作业的教师评语与退回说明。
class HomeworkFeedbackNote extends StatelessWidget {
  const HomeworkFeedbackNote({super.key, required this.data});

  final HomeworkFileWorkspace data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (data.returned)
        const AppleListTile(
          leading: Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            color: AppleDesign.statusDanger,
          ),
          title: Text('作业已退回，请查看教师要求'),
        ),
      if (data.text?.isNotEmpty == true)
        Padding(padding: GinkgoSpacing.edgeInsetsCard, child: Text(data.text!)),
      if (data.feedback?.isNotEmpty == true)
        Padding(
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Text('评语：${data.feedback}'),
        ),
    ],
  );
}

/// 作业提交被阻断时的原因说明。
class HomeworkBlockedNote extends StatelessWidget {
  const HomeworkBlockedNote({
    super.key,
    required this.blockedReason,
    required this.canSubmit,
  });

  final String? blockedReason;
  final bool canSubmit;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (blockedReason != null)
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Text(
              blockedReason!,
              style: GinkgoTypography.footnote.copyWith(color: secondary),
            ),
          ),
        if (!canSubmit && blockedReason == null)
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Text(
              '当前作业暂不支持在客户端直接提交，请在 SPOC 官网核对。',
              style: GinkgoTypography.footnote.copyWith(color: secondary),
            ),
          ),
      ],
    );
  }
}
