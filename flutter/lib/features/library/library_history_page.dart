import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/contracts.dart'
    show LibraryHistoryResponse;

import 'library_controls.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

/// member/seat is a read-only POST. Page failures never advance the cursor.
class LibraryHistoryPage extends StatefulWidget {
  const LibraryHistoryPage({super.key, required this.service});
  final LibrarySeatingGateway service;
  @override
  State<LibraryHistoryPage> createState() => _LibraryHistoryPageState();
}

class _LibraryHistoryPageState extends State<LibraryHistoryPage> {
  LibraryHistoryResponse? data;
  String? error;
  int requestedPage = 1;
  int serial = 0;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load(1);
  }

  @override
  void didUpdateWidget(LibraryHistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      serial++;
      data = null;
      error = null;
      busy = false;
      requestedPage = 1;
      load(1);
    }
  }

  Future<void> load(int page, {bool force = false}) async {
    final request = ++serial;
    setState(() {
      requestedPage = page;
      busy = true;
      error = null;
    });
    try {
      final result = await widget.service.libraryHistory(
        page,
        forceRefresh: force,
      );
      if (!mounted || request != serial) return;
      setState(() {
        busy = false;
        if (result.failure == null || result.stale) data = result;
        if (result.failure != null) error = failureMessage(result.failure);
      });
    } catch (_) {
      if (!mounted || request != serial) return;
      setState(() {
        busy = false;
        error = failureMessage(null);
      });
    }
  }

  String clock(String value) =>
      RegExp(r'^\d{2}:\d{2}').firstMatch(value)?.group(0) ?? value;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    child: SafeArea(
      child: CustomScrollView(
        key: const Key('library-history-scroll'),
        slivers: [
          AppleRefreshPageHeader(
            title: '预约记录',
            subtitle: '进行中及已结束记录 · 只读',
            icon: CupertinoIcons.clock_fill,
            refreshLabel: '刷新预约记录',
            busy: busy,
            onRefresh: () => load(requestedPage, force: true),
          ),
          CupertinoSliverRefreshControl(
            onRefresh: () => load(requestedPage, force: true),
          ),
          SliverList.list(
            children: [
              if (error != null)
                AppleStatusSection(
                  title: error!,
                  description: data == null
                      ? '请重试。'
                      : '保留上次读取的第 ${data!.page} 页；请求页码未覆盖旧结果。',
                  error: true,
                  action: '重试',
                  onAction: () => load(requestedPage, force: true),
                ),
              if (data == null && busy)
                const GinkgoLoadingView(label: '正在读取预约记录…'),
              if (data case final result?) ...[
                SummaryStrip(
                  items: [
                    SummaryItem(
                      '本页记录',
                      '${result.bookings.length} 条',
                      icon: CupertinoIcons.clock,
                    ),
                    SummaryItem(
                      '记录总数',
                      result.total == null ? '未提供' : '${result.total} 条',
                      icon: CupertinoIcons.list_bullet,
                    ),
                    SummaryItem(
                      '当前页',
                      '第 ${result.page} 页',
                      icon: CupertinoIcons.doc_text,
                    ),
                  ],
                  note: [
                    if (widget.service.isDemo) '离线演示',
                    if (result.fetchedAt != null)
                      '更新于 ${result.fetchedAt!.replaceFirst('T', ' ')}',
                    if (result.stale) '上次结果',
                  ].join(' · '),
                ),
                AppleContentTransition(
                  identity: result,
                  child: AppleSection(
                    children: [
                      if (result.bookings.isEmpty)
                        const AppleEmptyState(
                          title: '本页没有预约记录',
                          description: '学校返回空列表，可以返回上一页。',
                        ),
                      for (final booking in result.bookings)
                        AppleListTile(
                          key: Key('library-history-${booking.id}'),
                          minimumHeight: 92,
                          title: Text(
                            booking.title.isEmpty ? '图书馆座位' : booking.title,
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: GinkgoSpacing.small),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                    booking.day,
                                    if (booking.startTime.isNotEmpty)
                                      '${clock(booking.startTime)}–${clock(booking.endTime)}',
                                  ].where((s) => s.isNotEmpty).join(' · '),
                                ),
                                const SizedBox(height: GinkgoSpacing.xs),
                                Text(
                                  booking.statusName.isEmpty
                                      ? '状态未确认'
                                      : booking.statusName,
                                  style: TextStyle(
                                    color: CupertinoColors.secondaryLabel
                                        .resolveFrom(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: LibraryPageButtons(
                    canGoPrevious: !busy && result.page > 1,
                    canGoNext: !busy && result.hasNext,
                    previousKey: const Key('library-history-previous'),
                    nextKey: const Key('library-history-next'),
                    onPrevious: () => load(result.page - 1),
                    onNext: () => load(result.page + 1),
                  ),
                ),
              ],
              const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
            ],
          ),
        ],
      ),
    ),
  );
}
