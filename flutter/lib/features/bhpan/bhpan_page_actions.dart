import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_sheets.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart'
    show readBhpanLocalUpload;
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';

/// Orchestrates modal dialogs and local file I/O actions for [BhpanPage].
class BhpanPageActions {
  BhpanPageActions({
    required this.context,
    required this.currentController,
    required this.isCurrent,
    required this.platformActions,
    required this.isBlockedByWebVpn,
    this.onSendToCloudPrint,
  });

  final BuildContext context;
  final BhpanController Function() currentController;
  final bool Function(BhpanController controller) isCurrent;
  final PlatformActions platformActions;
  final bool isBlockedByWebVpn;
  final Future<void> Function(BuildContext context, XFile file)?
  onSendToCloudPrint;

  bool _busyDialog = false;

  Future<void> createFolder() async {
    final current = currentController();
    if (_busyDialog) return;
    _busyDialog = true;
    String? name;
    try {
      name = await showBhpanNameDialog(
        context,
        title: '新建文件夹',
        placeholder: '输入文件夹名称',
        actionLabel: '创建',
      );
    } finally {
      _busyDialog = false;
    }
    if (name != null && isCurrent(current)) {
      await current.createFolder(name);
    }
  }

  Future<void> uploadToFolder({
    String? targetFolderId,
    BhpanScope? targetScope,
  }) async {
    final current = currentController();
    if (_busyDialog || current.hasRunningTransfer) return;
    final picker =
        platformActions.multiFilesPicker ??
        platformActions.cloudPrintFilesPicker;
    final isDemo = current.gateway?.isSyntheticDemo ?? false;
    if (picker == null && !isDemo) return;

    BhpanUploadChoice? choice;
    if (!isDemo && picker != null) {
      choice = const BhpanUploadChoice.pickLocal();
    } else {
      _busyDialog = true;
      try {
        choice = await showBhpanUploadSourceSheet(
          context,
          canPickLocal: picker != null,
          isSyntheticDemo: isDemo,
          isShareTarget: targetScope == BhpanScope.receivedShare,
        );
      } finally {
        _busyDialog = false;
      }
    }
    if (choice == null || !isCurrent(current)) return;

    if (!choice.pickLocal &&
        choice.syntheticName != null &&
        choice.syntheticBytes != null) {
      await current.uploadFile(
        name: choice.syntheticName!,
        bytes: choice.syntheticBytes!,
        targetFolderId: targetFolderId,
        targetScope: targetScope,
      );
      return;
    }

    if (picker == null) return;
    List<XFile> picked;
    try {
      picked = await picker();
    } catch (_) {
      if (isCurrent(current)) {
        current.reportLocalNotice(
          const MutationResponse(state: 'notSubmitted', message: '无法打开文件选择器'),
        );
      }
      return;
    }
    if (!isCurrent(current) || picked.isEmpty) return;
    final failures = <({String state, String message})>[];
    var lastFailedInUpload = false;
    for (final file in picked) {
      if (!isCurrent(current)) return;
      final prepared = await readBhpanLocalUpload(file);
      if (!isCurrent(current)) return;
      if (prepared.error != null || prepared.bytes == null) {
        lastFailedInUpload = false;
        failures.add((
          state: 'notSubmitted',
          message: prepared.error ?? '无法读取“${file.name}”',
        ));
        continue;
      }
      final resp = await current.uploadFile(
        name: prepared.name,
        bytes: prepared.bytes!,
        targetFolderId: targetFolderId,
        targetScope: targetScope,
      );
      if (current.activeTransfer?.phase == BhpanTransferPhase.cancelled) {
        lastFailedInUpload = false;
        break;
      }
      if (resp.state != 'accepted') {
        lastFailedInUpload = true;
        failures.add((
          state: resp.state,
          message: '${prepared.name}：${resp.message}',
        ));
      } else {
        lastFailedInUpload = false;
      }
    }
    // Single failure already surfaced by the active upload transfer banner
    // keeps its exact honest state without duplicating a second banner.
    final alreadyShownByTransfer = failures.length == 1 && lastFailedInUpload;
    if (failures.isNotEmpty && !alreadyShownByTransfer && isCurrent(current)) {
      final hasUncertain = failures.any((f) => f.state == 'uncertain');
      final hasRejected = failures.any((f) => f.state == 'rejected');
      final aggregateState = hasUncertain
          ? 'uncertain'
          : hasRejected
          ? 'rejected'
          : 'notSubmitted';
      final summary = failures.length == 1
          ? failures.single.message
          : hasUncertain
          ? '部分文件上传结果待核实（${failures.length} 个未确认）：${failures.first.message}'
          : '部分文件未完成上传（${failures.length} 个）：${failures.first.message}';
      current.reportLocalNotice(
        MutationResponse(state: aggregateState, message: summary),
      );
    }
  }

  Future<void> openItemActions(BhpanItem item) async {
    final current = currentController();
    if (_busyDialog) return;
    final isPersonal = item.scope == BhpanScope.personal && !isBlockedByWebVpn;
    final isShare = item.scope == BhpanScope.receivedShare;
    final isDemo = current.gateway?.isSyntheticDemo ?? false;
    final canDownload =
        (!isShare || (current.activeShare?.canDownload ?? false)) &&
        (!item.isFolder || isDemo);
    _busyDialog = true;
    BhpanItemAction? action;
    try {
      action = await showBhpanItemActionSheet(
        context,
        item: item,
        canDownload: canDownload,
        canWritePersonal: isPersonal,
        canSendToCloudPrint: canDownload && onSendToCloudPrint != null,
        canSaveShare:
            isShare &&
            !isBlockedByWebVpn &&
            (current.activeShare?.canSave ?? false),
      );
    } finally {
      _busyDialog = false;
    }
    if (action == null || !isCurrent(current) || !context.mounted) return;
    switch (action) {
      case BhpanItemAction.download:
        await _downloadAndSave(item);
      case BhpanItemAction.sendToCloudPrint:
        await _sendToCloudPrint(item);
      case BhpanItemAction.saveToPersonal:
        await pickFolderAndCopy(item, fromShare: true);
      case BhpanItemAction.details:
        await showBhpanDetailSheet(context, controller: current, item: item);
      case BhpanItemAction.rename:
        await _renameItem(item);
      case BhpanItemAction.move:
        await _pickFolderAndMove(item);
      case BhpanItemAction.copy:
        await pickFolderAndCopy(item, fromShare: false);
      case BhpanItemAction.delete:
        await _confirmDelete(item);
    }
  }

  Future<void> _downloadAndSave(BhpanItem item) async {
    final current = currentController();
    final saver =
        platformActions.bhpanFileSave ?? platformActions.homeworkFileSave;
    if (saver == null) {
      current.reportLocalNotice(
        const MutationResponse(
          state: 'notSubmitted',
          message: '当前平台未配置本地保存能力，请在北航云盘网页端下载',
        ),
      );
      return;
    }
    final maxSaveBytes = bhpanMaxDownloadBytesForPlatform(defaultTargetPlatform);
    if (item.sizeBytes != null && item.sizeBytes! > maxSaveBytes) {
      final limitMiB = maxSaveBytes ~/ (1024 * 1024);
      current.reportLocalNotice(
        MutationResponse(
          state: 'notSubmitted',
          message: '“${item.name}”超过当前平台单次下载保存上限（$limitMiB MiB），请在北航云盘网页端下载',
        ),
      );
      return;
    }
    final download = await current.downloadItem(item);
    if (!isCurrent(current) || !context.mounted) return;
    if (download.failure != null || download.bytes == null) return;
    final fileName = download.name ?? item.name;
    if (download.bytes!.length > maxSaveBytes) {
      final limitMiB = maxSaveBytes ~/ (1024 * 1024);
      current.updateTransferOutcome(
        phase: BhpanTransferPhase.failed,
        message: '“$fileName”超过当前平台单次保存上限（$limitMiB MiB），请在北航云盘网页端下载',
      );
      return;
    }
    try {
      final saved = await saver(
        HomeworkFileDownload(fileName, download.bytes!),
        isCurrent: () => isCurrent(current),
        openAfterSave: false,
      );
      if (!isCurrent(current)) return;
      switch (saved.status) {
        case FileSaveStatus.saved:
          current.updateTransferOutcome(
            phase: BhpanTransferPhase.completed,
            message: '已保存“$fileName”',
          );
          if (saved.canOpen) {
            final opened = await saved.open();
            if (isCurrent(current) && opened != FileOpenStatus.opened) {
              current.updateTransferOutcome(
                phase: BhpanTransferPhase.completed,
                message: '已保存“$fileName”，请在文件管理器中打开',
              );
            }
          }
        case FileSaveStatus.cancelled:
          current.updateTransferOutcome(
            phase: BhpanTransferPhase.cancelled,
            message: '已取消保存“$fileName”',
          );
        case FileSaveStatus.stale:
          current.updateTransferOutcome(
            phase: BhpanTransferPhase.cancelled,
            message: '页面已变化，已停止保存',
          );
      }
    } on ArgumentError {
      if (!isCurrent(current)) return;
      final limitMiB = maxSaveBytes ~/ (1024 * 1024);
      current.updateTransferOutcome(
        phase: BhpanTransferPhase.failed,
        message: '“$fileName”超过当前平台单次保存上限（$limitMiB MiB），请在北航云盘网页端下载',
      );
    } catch (_) {
      if (!isCurrent(current)) return;
      current.updateTransferOutcome(
        phase: BhpanTransferPhase.failed,
        message: '保存“$fileName”失败，请检查文件大小限制或存储权限',
      );
    }
  }

  Future<void> _sendToCloudPrint(BhpanItem item) async {
    final handoff = onSendToCloudPrint;
    if (handoff == null || !item.canSendToCloudPrint) return;
    final current = currentController();
    final download = await current.downloadItem(item);
    if (!isCurrent(current) || !context.mounted) return;
    if (download.failure != null || download.bytes == null) return;

    final rawName = (download.name ?? item.name).trim();
    final safeName = rawName.split(RegExp(r'[/\\]')).last;
    final file = XFile.fromData(
      download.bytes!,
      path: safeName,
      name: safeName,
    );
    await handoff(context, file);
  }

  Future<void> _renameItem(BhpanItem item) async {
    final current = currentController();
    if (_busyDialog) return;
    _busyDialog = true;
    String? nextName;
    try {
      nextName = await showBhpanNameDialog(
        context,
        title: '重命名',
        placeholder: '输入新名称',
        actionLabel: '保存',
        initialValue: item.name,
      );
    } finally {
      _busyDialog = false;
    }
    if (nextName != null && nextName != item.name && isCurrent(current)) {
      await current.renameItem(item, nextName);
    }
  }

  Future<void> _pickFolderAndMove(BhpanItem item) async {
    final current = currentController();
    if (_busyDialog) return;
    _busyDialog = true;
    BhpanItem? dest;
    try {
      final folders = await current.loadPersonalFolderDestinations();
      if (!isCurrent(current) || !context.mounted) return;
      if (folders.isEmpty) {
        current.reportLocalNotice(
          const MutationResponse(
            state: 'notSubmitted',
            message: '未能读取个人文档库目录，请稍后重试',
          ),
        );
        return;
      }
      dest = await showBhpanFolderPickerSheet(
        context,
        title: '移动“${item.name}”到',
        folders: folders,
        excludedId: item.id,
      );
    } finally {
      _busyDialog = false;
    }
    if (dest != null && isCurrent(current)) {
      await current.moveItem(item, dest.id);
    }
  }

  Future<void> pickFolderAndCopy(
    BhpanItem item, {
    required bool fromShare,
  }) async {
    final current = currentController();
    if (_busyDialog || isBlockedByWebVpn) return;
    _busyDialog = true;
    BhpanItem? dest;
    try {
      final folders = await current.loadPersonalFolderDestinations();
      if (!isCurrent(current) || !context.mounted) return;
      if (folders.isEmpty) {
        current.reportLocalNotice(
          const MutationResponse(
            state: 'notSubmitted',
            message: '未能读取个人文档库目录，请稍后重试',
          ),
        );
        return;
      }
      dest = await showBhpanFolderPickerSheet(
        context,
        title: fromShare ? '另存“${item.name}”到' : '复制“${item.name}”到',
        folders: folders,
        excludedId: item.id,
      );
    } finally {
      _busyDialog = false;
    }
    if (dest != null && isCurrent(current)) {
      await current.copyItem(item, dest.id, fromShare: fromShare);
    }
  }

  Future<void> _confirmDelete(BhpanItem item) async {
    final current = currentController();
    if (_busyDialog) return;
    _busyDialog = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认移入回收站？',
        detail: '“${item.name}”将移入北航云盘回收站，可在回收站保留期内恢复。',
        action: '移入回收站',
        destructive: true,
      );
    } finally {
      _busyDialog = false;
    }
    if (confirmed && isCurrent(current)) {
      await current.deleteItem(item);
    }
  }
}
