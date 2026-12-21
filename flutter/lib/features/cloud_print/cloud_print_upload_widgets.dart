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
    this.textInputAction = TextInputAction.done,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final bool enabled;
  final String placeholder;
  final VoidCallback onChanged;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    final label = CupertinoColors.label.resolveFrom(context);
    final placeholderColor = CupertinoColors.placeholderText.resolveFrom(
      context,
    );
    return Semantics(
      label: placeholder,
      child: CupertinoTextField(
        key: fieldKey,
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        textInputAction: textInputAction,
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
      ),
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
      trailing: GinkgoIconButton(
        buttonKey: Key('cloud-print-remove-${file.id}'),
        icon: CupertinoIcons.xmark_circle_fill,
        label: '移除文件',
        variant: GinkgoIconButtonVariant.ghost,
        onPressed: controller.uploading
            ? null
            : () => controller.removeSelectedFile(file.id),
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

  Future<void> _editCopies(BuildContext context) async {
    final controller = TextEditingController(text: '$copies');
    try {
      final entered = await showCupertinoDialog<int>(
        context: context,
        builder: (dialogContext) {
          void submit() {
            final parsed = int.tryParse(controller.text.trim());
            if (parsed != null && parsed >= 1 && parsed <= 999) {
              Navigator.of(dialogContext).pop(parsed);
            }
          }

          return CupertinoAlertDialog(
            title: const Text('输入打印份数'),
            content: Padding(
              padding: const EdgeInsets.only(top: GinkgoSpacing.sm),
              child: CupertinoTextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                placeholder: '1–999',
                onSubmitted: (_) => submit(),
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('取消'),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: submit,
                child: const Text('确定'),
              ),
            ],
          );
        },
      );
      if (entered != null) onChanged(entered);
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoColors.label.resolveFrom(context);
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GinkgoIconButton(
          buttonKey: const Key('cloud-print-copies-dec'),
          icon: CupertinoIcons.minus,
          label: '减少份数',
          variant: GinkgoIconButtonVariant.tonal,
          circular: true,
          onPressed: disabled || copies <= 1
              ? null
              : () => onChanged(copies - 1),
        ),
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.sm),
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: disabled ? null : () => _editCopies(context),
          child: Text(
            '$copies 份',
            key: const Key('cloud-print-copies-value'),
            style: GinkgoTypography.headline.copyWith(
              color: primary,
              fontFeatures: GinkgoTypography.tabularDigits,
            ),
          ),
        ),
        GinkgoIconButton(
          buttonKey: const Key('cloud-print-copies-inc'),
          icon: CupertinoIcons.plus,
          label: '增加份数',
          variant: GinkgoIconButtonVariant.tonal,
          circular: true,
          onPressed: disabled || copies >= 999
              ? null
              : () => onChanged(copies + 1),
        ),
      ],
    );
    return Padding(
      padding: GinkgoSpacing.edgeInsetsListTile,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.35;
          final labelText = Text(
            '打印份数',
            style: GinkgoTypography.subheadline.copyWith(color: primary),
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelText,
                const SizedBox(height: GinkgoSpacing.xs),
                controls,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: labelText),
              controls,
            ],
          );
        },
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
