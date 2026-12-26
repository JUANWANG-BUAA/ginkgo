import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/widgets/date_tile.dart';
import 'package:ginkgo_mirror/widgets/filter_choices.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/notice_feed.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key, required this.service, this.departments});
  final DepartmentNoticesGateway? departments;
  final NoticeGateway service;
  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  late NoticeFeed feed;
  // Reuse the merged publication order across local searches and selections.
  List<Notice>? _ordered;
  Notice? _selectedNotice;
  NoticeBoard? _board;
  bool _focus = false;
  final _search = TextEditingController();
  Future<void> _refresh() {
    final selected = _board;
    return feed.load(force: true, only: selected == null ? null : [selected]);
  }

  void _clearFilters() {
    FocusScope.of(context).unfocus();
    _search.clear();
    setState(() {
      _board = null;
      _focus = false;
      _selectedNotice = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _ordered = null;
    feed = NoticeFeed(widget.service, widget.departments)
      ..addListener(_changed);
    feed.load();
  }

  void _changed() {
    if (mounted) setState(() => _ordered = null);
  }

  @override
  void didUpdateWidget(NoticesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.service != oldWidget.service ||
        widget.departments != oldWidget.departments) {
      feed.dispose();
      _selectedNotice = null;
      _board = null;
      _focus = false;
      _search.clear();
      _start();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    feed.dispose();
    super.dispose();
  }

  Widget _filters() => Padding(
    padding: GinkgoSpacing.edgeInsetsPage,
    child: Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: GinkgoSpacing.touchTarget,
          ),
          child: CupertinoSearchTextField(
            controller: _search,
            placeholder: '搜索标题或摘要',
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: GinkgoSpacing.xs),
        FilterChoices<NoticeBoard?>(
          values: [null, ...feed.sections.keys],
          selected: _board,
          label: (board) => board?.label ?? '全部',
          itemKey: (board) => ValueKey('notice-filter-${board?.name ?? "all"}'),
          onChanged: (board) {
            FocusScope.of(context).unfocus();
            setState(() {
              _board = board;
              _selectedNotice = null;
            });
          },
        ),
        MergeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _focus = !_focus),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: GinkgoSpacing.touchTarget,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('只看重点通知'),
                        Text(
                          '按标题关键词筛选',
                          style: GinkgoTypography.footnote.copyWith(
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoSwitch(
                    key: const Key('notice-focus'),
                    value: _focus,
                    onChanged: (value) => setState(() => _focus = value),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  // A repost may share the same date, URL and title but a different summary.
  Key _noticeKey(Notice item) =>
      ValueKey((item.board, item.url, item.publishedAt, item.title));

  Widget _rows({
    required List<Notice> items,
    required List<NoticeBoard> failed,
    required Notice? active,
    required bool splitDesktop,
  }) {
    final radius = Radius.circular(GinkgoSurfaceTokens.cardRadius(context));
    final top = GinkgoLayout.isDesktopPlatform(context)
        ? GinkgoSpacing.edgeInsetsDesktopSectionStart.top
        : GinkgoSpacing.sm;
    return SliverPadding(
      padding: GinkgoSpacing.edgeInsetsPage.copyWith(top: top),
      sliver: DecoratedSliver(
        decoration: GinkgoSurfaceTokens.cardDecoration(
          context,
          elevated: !AppleDesign.desktop(context),
        ),
        sliver: SliverList.separated(
          itemCount: items.length,
          addAutomaticKeepAlives: false,
          separatorBuilder: (context, _) => Padding(
            padding: GinkgoSpacing.edgeInsetsPage,
            child: Container(
              height: GinkgoSpacing.hairline,
              color: GinkgoSurfaceTokens.dividerColor(context),
            ),
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            final stale = failed.contains(item.board);
            final tile = AppleListTile(
              key: ValueKey('notice-item-$index'),
              leading: DateTile(item.publishedAt),
              leadingSize: GinkgoSpacing.touchTarget,
              title: Text(item.title),
              subtitle: Text(
                [
                  item.board.label,
                  item.publishedAt,
                  if (item.highlighted) '重点',
                  if (stale) '旧数据',
                ].join(' · '),
              ),
              trailing: const Icon(
                CupertinoIcons.chevron_right,
                size: GinkgoIconTokens.chevron,
              ),
              onTap: splitDesktop
                  ? () => setState(() => _selectedNotice = item)
                  : () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) =>
                            _NoticeDetail(notice: item, stale: stale),
                      ),
                    ),
            );
            return ClipRSuperellipse(
              key: _noticeKey(item),
              borderRadius: BorderRadius.vertical(
                top: index == 0 ? radius : Radius.zero,
                bottom: index == items.length - 1 ? radius : Radius.zero,
              ),
              child: identical(active, item)
                  ? ColoredBox(
                      color: CupertinoTheme.of(context).primaryColor
                          .withValues(alpha: 0.10),
                      child: tile,
                    )
                  : tile,
            );
          },
        ),
      ),
    );
  }

  Widget _readFailure(
    List<NoticeBoard> failed, {
    required bool hasSnapshot,
    required bool showingStale,
    required bool offerReset,
  }) {
    final first = feed.sections[failed.first]!;
    final multi = widget.departments != null;
    final title = multi
        ? '${failed.map((board) => board.label).join("、")}未能更新'
        : first.error!;
    void retry() => feed.load(force: true, only: failed);
    final advice = failureAdvice(
      hasStaleValue: showingStale,
      failure: first.failure,
    );
    if (!multi || (!hasSnapshot && !offerReset)) {
      return AppleStatusSection(
        title: title,
        description: advice,
        onAction: retry,
        error: true,
      );
    }

    // Keep both actions within reach when the keyboard narrows the viewport.
    return AppleSection(
      compactHeader: true,
      children: [
        SectionFeedback(
          loading: false,
          label: '正在更新',
          error: title,
          hasData: showingStale,
          onRetry: retry,
        ),
        if (offerReset)
          Padding(
            padding: GinkgoSpacing.edgeInsetsFocusRow,
            child: Wrap(
              spacing: GinkgoSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  hasSnapshot ? '已读取的通知中没有匹配项' : advice,
                  style: GinkgoTypography.footnote.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
                GinkgoActionButton(label: '清除筛选', onPressed: _clearFilters),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final splitDesktop = DesktopContentScope.canSplit(context);
    final query = _search.text.trim().toLowerCase();
    final selected = feed.sections[_board];
    final busy = selected?.loading ?? feed.busy;
    final failed = feed.failed
        .where((board) => _board == null || board == _board)
        .toList();
    final hasSnapshot = selected == null
        ? feed.hasSnapshot
        : selected.value != null;
    final multi = widget.departments != null;
    final filtered = query.isNotEmpty || _board != null || _focus;
    final ordered = _ordered ??= feed.items;
    final items = filtered
        ? ordered
              .where(
                (item) =>
                    (_board == null || item.board == _board) &&
                    (!_focus || item.highlighted) &&
                    (query.isEmpty ||
                        item.title.toLowerCase().contains(query) ||
                        item.summary.toLowerCase().contains(query)),
              )
              .toList()
        : ordered;
    final activeKey = splitDesktop && _selectedNotice != null
        ? _noticeKey(_selectedNotice!)
        : null;
    final activeNotice = activeKey == null
        ? null
        : items.where((item) => _noticeKey(item) == activeKey).firstOrNull;
    final master = CustomScrollView(
      key: const Key('notices-scroll'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        AppleRefreshPageHeader(
          title: '校园通知',
          section: '校园',
          subtitle: multi ? '按发布日期排列 · 重点由标题关键词筛选' : '查看通知与校内资讯',
          icon: CupertinoIcons.news_solid,
          refreshLabel: '刷新校园通知',
          busy: busy,
          onRefresh: _refresh,
        ),
        CupertinoSliverRefreshControl(onRefresh: _refresh),
        SliverList.list(
          children: [
            if (multi) _filters(),
            if (failed.isNotEmpty)
              _readFailure(
                failed,
                hasSnapshot: hasSnapshot,
                showingStale: items.any((item) => failed.contains(item.board)),
                offerReset: filtered && !busy && items.isEmpty,
              ),
            if (busy && items.isEmpty)
              AppleSection(
                children: [
                  GinkgoLoadingView(label: '正在读取${_board?.label ?? "校园"}通知…'),
                ],
              ),
            if (hasSnapshot && items.isEmpty && !busy && failed.isEmpty)
              AppleStatusSection(
                title: query.isNotEmpty || _focus
                    ? '没有符合条件的通知'
                    : '暂无${_board?.label ?? "校园"}通知',
                description: filtered ? '可清除筛选，查看全部来源。' : '可下拉刷新或稍后再看。',
                action: filtered ? '清除筛选' : null,
                onAction: filtered ? _clearFilters : null,
              ),
            if (items.isNotEmpty)
              SummaryStrip(
                items: [
                  SummaryItem(
                    busy
                        ? '正在更新'
                        : failed.isNotEmpty
                        ? '可查看的通知'
                        : filtered
                        ? '筛选结果'
                        : '最新通知',
                    '${items.length} 条',
                    icon: CupertinoIcons.news_solid,
                  ),
                ],
              ),
          ],
        ),
        if (items.isNotEmpty)
          _rows(
            items: items,
            failed: failed,
            active: activeNotice,
            splitDesktop: splitDesktop,
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
        ),
      ],
    );
    final child = splitDesktop
        ? DesktopSplitPane(
            onEscape: activeNotice != null
                ? () => setState(() => _selectedNotice = null)
                : null,
            master: master,
            detail: activeNotice != null
                ? _NoticeDetailBody(
                    key: activeKey,
                    notice: activeNotice,
                    stale: failed.contains(activeNotice.board),
                    embedded: true,
                    onClose: () => setState(() => _selectedNotice = null),
                  )
                : const DesktopDetailEmptyState(
                    icon: CupertinoIcons.news,
                    title: '选择一条校园通知',
                    description: '点击左侧通知查看完整摘要或跳转原文。',
                  ),
          )
        : master;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(child: child),
    );
  }
}

class _NoticeDetail extends StatelessWidget {
  const _NoticeDetail({required this.notice, required this.stale});
  final Notice notice;
  final bool stale;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(
      middle: Text('通知详情'),
      previousPageTitle: '校园通知',
    ),
    child: SafeArea(
      child: _NoticeDetailBody(notice: notice, stale: stale),
    ),
  );
}

class _NoticeDetailBody extends StatefulWidget {
  const _NoticeDetailBody({
    super.key,
    required this.notice,
    required this.stale,
    this.embedded = false,
    this.onClose,
  });

  final Notice notice;
  final bool stale;
  final bool embedded;
  final VoidCallback? onClose;

  @override
  State<_NoticeDetailBody> createState() => _NoticeDetailBodyState();
}

class _NoticeDetailBodyState extends State<_NoticeDetailBody> {
  String? error;
  Future<void> open() async {
    if (!await openSchoolLink(context, widget.notice.url) && mounted) {
      setState(() => error = schoolLinkError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: const EdgeInsets.all(GinkgoSpacing.xl),
      children: [
        FeatureIntro(
          icon: CupertinoIcons.news_solid,
          title: widget.notice.title,
          description: [
            widget.notice.board.label,
            widget.notice.publishedAt,
            if (widget.stale) '旧数据',
          ].join(' · '),
          color: CupertinoColors.systemBlue,
          prominent: true,
        ),
        const SizedBox(height: GinkgoSpacing.xl),
        Text(
          widget.notice.summary.isEmpty
              ? '列表未提供摘要，请查看官网原文。'
              : widget.notice.summary,
        ),
        const SizedBox(height: GinkgoSpacing.xl),
        if (widget.notice.url.isNotEmpty)
          GinkgoActionButton(
            label: '在浏览器查看原文',
            icon: CupertinoIcons.arrow_up_right_square,
            variant: GinkgoButtonVariant.primary,
            compact: false,
            expanded: true,
            onPressed: open,
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: GinkgoSpacing.base),
            child: Text(error!),
          ),
      ],
    );
    if (!widget.embedded) return list;
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: Column(
        children: [
          Padding(
            padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '通知详情',
                    style: GinkgoTypography.headline.copyWith(
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                if (widget.onClose != null)
                  AppleToolbarButton(
                    key: const Key('notice-detail-close'),
                    label: '关闭详情',
                    onPressed: widget.onClose,
                    child: const Icon(CupertinoIcons.xmark),
                  ),
              ],
            ),
          ),
          Container(
            height: GinkgoSpacing.hairline,
            color: GinkgoSurfaceTokens.dividerColor(context),
          ),
          Expanded(child: list),
        ],
      ),
    );
  }
}
