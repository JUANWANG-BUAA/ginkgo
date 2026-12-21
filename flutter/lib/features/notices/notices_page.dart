import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/widgets/date_tile.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key, required this.service});
  final NoticeGateway service;
  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  late final RefreshSection<List<Notice>> section;
  Notice? _selectedNotice;
  List<Notice>? get notices => section.value;
  String? get error => section.error;
  bool get busy => section.loading;

  @override
  void initState() {
    super.initState();
    section = RefreshSection<List<Notice>>()
      ..addListener(() {
        if (mounted) setState(() {});
      });
    load();
  }

  @override
  void didUpdateWidget(NoticesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      section
        ..invalidate()
        ..value = null
        ..error = null
        ..failure = null
        ..loading = false;
      load();
    }
  }

  @override
  void dispose() {
    section.dispose();
    super.dispose();
  }

  Future<void> load({bool force = false}) {
    final service = widget.service;
    return section.refresh(
      () async {
        final result = await service.notices(forceRefresh: force);
        return SectionResult(
          value: result.data,
          error: result.failure == null ? null : failureMessage(result.failure),
          failure: result.failure,
        );
      },
      fallbackError: failureMessage(null),
      force: force,
    );
  }

  bool _sameNotice(Notice a, Notice b) =>
      a.url == b.url && a.title == b.title && a.publishedAt == b.publishedAt;

  @override
  Widget build(BuildContext context) {
    final splitDesktop = DesktopContentScope.canSplit(context);
    final items = notices;
    final activeNotice =
        splitDesktop && _selectedNotice != null && items != null
        ? items.where((item) => _sameNotice(item, _selectedNotice!)).firstOrNull
        : null;
    final master = CustomScrollView(
      key: const Key('notices-scroll'),
      slivers: [
        ApplePageHeader(
          largeTitle: const Text('校园通知'),
          section: '校园',
          subtitle: '查看通知与校内资讯',
          icon: CupertinoIcons.news_solid,
          border: null,
          trailing: AppleToolbarButton(
            label: '刷新校园通知',
            busy: busy,
            onPressed: busy ? null : () => load(force: true),
            child: busy
                ? const GinkgoActivity(size: 17)
                : const Icon(CupertinoIcons.refresh),
          ),
        ),
        CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
        SliverList.list(
          children: [
            if (error != null)
              AppleStatusSection(
                title: error!,
                description: failureAdvice(
                  hasStaleValue: notices != null,
                  failure: section.failure,
                ),
                onAction: () => load(force: true),
                error: true,
              ),
            if (notices == null && busy)
              const AppleSection(
                children: [GinkgoLoadingView(label: '正在读取校园通知…')],
              ),
            if (notices != null && notices!.isEmpty && !busy)
              const AppleStatusSection(
                title: '暂无校园通知',
                description: '学校通知列表当前为空；可下拉刷新或稍后再看。',
              ),
            if (notices != null && notices!.isNotEmpty)
              SummaryStrip(
                items: [
                  SummaryItem(
                    '本页通知',
                    '${notices!.length} 条',
                    icon: CupertinoIcons.news_solid,
                  ),
                ],
              ),
            if (notices != null && notices!.isNotEmpty)
              AppleSection(
                header: const FeatureSectionTitle(
                  '通知列表',
                  icon: CupertinoIcons.news,
                ),
                children: [
                  for (var i = 0; i < notices!.length; i++)
                    ColoredBox(
                      color:
                          activeNotice != null &&
                              _sameNotice(notices![i], activeNotice)
                          ? CupertinoTheme.of(
                              context,
                            ).primaryColor.withValues(alpha: 0.10)
                          : CupertinoColors.systemBackground
                                .resolveFrom(context)
                                .withValues(alpha: 0),
                      child: AppleListTile(
                        key: ValueKey('notice-item-$i'),
                        leading: DateTile(notices![i].publishedAt),
                        leadingSize: 48,
                        title: Text(notices![i].title),
                        subtitle: Text(notices![i].publishedAt),
                        trailing: const Icon(
                          CupertinoIcons.chevron_right,
                          size: 16,
                        ),
                        onTap: splitDesktop
                            ? () => setState(
                                () => _selectedNotice = notices![i],
                              )
                            : () => Navigator.of(context).push(
                                CupertinoPageRoute<void>(
                                  builder: (_) =>
                                      _NoticeDetail(notice: notices![i]),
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
                    key: ValueKey(
                      '${activeNotice.url}|${activeNotice.title}',
                    ),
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
          description: widget.notice.publishedAt,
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
