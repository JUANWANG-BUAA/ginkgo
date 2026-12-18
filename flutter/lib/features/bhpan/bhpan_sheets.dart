import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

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

Future<BhpanItemAction?> showBhpanItemActionSheet(
  BuildContext context, {
  required BhpanItem item,
  bool canDownload = true,
  required bool canWritePersonal,
  required bool canSendToCloudPrint,
  required bool canSaveShare,
}) => showCupertinoModalPopup<BhpanItemAction>(
  context: context,
  builder: (sheetContext) => CupertinoActionSheet(
    title: Text(item.name),
    message: Text(
      item.isFolder
          ? '文件夹 · ${item.scope.label}'
          : '${formatBhpanBytes(item.sizeBytes ?? 0)} · ${item.scope.label}',
    ),
    actions: [
      if (canDownload)
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-download'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanItemAction.download,
          ),
          child: Text(item.isFolder ? '打包下载（ZIP）' : '下载并保存'),
        ),
      if (canDownload && canSendToCloudPrint && item.canSendToCloudPrint)
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-cloud-print'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanItemAction.sendToCloudPrint,
          ),
          child: const Text('发送到图书馆云打印'),
        ),
      if (canSaveShare)
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-save-share'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanItemAction.saveToPersonal,
          ),
          child: const Text('另存到我的云盘'),
        ),
      CupertinoActionSheetAction(
        key: const Key('bhpan-action-details'),
        onPressed: () => Navigator.of(sheetContext).pop(
          BhpanItemAction.details,
        ),
        child: const Text('查看属性统计'),
      ),
      if (canWritePersonal) ...[
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-rename'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanItemAction.rename,
          ),
          child: const Text('重命名'),
        ),
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-move'),
          onPressed: () => Navigator.of(sheetContext).pop(BhpanItemAction.move),
          child: const Text('移动到…'),
        ),
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-copy'),
          onPressed: () => Navigator.of(sheetContext).pop(BhpanItemAction.copy),
          child: const Text('复制到…'),
        ),
        CupertinoActionSheetAction(
          key: const Key('bhpan-action-delete'),
          isDestructiveAction: true,
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanItemAction.delete,
          ),
          child: const Text('移入回收站'),
        ),
      ],
    ],
    cancelButton: CupertinoActionSheetAction(
      onPressed: () => Navigator.of(sheetContext).pop(),
      child: const Text('取消'),
    ),
  ),
);

/// Prompts for a validated folder or file name with inline validation error.
Future<String?> showBhpanNameDialog(
  BuildContext context, {
  required String title,
  required String placeholder,
  required String actionLabel,
  String initialValue = '',
}) async {
  final textController = TextEditingController(text: initialValue);
  String? errorText;
  try {
    return await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => CupertinoAlertDialog(
          title: Text(title),
          content: Padding(
            padding: const EdgeInsets.only(top: GinkgoSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoTextField(
                  key: const Key('bhpan-name-input'),
                  controller: textController,
                  placeholder: placeholder,
                  autofocus: true,
                  onChanged: (_) {
                    if (errorText != null) setState(() => errorText = null);
                  },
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
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            CupertinoDialogAction(
              key: const Key('bhpan-name-confirm'),
              isDefaultAction: true,
              onPressed: () {
                final candidate = textController.text;
                final err = validateBhpanName(candidate);
                if (err != null) {
                  setState(() => errorText = err);
                  return;
                }
                Navigator.of(dialogContext).pop(candidate);
              },
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  } finally {
    textController.dispose();
  }
}

/// Lets the user choose a personal destination folder for Move / Copy / Save.
Future<BhpanItem?> showBhpanFolderPickerSheet(
  BuildContext context, {
  required String title,
  required List<BhpanItem> folders,
  String? excludedId,
}) => showCupertinoModalPopup<BhpanItem>(
  context: context,
  builder: (sheetContext) => CupertinoActionSheet(
    title: Text(title),
    message: const Text('选择个人文档库中的目标文件夹（不静默覆盖同名文件）'),
    actions: [
      for (final folder in folders)
        if (folder.id != excludedId)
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
}) => showCupertinoModalPopup<BhpanUploadChoice>(
  context: context,
  builder: (sheetContext) => CupertinoActionSheet(
    title: const Text('选择上传来源'),
    message: const Text('个人文档库优先尝试秒传，同名文件默认不覆盖'),
    actions: [
      if (canPickLocal)
        CupertinoActionSheetAction(
          key: const Key('bhpan-upload-pick-local'),
          onPressed: () => Navigator.of(sheetContext).pop(
            const BhpanUploadChoice.pickLocal(),
          ),
          child: const Text('从本机选择文件'),
        ),
      if (isSyntheticDemo) ...[
        CupertinoActionSheetAction(
          key: const Key('bhpan-upload-demo-normal'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanUploadChoice.synthetic(
              name: '合成课程笔记.pdf',
              bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nSynthetic Note\n%%EOF')),
            ),
          ),
          child: const Text('仿真上传：合成课程笔记.pdf（普通上传）'),
        ),
        CupertinoActionSheetAction(
          key: const Key('bhpan-upload-demo-fast'),
          onPressed: () => Navigator.of(sheetContext).pop(
            BhpanUploadChoice.synthetic(
              name: '秒传测试讲义.pdf',
              bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nFast Match\n%%EOF')),
            ),
          ),
          child: const Text('仿真上传：秒传测试讲义.pdf（触发秒传）'),
        ),
      ],
    ],
    cancelButton: CupertinoActionSheetAction(
      onPressed: () => Navigator.of(sheetContext).pop(),
      child: const Text('取消'),
    ),
  ),
);

/// Shows item metadata and lazily queries `dir/size` statistics.
Future<void> showBhpanDetailSheet(
  BuildContext context, {
  required BhpanController controller,
  required BhpanItem item,
}) => showCupertinoModalPopup<void>(
  context: context,
  builder: (sheetContext) => _BhpanDetailSheet(
    controller: controller,
    item: item,
  ),
);

class _BhpanDetailSheet extends StatefulWidget {
  const _BhpanDetailSheet({required this.controller, required this.item});

  final BhpanController controller;
  final BhpanItem item;

  @override
  State<_BhpanDetailSheet> createState() => _BhpanDetailSheetState();
}

class _BhpanDetailSheetState extends State<_BhpanDetailSheet> {
  BhpanDirSizeRead? _stat;

  @override
  void initState() {
    super.initState();
    _loadStat();
  }

  Future<void> _loadStat() async {
    final result = await widget.controller.statItem(widget.item);
    if (mounted) setState(() => _stat = result);
  }

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoColors.systemGroupedBackground.resolveFrom(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final item = widget.item;
    final stat = _stat;

    return Container(
      key: const Key('bhpan-detail-sheet'),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(GinkgoRadii.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.headline.copyWith(
                          color: labelColor,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      key: const Key('bhpan-detail-close'),
                      minimumSize: const Size(
                        GinkgoSpacing.touchTarget,
                        GinkgoSpacing.touchTarget,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('完成'),
                    ),
                  ],
                ),
              ),
              AppleSection(
                header: const Text('基本信息'),
                children: [
                  AppleListTile(
                    title: const Text('类型'),
                    trailing: Text(item.isFolder ? '文件夹' : '文件'),
                  ),
                  AppleListTile(
                    title: const Text('所属区域'),
                    trailing: Text(item.scope.label),
                  ),
                  AppleListTile(
                    title: const Text('修改时间'),
                    trailing: Text(formatBhpanTimestamp(item.modifiedAt)),
                  ),
                  if (!item.isFolder)
                    AppleListTile(
                      title: const Text('云打印兼容'),
                      trailing: Text(
                        item.canSendToCloudPrint ? '支持直印' : '格式或大小不支持',
                      ),
                    ),
                ],
              ),
              AppleSection(
                header: const Text('容量统计'),
                children: [
                  if (stat == null)
                    const SectionFeedback(
                      loading: true,
                      label: '正在统计目录与大小',
                      hasData: false,
                    )
                  else if (stat.size == null)
                    const AppleEmptyState(
                      icon: CupertinoIcons.exclamationmark_circle,
                      title: '统计信息暂不可用',
                      description: '未能读取目录容量统计。',
                    )
                  else ...[
                    AppleListTile(
                      title: const Text('总大小'),
                      trailing: Text(formatBhpanBytes(stat.size!.totalBytes)),
                    ),
                    if (item.isFolder) ...[
                      AppleListTile(
                        title: const Text('子文件夹'),
                        trailing: Text('${stat.size!.folders} 个'),
                      ),
                      AppleListTile(
                        title: const Text('包含文件'),
                        trailing: Text('${stat.size!.files} 个'),
                      ),
                    ],
                  ],
                ],
              ),
              const SizedBox(height: GinkgoSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}
