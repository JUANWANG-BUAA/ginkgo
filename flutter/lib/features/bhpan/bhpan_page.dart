import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart'
    show StudentServiceLinksGateway;
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_files_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_result_rows.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_search_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_share_section.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/long_page_scroll.dart';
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
  late BhpanPageActions _actions;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _controller = BhpanController(widget.gateway)..addListener(_onChanged);
    _actions = _createActions();
    if (widget.gateway != null && !_isBlockedByWebVpn) {
      unawaited(_controller.initialize());
    }
  }

  BhpanPageActions _createActions() => BhpanPageActions(
    context: context,
    currentController: () => _controller,
    isCurrent: (controller) => mounted && identical(controller, _controller),
    platformActions: widget.platformActions,
    isBlockedByWebVpn: _isBlockedByWebVpn,
    onSendToCloudPrint: widget.onSendToCloudPrint,
  );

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
    } else if (!identical(oldWidget.platformActions, widget.platformActions) ||
        oldWidget.onSendToCloudPrint != widget.onSendToCloudPrint) {
      _actions = _createActions();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  bool get _canRefreshActiveTab {
    if (widget.gateway == null) return false;
    if (_isBlockedByWebVpn && _controller.tab != BhpanViewTab.share) {
      return false;
    }
    return switch (_controller.tab) {
      BhpanViewTab.files => true,
      BhpanViewTab.search => _controller.searchQuery.isNotEmpty,
      BhpanViewTab.share => _controller.currentShareFolder != null,
    };
  }

  bool get _canPopUpFolder => switch (_controller.tab) {
    BhpanViewTab.files => _controller.breadcrumbs.length > 1,
    BhpanViewTab.share => _controller.shareBreadcrumbs.length > 1,
    BhpanViewTab.search => false,
  };

  void _handlePopInvoked(bool didPop, Object? result) {
    if (didPop) return;
    if (_controller.hasRunningTransfer || _controller.mutating) return;
    if (_controller.tab == BhpanViewTab.files &&
        _controller.breadcrumbs.length > 1) {
      unawaited(_controller.navigateUp());
    } else if (_controller.tab == BhpanViewTab.share &&
        _controller.shareBreadcrumbs.length > 1) {
      unawaited(
        _controller.navigateShareBreadcrumb(
          _controller.shareBreadcrumbs.length - 2,
        ),
      );
    }
  }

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
            '${(quota.usageRatio * 100).toStringAsFixed(1)}%',
            icon: CupertinoIcons.cloud,
            tone: quota.usageRatio > 0.85
                ? StatusTone.pending
                : StatusTone.neutral,
          )
        : const SummaryItem.unconfirmed('已用空间');

    final listing = _controller.listing;
    final hasFilter = _controller.localFilter.trim().isNotEmpty;
    final secondItem = switch (_controller.tab) {
      BhpanViewTab.files =>
        listing != null
            ? SummaryItem(
                '当前目录',
                hasFilter
                    ? '${_controller.visibleItems.length} / ${listing.items.length} 项'
                    : '${listing.items.length} 项',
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
        _controller.activeShare == null ? '未打开' : '已打开',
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
    final canPickLocal =
        widget.platformActions.multiFilesPicker != null ||
        widget.platformActions.cloudPrintFilesPicker != null;
    final blocked = _isBlockedByWebVpn && _controller.tab != BhpanViewTab.share;
    final rows = widget.gateway == null || blocked
        ? BhpanResultRows.empty
        : BhpanResultRows.from(_controller, _actions.openItemActions);
    final busy = switch (_controller.tab) {
      BhpanViewTab.files => _controller.loadingDir || _controller.loadingQuota,
      BhpanViewTab.search => _controller.searching,
      BhpanViewTab.share => _controller.loadingShare,
    };
    final canPop =
        !_controller.hasRunningTransfer &&
        !_controller.mutating &&
        !_canPopUpFolder;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: _handlePopInvoked,
      child: PageRefreshShortcut(
        onRefresh: _canRefreshActiveTab ? _refreshActiveTab : null,
        child: CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
            context,
          ),
          child: SafeArea(
            child: LongPageScroll(
              controller: _scrollController,
              child: CustomScrollView(
                key: const Key('bhpan-scroll'),
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  AppleRefreshPageHeader(
                    title: '北航云盘',
                    section: '校园',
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
                      if (widget.gateway != null) ...[
                        SummaryStrip(
                          key: isDemo ? const Key('bhpan-demo-banner') : null,
                          items: _buildSummaryItems(),
                          note: isDemo
                              ? '离线演示：目录、上传与分享均使用本地合成样例。'
                              : _isBlockedByWebVpn
                              ? 'WebVPN 下仅开放分享链接浏览与下载；个人云盘需切回直连模式。'
                              : '固定直连模式；同名写入默认不静默覆盖。',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.pageInset,
                            vertical: GinkgoSpacing.md,
                          ),
                          child: GinkgoSegmentedControl<BhpanViewTab>(
                            key: const Key('bhpan-tab-switch'),
                            title: '云盘视图',
                            groupValue: _controller.tab,
                            values: BhpanViewTab.values,
                            label: (tab) => switch (tab) {
                              BhpanViewTab.files => '文件',
                              BhpanViewTab.search => '全盘搜索',
                              BhpanViewTab.share => '打开分享',
                            },
                            onChanged: _controller.selectTab,
                          ),
                        ),
                      ],
                      GinkgoReveal(
                        visible: _controller.activeTransfer != null,
                        child: _controller.activeTransfer == null
                            ? const SizedBox.shrink()
                            : BhpanTransferBanner(
                                task: _controller.activeTransfer!,
                                onCancel: _controller.cancelActiveTransfer,
                                onDismiss: _controller.dismissCompletedTransfer,
                              ),
                      ),
                      GinkgoReveal(
                        visible:
                            _controller.mutationNotice != null &&
                            !_controller.isMutationRedundantWithTransfer,
                        child:
                            _controller.mutationNotice != null &&
                                !_controller.isMutationRedundantWithTransfer
                            ? BhpanMutationBanner(
                                response: _controller.mutationNotice!,
                                onDismiss: _controller.clearMutationNotice,
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (widget.gateway == null)
                        AppleStatusSection(
                          title: '当前账号暂未接入应用内北航云盘',
                          description: '可在登录页体验离线演示，或直接打开北航云盘网页端管理个人文件与分享。',
                          action: officialUrl.isNotEmpty ? '打开北航云盘网页端' : null,
                          onAction: officialUrl.isNotEmpty
                              ? _openOfficialPortal
                              : null,
                        )
                      else if (blocked)
                        AppleStatusSection(
                          key: const Key('bhpan-webvpn-blocked'),
                          title: '北航云盘暂仅支持直连模式',
                          description: '当前处于 WebVPN 会话，不自动重提密码或隐式切路线；请切回直连模式后浏览个人云盘，或切换到「打开分享」查看公开链接。',
                          action: '切换到「打开分享」',
                          onAction: () =>
                              _controller.selectTab(BhpanViewTab.share),
                        ),
                    ],
                  ),
                  // Keep input controllers mounted when the rows scroll away.
                  if (widget.gateway != null && !blocked)
                    SliverToBoxAdapter(
                      key: ObjectKey(_controller),
                      child: GinkgoStateSwitcher(
                        child: KeyedSubtree(
                          key: ValueKey('bhpan-tab-${_controller.tab.name}'),
                          child: switch (_controller.tab) {
                            BhpanViewTab.files => BhpanFilesSection(
                              controller: _controller,
                              canUpload: canPickLocal || isDemo,
                              onCreateFolder: _actions.createFolder,
                              onUploadFile: _actions.uploadToFolder,
                              rows: rows,
                            ),
                            BhpanViewTab.search => BhpanSearchSection(
                              controller: _controller,
                              rows: rows,
                            ),
                            BhpanViewTab.share => BhpanShareSection(
                              controller: _controller,
                              canSaveToPersonal: !_isBlockedByWebVpn,
                              canUpload: canPickLocal || isDemo,
                              rows: rows,
                              onSaveShareRoot: (root) => _actions
                                  .pickFolderAndCopy(root, fromShare: true),
                              onUploadToShare: () {
                                final target =
                                    _controller.currentShareFolder ??
                                    (_controller.activeShare == null
                                        ? null
                                        : BhpanBreadcrumb(
                                            id: _controller
                                                .activeShare!
                                                .root
                                                .id,
                                            name:
                                                _controller.activeShare!.title,
                                            scope: BhpanScope.receivedShare,
                                          ));
                                if (target != null) {
                                  _actions.uploadToFolder(
                                    targetFolderId: target.id,
                                    targetScope: BhpanScope.receivedShare,
                                  );
                                }
                              },
                            ),
                          },
                        ),
                      ),
                    ),
                  if (rows.useSliver) rows.sliver(context),
                  SliverList.list(
                    children: [
                      if (officialUrl.isNotEmpty)
                        AppleSection(
                          header: const Text('官方入口'),
                          children: [
                            AppleListTile(
                              key: const Key('bhpan-official-link'),
                              leading: const GinkgoIconTile(
                                icon: CupertinoIcons.globe,
                                size: GinkgoIconTokens.md,
                                iconSize: GinkgoIconTokens.glyphMd,
                                color: GinkgoColors.resourceBlue,
                              ),
                              title: const Text('打开北航云盘网页端'),
                              subtitle: const Text('前往官网 ↗ · 管理完整外链与回收站'),
                              trailing: Icon(
                                CupertinoIcons.arrow_up_right_square,
                                size: GinkgoIconTokens.glyphMd,
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                              ),
                              onTap: _openOfficialPortal,
                            ),
                          ],
                        ),
                      const SizedBox(
                        height: GinkgoSpacing.bottomScrollClearance,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
