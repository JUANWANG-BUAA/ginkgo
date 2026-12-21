import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';

export 'package:ginkgo_mirror/features/bhpan/bhpan_detail_sheet.dart'
    show showBhpanDetailSheet;

enum BhpanItemAction {
  download,
  sendToCloudPrint,
  saveToPersonal,
  details,
  rename,
  move,
  copy,
  delete,
}

typedef _ActionItem = ({
  Key key,
  BhpanItemAction action,
  String label,
  bool destructive,
});

List<_ActionItem> _buildItemActions({
  required BhpanItem item,
  required bool canDownload,
  required bool canWritePersonal,
  required bool canSendToCloudPrint,
  required bool canSaveShare,
}) => [
  if (canDownload)
    (
      key: const Key('bhpan-action-download'),
      action: BhpanItemAction.download,
      label: item.isFolder ? '打包下载（ZIP）' : '下载并保存',
      destructive: false,
    ),
  if (canDownload && canSendToCloudPrint && item.canSendToCloudPrint)
    (
      key: const Key('bhpan-action-cloud-print'),
      action: BhpanItemAction.sendToCloudPrint,
      label: '发送到图书馆云打印',
      destructive: false,
    ),
  if (canSaveShare)
    (
      key: const Key('bhpan-action-save-share'),
      action: BhpanItemAction.saveToPersonal,
      label: '另存到我的云盘',
      destructive: false,
    ),
  (
    key: const Key('bhpan-action-details'),
    action: BhpanItemAction.details,
    label: '查看属性统计',
    destructive: false,
  ),
  if (canWritePersonal) ...[
    (
      key: const Key('bhpan-action-rename'),
      action: BhpanItemAction.rename,
      label: '重命名',
      destructive: false,
    ),
    (
      key: const Key('bhpan-action-move'),
      action: BhpanItemAction.move,
      label: '移动到…',
      destructive: false,
    ),
    (
      key: const Key('bhpan-action-copy'),
      action: BhpanItemAction.copy,
      label: '复制到…',
      destructive: false,
    ),
    (
      key: const Key('bhpan-action-delete'),
      action: BhpanItemAction.delete,
      label: '移入回收站',
      destructive: true,
    ),
  ],
];

Future<BhpanItemAction?> showBhpanItemActionSheet(
  BuildContext context, {
  required BhpanItem item,
  bool canDownload = true,
  bool pendingDelete = false,
  required bool canWritePersonal,
  required bool canSendToCloudPrint,
  required bool canSaveShare,
}) {
  final actions = _buildItemActions(
    item: item,
    canDownload: canDownload,
    canWritePersonal: canWritePersonal && !pendingDelete,
    canSendToCloudPrint: canSendToCloudPrint,
    canSaveShare: canSaveShare,
  );
  final subtitle = pendingDelete
      ? '删除结果待核实，请刷新所在目录后再操作'
      : item.isFolder
      ? '文件夹 · ${item.scope.label}'
      : '${item.sizeBytes != null ? formatBhpanBytes(item.sizeBytes!) : '大小未知'} · ${item.scope.label}';
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showGinkgoModalSheet<BhpanItemAction>(
      context: context,
      desktopMaxWidth: GinkgoLayout.formMaxWidth,
      builder: (sheetContext) => _BhpanDesktopActionDialog(
        title: item.name,
        subtitle: subtitle,
        children: [
          for (final entry in actions)
            AppleListTile(
              key: entry.key,
              title: Text(
                entry.label,
                style: entry.destructive
                    ? TextStyle(
                        color: GinkgoColors.statusDanger.resolveFrom(
                          sheetContext,
                        ),
                      )
                    : null,
              ),
              onTap: () => Navigator.of(sheetContext).pop(entry.action),
            ),
        ],
      ),
    );
  }
  return showCupertinoModalPopup<BhpanItemAction>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: Text(item.name),
      message: Text(subtitle),
      actions: [
        for (final entry in actions)
          CupertinoActionSheetAction(
            key: entry.key,
            isDestructiveAction: entry.destructive,
            onPressed: () => Navigator.of(sheetContext).pop(entry.action),
            child: Text(entry.label),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(sheetContext).pop(),
        child: const Text('取消'),
      ),
    ),
  );
}

/// Prompts for a validated folder or file name with inline validation error.
Future<String?> showBhpanNameDialog(
  BuildContext context, {
  required String title,
  required String placeholder,
  required String actionLabel,
  String initialValue = '',
}) => showCupertinoDialog<String>(
  context: context,
  builder: (_) => _NameDialog(
    title: title,
    placeholder: placeholder,
    actionLabel: actionLabel,
    initialValue: initialValue,
  ),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.placeholder,
    required this.actionLabel,
    required this.initialValue,
  });
  final String title;
  final String placeholder;
  final String actionLabel;
  final String initialValue;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final textController = TextEditingController(text: widget.initialValue);
  String? errorText;

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void submit() {
      if (ModalRoute.of(context)?.isCurrent != true) return;
      final candidate = textController.text;
      final err = validateBhpanName(candidate);
      if (err != null) {
        setState(() => errorText = err);
        return;
      }
      Navigator.of(context).pop(candidate);
    }

    return CupertinoAlertDialog(
      title: Text(widget.title),
      content: Padding(
        padding: const EdgeInsets.only(top: GinkgoSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: widget.placeholder,
              child: CupertinoTextField(
                key: const Key('bhpan-name-input'),
                controller: textController,
                placeholder: widget.placeholder,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submit(),
                onChanged: (_) {
                  if (errorText != null) setState(() => errorText = null);
                },
              ),
            ),
            if (errorText != null) ...[
              const SizedBox(height: GinkgoSpacing.xs),
              Text(
                errorText!,
                key: const Key('bhpan-name-error'),
                style: GinkgoTypography.footnote.copyWith(
                  color: GinkgoColors.statusDanger.resolveFrom(context),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        CupertinoDialogAction(
          key: const Key('bhpan-name-confirm'),
          isDefaultAction: true,
          onPressed: submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}

/// Lets the user choose a personal destination folder for Move / Copy / Save.
Future<BhpanItem?> showBhpanFolderPickerSheet(
  BuildContext context, {
  required String title,
  required List<BhpanItem> folders,
  String? excludedId,
}) {
  final targets = [
    for (final folder in folders)
      if (folder.id != excludedId) folder,
  ];
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showGinkgoModalSheet<BhpanItem>(
      context: context,
      desktopMaxWidth: GinkgoLayout.formMaxWidth,
      builder: (sheetContext) => _BhpanDesktopActionDialog(
        title: title,
        subtitle: '选择个人文档库中的目标文件夹（不静默覆盖同名文件）',
        children: [
          for (final folder in targets)
            AppleListTile(
              key: ValueKey('bhpan-dest-${folder.id}'),
              title: Text(folder.name),
              onTap: () => Navigator.of(sheetContext).pop(folder),
            ),
        ],
      ),
    );
  }
  return showCupertinoModalPopup<BhpanItem>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: Text(title),
      message: const Text('选择个人文档库中的目标文件夹（不静默覆盖同名文件）'),
      actions: [
        for (final folder in targets)
          CupertinoActionSheetAction(
            key: ValueKey('bhpan-dest-${folder.id}'),
            onPressed: () => Navigator.of(sheetContext).pop(folder),
            child: Text(folder.name),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(sheetContext).pop(),
        child: const Text('取消'),
      ),
    ),
  );
}

/// Upload chooser: picks local device files or (in synthetic demo mode) lets
/// the user trigger deterministic synthetic uploads (normal or fast-upload hit).
class BhpanUploadChoice {
  const BhpanUploadChoice.pickLocal()
    : pickLocal = true,
      syntheticName = null,
      syntheticBytes = null;

  const BhpanUploadChoice.synthetic({
    required String name,
    required Uint8List bytes,
  }) : pickLocal = false,
       syntheticName = name,
       syntheticBytes = bytes;

  final bool pickLocal;
  final String? syntheticName;
  final Uint8List? syntheticBytes;
}

Future<BhpanUploadChoice?> showBhpanUploadSourceSheet(
  BuildContext context, {
  required bool canPickLocal,
  required bool isSyntheticDemo,
  bool isShareTarget = false,
}) {
  final message = isShareTarget
      ? '上传到接收的分享目录，同名文件默认不覆盖'
      : '个人文档库优先尝试秒传，同名文件默认不覆盖';
  final choices = <({Key key, String label, BhpanUploadChoice choice})>[
    if (canPickLocal)
      (
        key: const Key('bhpan-upload-pick-local'),
        label: '从本机选择文件',
        choice: const BhpanUploadChoice.pickLocal(),
      ),
    if (isSyntheticDemo) ...[
      (
        key: const Key('bhpan-upload-demo-normal'),
        label: '离线演示：合成课程笔记.pdf（普通上传）',
        choice: BhpanUploadChoice.synthetic(
          name: '合成课程笔记.pdf',
          bytes: Uint8List.fromList(
            utf8.encode('%PDF-1.4\nSynthetic Note\n%%EOF'),
          ),
        ),
      ),
      (
        key: const Key('bhpan-upload-demo-fast'),
        label: '离线演示：秒传测试讲义.pdf（触发秒传）',
        choice: BhpanUploadChoice.synthetic(
          name: '秒传测试讲义.pdf',
          bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nFast Match\n%%EOF')),
        ),
      ),
    ],
  ];
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showGinkgoModalSheet<BhpanUploadChoice>(
      context: context,
      desktopMaxWidth: GinkgoLayout.formMaxWidth,
      builder: (sheetContext) => _BhpanDesktopActionDialog(
        title: '选择上传来源',
        subtitle: message,
        children: [
          for (final entry in choices)
            AppleListTile(
              key: entry.key,
              title: Text(entry.label),
              onTap: () => Navigator.of(sheetContext).pop(entry.choice),
            ),
        ],
      ),
    );
  }
  return showCupertinoModalPopup<BhpanUploadChoice>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: const Text('选择上传来源'),
      message: Text(message),
      actions: [
        for (final entry in choices)
          CupertinoActionSheetAction(
            key: entry.key,
            onPressed: () => Navigator.of(sheetContext).pop(entry.choice),
            child: Text(entry.label),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(sheetContext).pop(),
        child: const Text('取消'),
      ),
    ),
  );
}

class _BhpanDesktopActionDialog extends StatelessWidget {
  const _BhpanDesktopActionDialog({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.headline.copyWith(
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(height: GinkgoSpacing.xs),
                      Text(
                        subtitle,
                        style: GinkgoTypography.footnote.copyWith(
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: GinkgoButtonTokens.minTarget,
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
              ],
            ),
          ),
          AppleSection(children: children),
          const SizedBox(height: GinkgoSpacing.base),
        ],
      ),
    );
  }
}
