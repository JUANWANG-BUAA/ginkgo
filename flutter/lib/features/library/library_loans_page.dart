import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/library_loans.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'library_controls.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

/// Private records live in session memory only (never written to disk) and are
/// cleared on sign-out, account/gateway switch, or explicit cache clear.
class LibraryLoansPage extends StatefulWidget {
  const LibraryLoansPage({super.key, this.gateway, this.officialGateway});
  final LibraryLoansGateway? gateway;

  /// The official portal entry is an independent capability; a service may
  /// offer the private read without offering the public link.
  final LibraryLoansOfficialGateway? officialGateway;
  @override
  State<LibraryLoansPage> createState() => _LibraryLoansPageState();
}

class _LibraryLoansPageState extends State<LibraryLoansPage> {
  LibraryLoanPage? _data;
  ({int page, FailureCode code})? _failure;
  bool _busy = false;
  int _generation = 0;

  void _resetForGateway() {
    _generation++;
    final gateway = widget.gateway;
    _data = gateway == null
        ? null
        : SessionMemoryCache.shared.readLibraryLoans(gateway, 1);
    _failure = null;
    _busy = false;
  }

  @override
  void initState() {
    super.initState();
    _resetForGateway();
    if (widget.gateway != null && _data == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _data == null && !_busy) unawaited(_read(1));
      });
    }
  }

  @override
  void didUpdateWidget(LibraryLoansPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway)) {
      _resetForGateway();
      if (widget.gateway != null && _data == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _data == null && !_busy) unawaited(_read(1));
        });
      }
    }
  }

  Future<void> _read(int page) async {
    final gateway = widget.gateway;
    if (_busy || gateway == null) return;
    final cacheGeneration = SessionMemoryCache.shared.generation;
    final generation = _generation;
    setState(() {
      _busy = true;
      _failure = null;
    });
    LibraryLoansRead result;
    try {
      result = await gateway.libraryLoans(page: page);
    } catch (_) {
      result = const LibraryLoansRead(failure: FailureCode.serviceUnavailable);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      if (cacheGeneration != SessionMemoryCache.shared.generation) return;
      final code =
          result.failure ??
          (result.data == null ? FailureCode.changedResponse : null);
      if (code == null) {
        final loaded = result.data!;
        _data = loaded;
        // Only page one is reused on re-entry. Other pages stay in _data
        // while visible and are fetched on demand, as before.
        if (loaded.page == 1) {
          SessionMemoryCache.shared.writeLibraryLoans(gateway, 1, loaded);
        }
      } else {
        _failure = (page: page, code: code);
        if (code == FailureCode.sessionExpired ||
            code == FailureCode.moduleAuthRequired) {
          _data = null;
          SessionMemoryCache.shared.clearLibraryLoans(gateway);
        }
      }
    });
  }

  Future<void> _openOfficial() async {
    final gateway = widget.officialGateway;
    if (gateway == null) return;
    final generation = _generation;
    try {
      if (await openSchoolLink(context, gateway.libraryLoansPortalUrl())) return;
    } catch (_) {
      // The portal address itself may be unavailable.
    }
    if (mounted && generation == _generation &&
        identical(gateway, widget.officialGateway)) {
      await showSchoolLinkError(context);
    }
  }

  String _error(FailureCode code) => switch (code) {
    FailureCode.sessionExpired || FailureCode.moduleAuthRequired =>
      '本次查询未能确认图书馆读者身份，请重试或前往图书馆官网查询。',
    FailureCode.redirectLimit =>
      '读者认证反复跳转，本次未能确认图书馆会话；可在官网单独核对借阅，官网登录状态不会同步到 App。',
    FailureCode.changedResponse => '借阅接口路径或数据结构发生变化，请通过官网核对。',
    FailureCode.accessPolicyDenied => '当前网络或读者权限不允许查询，请通过官网核对。',
    FailureCode.businessRejected => '图书馆未受理本次查询，请通过官网核对。',
    FailureCode.networkUnreachable => '未能连接借阅服务，请检查网络后重试。',
    _ => '借阅服务暂不可用，请稍后重试；不能据此判断接口不存在。',
  };
  @override
  Widget build(BuildContext context) {
    final data = _data;
    final failure = _failure;
    final retained = _busy || failure != null;
    final desktop = AppleDesign.desktop(context);
    // Keep refresh available after a successful read. The first read is
    // also offered in the empty state so it is discoverable in context.
    final trailing = widget.gateway == null || data == null || failure != null
        ? null
        : (desktop
              ? AppleToolbarButton(
                  key: const Key('library-loans-read'),
                  label: '刷新本人借阅',
                  busy: _busy,
                  onPressed: _busy ? null : () => _read(data.page),
                  child: _busy
                      ? const CupertinoActivityIndicator(radius: 9)
                      : const Icon(
                          CupertinoIcons.refresh,
                          semanticLabel: '刷新本人借阅',
                        ),
                )
              : CupertinoButton(
                  key: const Key('library-loans-read'),
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48),
                  onPressed: _busy ? null : () => _read(data.page),
                  child: _busy
                      ? const CupertinoActivityIndicator(radius: 9)
                      : const Icon(
                          CupertinoIcons.refresh,
                          semanticLabel: '刷新本人借阅',
                        ),
                ));
    final children = [
            AppleSection(
              header: const Text('当前借阅'),
              children: [
                if (widget.gateway == null)
                  const Padding(
                    padding: GinkgoSpacing.edgeInsetsCard,
                    child: Text('当前服务未提供本人借阅读取能力。'),
                  )
                else if (_busy)
                  const GinkgoLoadingView(
                    label: '正在读取借阅记录…',
                    compact: true,
                  ),
                if (widget.gateway != null &&
                    data == null &&
                    failure == null &&
                    !_busy) ...[
                  const AppleEmptyState(
                    title: '尚未读取借阅记录',
                    description: '点击下方按钮读取当前账号记录。',
                    icon: CupertinoIcons.book,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: GinkgoSpacing.base,
                      right: GinkgoSpacing.base,
                      bottom: GinkgoSpacing.md,
                    ),
                    child: GinkgoActionButton(
                      buttonKey: const Key('library-loans-first-read'),
                      label: '读取借阅记录',
                      icon: CupertinoIcons.book_fill,
                      variant: GinkgoButtonVariant.primary,
                      compact: false,
                      expanded: true,
                      onPressed: () => _read(1),
                    ),
                  ),
                ],
                if (widget.officialGateway != null)
                  Center(
                    child: GinkgoActionButton(
                      label: '打开图书馆官网',
                      icon: CupertinoIcons.arrow_up_right_square,
                      variant: GinkgoButtonVariant.ghost,
                      onPressed: _openOfficial,
                    ),
                  ),
                if (failure != null)
                  AppleEmptyState(
                    title: '第 ${failure.page} 页借阅读取失败',
                    description: '${_error(failure.code)}\n诊断代码：${failure.code.name}',
                    error: true,
                    action: '重试第 ${failure.page} 页',
                    onAction: () => _read(failure.page),
                  ),
                if (data != null) ...[
                  if (retained)
                    Padding(
                      padding: GinkgoSpacing.edgeInsetsCard,
                      child: Text('以下为第 ${data.page} 页上次读取的结果，未确认是否最新。'),
                    ),
                  SummaryStrip(
                    items: [
                      SummaryItem(
                        '本页记录',
                        '${data.items.length} 条',
                        icon: CupertinoIcons.bookmark,
                      ),
                      SummaryItem(
                        '学校总数',
                        '${data.total} 条',
                        icon: CupertinoIcons.list_bullet,
                      ),
                      SummaryItem(
                        '显示页',
                        '第 ${data.page} 页',
                        icon: CupertinoIcons.doc_text,
                      ),
                    ],
                  ),
                  if (data.items.isEmpty)
                    Padding(
                      padding: GinkgoSpacing.edgeInsetsCard,
                      child: Text(
                        retained
                            ? '上次读取时本页没有借阅记录。'
                            : data.total == 0
                                ? '暂无当前借阅（本次查询已确认）'
                                : '本页没有借阅记录。',
                      ),
                    ),
                  for (final loan in data.items)
                    AppleListTile(
                      title: Text(loan.title ?? '题名未提供'),
                      subtitle: Text(
                        [
                          if (loan.author != null) loan.author!,
                          if (loan.callNumber != null) '索书号：${loan.callNumber}',
                          '借出：${loan.borrowedAt ?? '未知'}',
                          '应还：${loan.dueAt ?? '未知'}',
                        ].join('\n'),
                      ),
                    ),
                  if (data.page > 1 || data.hasMore)
                    LibraryPageButtons(
                      canGoPrevious: !_busy && data.page > 1,
                      canGoNext: !_busy && data.hasMore && data.page < 100,
                      spread: false,
                      onPrevious: () => _read(data.page - 1),
                      onNext: () => _read(data.page + 1),
                    ),
                  if (data.hasMore && data.page >= 100)
                    const Padding(
                      padding: GinkgoSpacing.edgeInsetsCard,
                      child: Text('已达本机查询页数上限，请到官网查看其余记录。'),
                    ),
                ],
              ],
            ),
    ];

    if (desktop) {
      return CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
          context,
        ),
        child: CustomScrollView(
          slivers: [
            ApplePageHeader(
              largeTitle: const Text('本人借阅'),
              section: '空间资源',
              subtitle: '当前借阅图书与归还期限',
              icon: CupertinoIcons.bookmark,
              trailing: trailing,
            ),
            SliverList.list(children: children),
          ],
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('本人借阅'),
        trailing: trailing,
      ),
      child: SafeArea(child: ListView(children: children)),
    );
  }
}
