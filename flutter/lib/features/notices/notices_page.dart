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
    feed = NoticeFeed(widget.service, widget.departments)
      ..addListener(_changed);
    feed.load();
  }

  void _changed() {
    if (mounted) setState(() {});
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
              constraints: const BoxConstraints(minHeight: 48),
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

  bool _sameNotice(Notice a, Notice b) =>
      a.url == b.url && a.title == b.title && a.publishedAt == b.publishedAt;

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
    final items = feed.items
        .where(
          (item) =>
              (_board == null || item.board == _board) &&
              (!_focus || item.highlighted) &&
              (query.isEmpty ||
                  item.title.toLowerCase().contains(query) ||
                  item.summary.toLowerCase().contains(query)),
        )
        .toList();
    final multi = widget.departments != null;
    final firstFailure = failed.isEmpty ? null : feed.sections[failed.first];
    final filtered = query.isNotEmpty || _board != null || _focus;
    final activeNotice = splitDesktop && _selectedNotice != null
        ? items.where((item) => _sameNotice(item, _selectedNotice!)).firstOrNull
        : null;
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
            if (firstFailure != null)
              AppleStatusSection(
                title: multi
                    ? '${failed.map((b) => b.label).join("、")}未能更新'
                    : firstFailure.error!,
                description: multi
                    ? (failed.any((b) => feed.sections[b]!.value != null)
                          ? '正在显示上次结果。'
                          : hasSnapshot
                          ? '其余来源可独立查看。'
                          : '请检查网络后重试。')
                    : failureAdvice(
                        hasStaleValue: feed.hasSnapshot,
                        failure: firstFailure.failure,
                      ),
                onAction: () => feed.load(force: true, only: failed),
                error: true,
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
                        : filtered
                        ? '筛选结果'
                        : '最新通知',
                    '${items.length} 条',
                    icon: CupertinoIcons.news_solid,
                  ),
                ],
              ),
            if (items.isNotEmpty)
              AppleSection(
                compactHeader: true,
                animateSize: false,
                children: [
                  for (var i = 0; i < items.length; i++)
                    ColoredBox(
                      color:
                          activeNotice != null &&
                              _sameNotice(items[i], activeNotice)
                          ? CupertinoTheme.of(context).primaryColor
                                .withValues(alpha: 0.10)
                          : CupertinoColors.systemBackground
                                .resolveFrom(context)
                                .withValues(alpha: 0),
                      child: AppleListTile(
                        key: ValueKey('notice-item-$i'),
                        leading: DateTile(items[i].publishedAt),
                        leadingSize: 48,
                        title: Text(items[i].title),
                        subtitle: Text(
                          [
                            items[i].board.label,
                            items[i].publishedAt,
                            if (items[i].highlighted) '重点',
                            if (failed.contains(items[i].board)) '旧数据',
                          ].join(' · '),
                        ),
                        trailing: const Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                        ),
                        onTap: splitDesktop
                            ? () => setState(() => _selectedNotice = items[i])
                            : () => Navigator.of(context).push(
                                CupertinoPageRoute<void>(
                                  builder: (_) =>
                                      _NoticeDetail(notice: items[i]),
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
          ],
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
                    key: ValueKey('${activeNotice.url}|${activeNotice.title}'),
                    notice: activeNotice,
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
  const _NoticeDetail({required this.notice});
  final Notice notice;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(
      middle: Text('通知详情'),
      previousPageTitle: '校园通知',
    ),
    child: SafeArea(child: _NoticeDetailBody(notice: notice)),
  );
}

class _NoticeDetailBody extends StatefulWidget {
  const _NoticeDetailBody({
    super.key,
    required this.notice,
    this.embedded = false,
    this.onClose,
  });

  final Notice notice;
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
          description:
              '${widget.notice.board.label} · ${widget.notice.publishedAt}',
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
