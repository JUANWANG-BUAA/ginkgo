import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/platform/update_controller.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

class UpdateDownloadSection extends StatelessWidget {
  const UpdateDownloadSection({
    super.key,
    required this.asset,
    required this.controller,
  });
  final UpdateArtifact asset;
  final UpdateController controller;
  Future<void> _confirm(BuildContext context) async {
    final selected = controller.asset;
    if (asset.target != UpdateTarget.android) {
      final accepted = await showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: Text('安装 ${asset.version}？'),
          content: const Text('请先保存工作并等待文件传输完成。Ginkgo 将退出，安装后自动重新启动。'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('稍后'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: const Text('继续安装'),
            ),
          ],
        ),
      );
      if (accepted != true ||
          !context.mounted ||
          controller.asset != selected) {
        return;
      }
    }
    await controller.install();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final current =
          controller.asset?.sha256 == asset.sha256 &&
          controller.asset?.name == asset.name;
      final phase = current ? controller.phase : UpdateDownloadPhase.idle;
      return AppleSection(
        header: const Text('下载与安装'),
        footer: Text(
          asset.target == UpdateTarget.android
              ? '支持断点续传。安装前检查包名、版本和证书，由 Android 确认安装。'
              : '支持断点续传。请先保存工作，安装会退出并重新启动。若新版本启动失败，更新工具会尝试恢复旧版本。',
        ),
        children: [
          ApplePickerTile<UpdateDownloadSource>(
            title: '下载入口',
            value: controller.source,
            values: UpdateDownloadSource.values,
            label: (item) => item.label,
            enabled: !controller.busy,
            onSelected: controller.selectSource,
          ),
          AppleListTile(
            title: Text(switch (phase) {
              UpdateDownloadPhase.idle => '下载 ${asset.target.label} 更新',
              UpdateDownloadPhase.downloading => '正在下载…',
              UpdateDownloadPhase.paused => '继续下载',
              UpdateDownloadPhase.verifying => '正在校验安装包…',
              UpdateDownloadPhase.ready =>
                asset.target == UpdateTarget.android ? '安装更新' : '安装并重新启动',
              UpdateDownloadPhase.failed => '重试下载',
            }),
            subtitle: Text(
              current
                  ? controller.sizeLabel
                  : '${(asset.size / 1048576).toStringAsFixed(1)} MB',
            ),
            leading: Icon(
              phase == UpdateDownloadPhase.ready
                  ? CupertinoIcons.checkmark_shield
                  : CupertinoIcons.arrow_down_circle,
              color: AppleDesign.accent,
            ),
            trailing: controller.busy
                ? const GinkgoActivity(size: 16)
                : const CupertinoListTileChevron(),
            onTap: controller.busy
                ? null
                : phase == UpdateDownloadPhase.ready
                ? () => _confirm(context)
                : () => controller.download(asset),
          ),
          if (current && phase == UpdateDownloadPhase.downloading) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GinkgoSpacing.base,
                vertical: GinkgoSpacing.sm,
              ),
              child: Semantics(
                label: '下载进度',
                value: '${(controller.progress * 100).round()}%',
                child: LayoutBuilder(
                  builder: (context, bounds) => ClipRRect(
                    borderRadius: BorderRadius.circular(GinkgoRadii.bar),
                    child: Stack(
                      children: [
                        Container(
                          height: 4,
                          color: CupertinoColors.quaternarySystemFill
                              .resolveFrom(context),
                        ),
                        Container(
                          height: 4,
                          width: bounds.maxWidth * controller.progress,
                          color: CupertinoTheme.of(context).primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AppleListTile(title: const Text('暂停下载'), onTap: controller.pause),
          ],
          if (current && controller.message != null)
            AppleListTile(title: Text(controller.message!)),
        ],
      );
    },
  );
}
