import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart'
    show StudentServiceLinksGateway;
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_files_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_search_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_share_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_sheets.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart'
    show readBhpanLocalUpload;
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

/// BUAA Cloud Drive workbench: multi-library browsing, real-time storage quota,
/// full-disk search, file management & uploads, received share links, and
/// one-tap handoff to Library Cloud Print.
class BhpanPage extends StatefulWidget {
  const BhpanPage({
    super.key,
    this.gateway,
    this.onSendToCloudPrint,
    this.officialLinks,
    this.platformActions = const PlatformActions(),
    this.route,
    this.isDemo = false,
  });

  final BhpanGateway? gateway;
  final Future<void> Function(BuildContext context, XFile file)?
  onSendToCloudPrint;
  final StudentServiceLinksGateway? officialLinks;
  final PlatformActions platformActions;
  final RouteChoice? route;
  final bool isDemo;

  @override
  State<BhpanPage> createState() => _BhpanPageState();
}

class _BhpanPageState extends State<BhpanPage> {
  late BhpanController _controller;
  bool _busyDialog = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _controller = BhpanController(widget.gateway)..addListener(_onChanged);
    if (widget.gateway != null && !_isBlockedByWebVpn) {
      unawaited(_controller.initialize());
    }
  }

  bool get _isBlockedByWebVpn =>
      !widget.isDemo &&
      !(widget.gateway?.isSyntheticDemo ?? false) &&
      widget.route == RouteChoice.webVpn;

  @override
  void didUpdateWidget(BhpanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway) ||
        oldWidget.route != widget.route ||
        oldWidget.isDemo != widget.isDemo) {
      _controller.removeListener(_onChanged);
      _controller.dispose();
      _attach();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  bool get _canRefreshActiveTab =>
      widget.gateway != null &&
      (!_isBlockedByWebVpn || _controller.tab == BhpanViewTab.share);

  Future<void> _refreshActiveTab() async {
    if (!_canRefreshActiveTab) return;
    switch (_controller.tab) {
      case BhpanViewTab.files:
        await Future.wait([
          _controller.loadQuota(),
          _controller.refreshCurrentDirectory(),
        ]);
      case BhpanViewTab.search:
        if (_controller.searchQuery.isNotEmpty) {
          await _controller.runSearch(_controller.searchQuery);
        }
      case BhpanViewTab.share:
        await _controller.refreshActiveShareFolder();
    }
  }

  Future<void> _createFolder() async {
    final current = _controller;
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
    if (name != null && mounted && identical(current, _controller)) {
      await current.createFolder(name);
    }
  }

  Future<void> _uploadToFolder({
    String? targetFolderId,
    BhpanScope? targetScope,
  }) async {
    final current = _controller;
    if (_busyDialog || current.hasRunningTransfer) return;
    final picker = widget.platformActions.cloudPrintFilesPicker;
    final isDemo = widget.gateway?.isSyntheticDemo ?? false;
    if (picker == null && !isDemo) return;

    _busyDialog = true;
    BhpanUploadChoice? choice;
    try {
      choice = await showBhpanUploadSourceSheet(
        context,
        canPickLocal: picker != null,
        isSyntheticDemo: isDemo,
      );
    } finally {
      _busyDialog = false;
    }
    if (choice == null || !mounted || !identical(current, _controller)) return;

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
      if (mounted && identical(current, _controller)) {
        current.reportLocalNotice(
          const MutationResponse(state: 'notSubmitted', message: '无法打开文件选择器'),
        );
      }
      return;
    }
    if (!mounted || !identical(current, _controller) || picked.isEmpty) return;
    for (final file in picked) {
      if (!mounted || !identical(current, _controller)) return;
      final prepared = await readBhpanLocalUpload(file);
      if (!mounted || !identical(current, _controller)) return;
      if (prepared.error != null || prepared.bytes == null) {
        current.reportLocalNotice(
          MutationResponse(
            state: 'notSubmitted',
            message: prepared.error ?? '无法读取本地文件',
          ),
        );
        continue;
      }
      await current.uploadFile(
        name: prepared.name,
        bytes: prepared.bytes!,
        targetFolderId: targetFolderId,
        targetScope: targetScope,
      );
    }
  }

  Future<void> _openItemActions(BhpanItem item) async {
    final current = _controller;
    if (_busyDialog) return;
    final isPersonal = item.scope == BhpanScope.personal && !_isBlockedByWebVpn;
    final isShare = item.scope == BhpanScope.receivedShare;
    final canDownload = !isShare || (current.activeShare?.canDownload ?? false);
    _busyDialog = true;
    BhpanItemAction? action;
    try {
      action = await showBhpanItemActionSheet(
        context,
        item: item,
        canDownload: canDownload,
        canWritePersonal: isPersonal,
        canSendToCloudPrint:
            canDownload && widget.onSendToCloudPrint != null,
        canSaveShare:
            isShare &&
            !_isBlockedByWebVpn &&
            (current.activeShare?.canSave ?? false),
      );
    } finally {
      _busyDialog = false;
    }
    if (action == null || !mounted || !identical(current, _controller)) return;
    switch (action) {
      case BhpanItemAction.download:
        await _downloadAndSave(item);
      case BhpanItemAction.sendToCloudPrint:
        await _sendToCloudPrint(item);
      case BhpanItemAction.saveToPersonal:
        await _pickFolderAndCopy(item, fromShare: true);
      case BhpanItemAction.details:
        await showBhpanDetailSheet(
          context,
          controller: current,
          item: item,
        );
      case BhpanItemAction.rename:
        await _renameItem(item);
      case BhpanItemAction.move:
        await _pickFolderAndMove(item);
      case BhpanItemAction.copy:
        await _pickFolderAndCopy(item, fromShare: false);
      case BhpanItemAction.delete:
        await _confirmDelete(item);
    }
  }

  Future<void> _downloadAndSave(BhpanItem item) async {
    final current = _controller;
    final download = await current.downloadItem(item);
    if (!mounted || !identical(current, _controller)) return;
    if (download.failure != null || download.bytes == null) return;
    final saver = widget.platformActions.homeworkFileSave;
    if (saver == null) return;
    final saved = await saver(
      HomeworkFileDownload(download.name ?? item.name, download.bytes!),
      isCurrent: () => mounted && identical(current, _controller),
      openAfterSave: false,
    );
    if (!mounted) return;
    if (saved.status == FileSaveStatus.saved && saved.canOpen) {
      await saved.open();
    }
  }

  Future<void> _sendToCloudPrint(BhpanItem item) async {
    final handoff = widget.onSendToCloudPrint;
    if (handoff == null || !item.canSendToCloudPrint) return;
    final current = _controller;
    final download = await current.downloadItem(item);
    if (!mounted || !identical(current, _controller)) return;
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
    final current = _controller;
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
    if (nextName != null &&
        nextName != item.name &&
        mounted &&
        identical(current, _controller)) {
      await current.renameItem(item, nextName);
    }
  }

  Future<void> _pickFolderAndMove(BhpanItem item) async {
    final current = _controller;
    if (_busyDialog) return;
    _busyDialog = true;
    BhpanItem? dest;
    try {
      final folders = await current.loadPersonalFolderDestinations();
      if (!mounted || !identical(current, _controller) || folders.isEmpty) {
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
    if (dest != null && mounted && identical(current, _controller)) {
      await current.moveItem(item, dest.id);
    }
  }

  Future<void> _pickFolderAndCopy(
    BhpanItem item, {
    required bool fromShare,
  }) async {
    final current = _controller;
    if (_busyDialog || _isBlockedByWebVpn) return;
    _busyDialog = true;
    BhpanItem? dest;
    try {
      final folders = await current.loadPersonalFolderDestinations();
      if (!mounted || !identical(current, _controller) || folders.isEmpty) {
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
    if (dest != null && mounted && identical(current, _controller)) {
      await current.copyItem(item, dest.id, fromShare: fromShare);
    }
  }

  Future<void> _confirmDelete(BhpanItem item) async {
    final current = _controller;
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
    if (confirmed && mounted && identical(current, _controller)) {
      await current.deleteItem(item);
    }
  }

  Future<void> _openOfficialPortal() async {
    final url =
        widget.officialLinks?.studentServiceUrl(kBhpanOfficialServiceId) ?? '';
    if (url.isEmpty) return;
    var opened = false;
    try {
      opened = await openSchoolLink(context, url);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) await showSchoolLinkError(context);
  }

  List<SummaryItem> _buildSummaryItems() {
    final quota = _controller.quota;
    final quotaItem = _controller.loadingQuota && quota == null
        ? const SummaryItem('已用空间', '读取中', icon: CupertinoIcons.cloud)
        : quota != null
        ? SummaryItem(
            '已用空间',
            '${formatBhpanBytes(quota.usedBytes)} / ${formatBhpanBytes(quota.allocatedBytes)}',
            icon: CupertinoIcons.cloud,
            tone: quota.usageRatio > 0.85
                ? StatusTone.pending
                : StatusTone.accent,
          )
        : const SummaryItem.unconfirmed('已用空间');

    final secondItem = switch (_controller.tab) {
      BhpanViewTab.files =>
        _controller.listing != null
            ? SummaryItem(
                '当前目录',
                '${_controller.visibleItems.length} 项',
                icon: CupertinoIcons.folder,
                tone: StatusTone.neutral,
              )
            : const SummaryItem.unconfirmed('当前目录'),
      BhpanViewTab.search => SummaryItem(
        '检索命中',
        _controller.searchResult == null
            ? '待搜索'
            : '${_controller.searchResult!.total} 项',
        icon: CupertinoIcons.search,
        tone: StatusTone.neutral,
      ),
      BhpanViewTab.share => SummaryItem(
        '分享状态',
        _controller.activeShare == null ? '未打开' : _controller.activeShare!.shareId,
        icon: CupertinoIcons.link,
        tone: _controller.activeShare == null
            ? StatusTone.neutral
            : StatusTone.success,
      ),
    };
    return [quotaItem, secondItem];
  }

  @override
  Widget build(BuildContext context) {
    final officialUrl =
        widget.officialLinks?.studentServiceUrl(kBhpanOfficialServiceId) ?? '';
    final isDemo = widget.gateway?.isSyntheticDemo ?? false;
    final busy = switch (_controller.tab) {
      BhpanViewTab.files => _controller.loadingDir || _controller.loadingQuota,
      BhpanViewTab.search => _controller.searching,
      BhpanViewTab.share => _controller.loadingShare,
    };

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(
        child: CustomScrollView(
          key: const Key('bhpan-scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            AppleRefreshPageHeader(
              title: '北航云盘',
              subtitle: '个人与共享文档库、全盘搜索、分享另存与云打印直印',
              icon: CupertinoIcons.cloud,
              refreshLabel: '刷新北航云盘',
              refreshKey: const Key('bhpan-refresh'),
              busy: busy,
              onRefresh: _canRefreshActiveTab ? _refreshActiveTab : null,
            ),
            if (_canRefreshActiveTab)
              CupertinoSliverRefreshControl(onRefresh: _refreshActiveTab),
            SliverList.list(
              children: [
                SummaryStrip(
                  key: isDemo ? const Key('bhpan-demo-banner') : null,
                  items: _buildSummaryItems(),
                  note: isDemo
                      ? '仿真演练：目录、上传与分享均在本地合成树完成。'
                      : '固定直连模式；同名写入默认不静默覆盖。',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GinkgoSpacing.pageInset,
                    vertical: GinkgoSpacing.md,
                  ),
                  child: CupertinoSlidingSegmentedControl<BhpanViewTab>(
                    key: const Key('bhpan-tab-switch'),
                    groupValue: _controller.tab,
                    children: const {
                      BhpanViewTab.files: Text('文件'),
                      BhpanViewTab.search: Text('全盘搜索'),
                      BhpanViewTab.share: Text('打开分享'),
                    },
                    onValueChanged: (value) {
                      if (value != null) _controller.selectTab(value);
                    },
                  ),
                ),
                if (_controller.activeTransfer != null)
                  BhpanTransferBanner(
                    task: _controller.activeTransfer!,
                    onCancel: _controller.cancelActiveTransfer,
                    onDismiss: _controller.dismissCompletedTransfer,
                  ),
                if (_controller.mutationNotice != null)
                  BhpanMutationBanner(
                    response: _controller.mutationNotice!,
                    onDismiss: _controller.clearMutationNotice,
                  ),
                if (widget.gateway == null)
                  const AppleStatusSection(
                    title: '当前服务暂未接入真实北航云盘通道',
                    description: '当前版本先提供仿真演练与交互验证；正式账号直连传输接入完成后即可直接读写个人云盘。',
                  )
                else if (_isBlockedByWebVpn &&
                    _controller.tab != BhpanViewTab.share)
                  const AppleStatusSection(
                    key: Key('bhpan-webvpn-blocked'),
                    title: '北航云盘暂仅支持直连模式',
                    description: '当前处于 WebVPN 会话，不自动重提密码或隐式切路线；请切回直连模式后浏览个人云盘，或切换到「打开分享」查看公开链接。',
                  )
                else
                  switch (_controller.tab) {
                    BhpanViewTab.files => BhpanFilesSection(
                      controller: _controller,
                      onCreateFolder: _createFolder,
                      onUploadFile: _uploadToFolder,
                      onItemMore: _openItemActions,
                    ),
                    BhpanViewTab.search => BhpanSearchSection(
                      controller: _controller,
                      onItemMore: _openItemActions,
                    ),
                    BhpanViewTab.share => BhpanShareSection(
                      controller: _controller,
                      canSaveToPersonal: !_isBlockedByWebVpn,
                      onItemMore: _openItemActions,
                      onSaveShareRoot: (root) =>
                          _pickFolderAndCopy(root, fromShare: true),
                      onUploadToShare: () {
                        final target =
                            _controller.currentShareFolder ??
                            (_controller.activeShare == null
                                ? null
                                : BhpanBreadcrumb(
                                    id: _controller.activeShare!.root.id,
                                    name: _controller.activeShare!.title,
                                    scope: BhpanScope.receivedShare,
                                  ));
                        if (target != null) {
                          _uploadToFolder(
                            targetFolderId: target.id,
                            targetScope: BhpanScope.receivedShare,
                          );
                        }
                      },
                    ),
                  },
                if (officialUrl.isNotEmpty)
                  AppleSection(
                    header: const Text('官方入口'),
                    children: [
                      AppleListTile(
                        key: const Key('bhpan-official-link'),
                        leading: const Icon(CupertinoIcons.globe),
                        title: const Text('打开北航云盘网页端'),
                        subtitle: const Text('可在浏览器中管理完整外链或回收站'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: _openOfficialPortal,
                      ),
                    ],
                  ),
                const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
