import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

class CloudPrintPageNumberField extends StatelessWidget {
  const CloudPrintPageNumberField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.enabled,
    required this.placeholder,
    required this.onChanged,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final bool enabled;
  final String placeholder;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final label = CupertinoColors.label.resolveFrom(context);
    final placeholderColor = CupertinoColors.placeholderText.resolveFrom(
      context,
    );
    return CupertinoTextField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      placeholder: placeholder,
      style: GinkgoTypography.callout.copyWith(color: label),
      placeholderStyle: GinkgoTypography.callout.copyWith(
        color: placeholderColor,
      ),
      padding: GinkgoButtonTokens.paddingCompact,
      decoration: BoxDecoration(
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        borderRadius: BorderRadius.circular(GinkgoRadii.button),
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

class CloudPrintSelectedFileRow extends StatelessWidget {
  const CloudPrintSelectedFileRow({
    super.key,
    required this.file,
    required this.controller,
  });

  final CloudPrintSelectedFile file;
  final CloudPrintController controller;

  @override
  Widget build(BuildContext context) {
    final v = file.validation;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final leadingIcon = !v.supported
        ? CupertinoIcons.exclamationmark_triangle_fill
        : v.isImage
        ? CupertinoIcons.photo
        : v.isTxt
        ? CupertinoIcons.doc_plaintext
        : CupertinoIcons.doc_richtext;
    final leadingColor = !v.supported
        ? GinkgoColors.statusDanger
        : v.isImage
        ? GinkgoColors.resourcePurple
        : GinkgoColors.resourceBlue;

    final badge = v.supported
        ? GinkgoBadge(
            label: v.isJpeg && controller.options.convertJpegToPdf
                ? '将转 PDF'
                : '可上传',
            icon: CupertinoIcons.checkmark_circle_fill,
            color: GinkgoColors.statusSuccess,
            compact: true,
          )
        : const GinkgoBadge(
            label: '不可上传',
            icon: CupertinoIcons.exclamationmark_triangle_fill,
            color: GinkgoColors.statusDanger,
            compact: true,
          );

    return AppleListTile(
      leading: GinkgoIconTile(
        icon: leadingIcon,
        size: GinkgoIconTokens.md,
        iconSize: GinkgoIconTokens.glyphMd,
        color: leadingColor,
      ),
      title: Text(file.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            v.error ??
                '${formatCloudPrintBytes(file.size)}${v.disablesAutoPaper && controller.options.paper == CloudPrintPaper.auto ? ' · 按 A4 提交' : ''}',
          ),
          const SizedBox(height: GinkgoSpacing.xs),
          badge,
        ],
      ),
      trailing: CupertinoButton(
        key: Key('cloud-print-remove-${file.id}'),
        padding: EdgeInsets.zero,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: controller.uploading
            ? null
            : () => controller.removeSelectedFile(file.id),
        child: Icon(
          CupertinoIcons.xmark_circle_fill,
          color: secondary,
          semanticLabel: '移除文件',
        ),
      ),
    );
  }
}

class CloudPrintOptionRow extends StatelessWidget {
  const CloudPrintOptionRow({
    super.key,
    required this.label,
    required this.child,
    this.note,
  });

  final String label;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsListTile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: GinkgoTypography.subheadline.copyWith(color: primary),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          child,
          if (note != null) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              note!,
              style: GinkgoTypography.caption.copyWith(color: secondary),
            ),
          ],
        ],
      ),
    );
  }
}

class CloudPrintCopiesRow extends StatelessWidget {
  const CloudPrintCopiesRow({
    super.key,
    required this.copies,
    required this.disabled,
    required this.onChanged,
  });

  final int copies;
  final bool disabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoColors.label.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsListTile,
      child: Row(
        children: [
          Expanded(
            child: Text(
              '打印份数',
              style: GinkgoTypography.subheadline.copyWith(color: primary),
            ),
          ),
          CupertinoButton(
            key: const Key('cloud-print-copies-dec'),
            padding: EdgeInsets.zero,
            minimumSize: GinkgoButtonTokens.minTarget,
            onPressed: disabled || copies <= 1
                ? null
                : () => onChanged(copies - 1),
            child: const Icon(
              CupertinoIcons.minus_circle,
              semanticLabel: '减少份数',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.sm),
            child: Text(
              '$copies 份',
              key: const Key('cloud-print-copies-value'),
              style: GinkgoTypography.headline.copyWith(color: primary),
            ),
          ),
          CupertinoButton(
            key: const Key('cloud-print-copies-inc'),
            padding: EdgeInsets.zero,
            minimumSize: GinkgoButtonTokens.minTarget,
            onPressed: disabled || copies >= 999
                ? null
                : () => onChanged(copies + 1),
            child: const Icon(
              CupertinoIcons.plus_circle,
              semanticLabel: '增加份数',
            ),
          ),
        ],
      ),
    );
  }
}

class CloudPrintUploadOutcomeBadge extends StatelessWidget {
  const CloudPrintUploadOutcomeBadge({super.key, required this.state});

  final String state;

  @override
  Widget build(BuildContext context) => switch (state) {
    'accepted' => const GinkgoBadge(
      label: '已入队',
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
