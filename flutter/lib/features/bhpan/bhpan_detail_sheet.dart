import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Shows item metadata and lazily queries `dir/size` statistics.
Future<void> showBhpanDetailSheet(
  BuildContext context, {
  required BhpanController controller,
  required BhpanItem item,
}) => showGinkgoModalSheet<void>(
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
    if (widget.item.isFolder) {
      _loadStat();
    }
  }

  Future<void> _loadStat() async {
    setState(() => _stat = null);
    final result = await widget.controller.statItem(widget.item);
    if (mounted) setState(() => _stat = result);
  }

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final maxHeight = (MediaQuery.sizeOf(context).height * 0.78).clamp(
      320.0,
      680.0,
    );
    final item = widget.item;
    final stat = _stat;

    return ConstrainedBox(
      key: const Key('bhpan-detail-sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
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
                    GinkgoActionButton(
                      buttonKey: const Key('bhpan-detail-close'),
                      label: '关闭',
                      variant: GinkgoButtonVariant.ghost,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              AppleSection(
                header: const Text('基本信息'),
                children: [
                  AppleListTile(
                    title: const Text('类型'),
                    additionalInfo: Text(item.isFolder ? '文件夹' : '文件'),
                  ),
                  AppleListTile(
                    title: const Text('所属区域'),
                    additionalInfo: Text(item.scope.label),
                  ),
                  AppleListTile(
                    title: const Text('修改时间'),
                    additionalInfo: Text(formatBhpanTimestamp(item.modifiedAt)),
                  ),
                  if (!item.isFolder)
                    AppleListTile(
                      title: const Text('云打印兼容'),
                      additionalInfo: Text(
                        item.canSendToCloudPrint ? '支持直印' : '格式或大小不支持',
                      ),
                    ),
                ],
              ),
              AppleSection(
                header: const Text('容量统计'),
                children: [
                  if (!item.isFolder)
                    AppleListTile(
                      title: const Text('文件大小'),
                      additionalInfo: Text(
                        item.sizeBytes != null
                            ? formatBhpanBytes(item.sizeBytes!)
                            : '大小未知',
                      ),
                    )
                  else if (stat == null)
                    const SectionFeedback(
                      loading: true,
                      label: '正在统计目录与大小',
                      hasData: false,
                    )
                  else if (stat.size == null)
                    AppleEmptyState(
                      icon: CupertinoIcons.exclamationmark_circle,
                      title: '统计信息暂不可用',
                      description: stat.failure != null
                          ? bhpanFailureMessage(stat.failure!)
                          : '未能读取目录容量统计。',
                      error: true,
                      action: '重试',
                      onAction: _loadStat,
                    )
                  else ...[
                    AppleListTile(
                      title: const Text('总大小'),
                      additionalInfo: Text(
                        formatBhpanBytes(stat.size!.totalBytes),
                      ),
                    ),
                    AppleListTile(
                      title: const Text('子文件夹'),
                      additionalInfo: Text('${stat.size!.folders} 个'),
                    ),
                    AppleListTile(
                      title: const Text('包含文件'),
                      additionalInfo: Text('${stat.size!.files} 个'),
                    ),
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
