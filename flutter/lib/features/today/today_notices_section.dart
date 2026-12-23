import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/notice_feed.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'today_action_row.dart';
import 'today_presentation.dart';

/// Public notices never block the dashboard or schedule personal alerts.
class TodayNoticesSection extends StatefulWidget {
  const TodayNoticesSection({
    super.key,
    required this.news,
    required this.departments,
    required this.now,
    required this.refreshToken,
    required this.open,
  });
  final NoticeGateway news;
  final DepartmentNoticesGateway departments;
  final DateTime now;
  final int refreshToken;
  final VoidCallback open;
  @override
  State<TodayNoticesSection> createState() => _TodayNoticesSectionState();
}

class _TodayNoticesSectionState extends State<TodayNoticesSection> {
  late NoticeFeed feed;
  void _start() {
    feed = NoticeFeed(widget.news, widget.departments)..addListener(_changed);
    feed.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(TodayNoticesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.news != widget.news ||
        oldWidget.departments != widget.departments) {
      feed.dispose();
      _start();
    } else if (widget.refreshToken != oldWidget.refreshToken) {
      feed.load();
    }
  }

  @override
  void dispose() {
    feed.dispose();
    super.dispose();
  }

  Future<void> _open(Notice item) async {
    if (item.url.isEmpty) {
      widget.open();
      return;
    }
    if (!await openSchoolLink(context, item.url) && mounted) {
      await showSchoolLinkError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now;
    final today = DateTime.utc(now.year, now.month, now.day);
    final rows = feed.items
        .where((item) {
          final date = todayDate(item.publishedAt);
          return item.highlighted &&
              date != null &&
              !date.isAfter(today) &&
              today.difference(date).inDays < 30;
        })
        .take(2)
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return TodayVisualSection(
      header: TodaySectionHeader(
        title: '校园通知',
        icon: CupertinoIcons.news_solid,
        actionLabel: '全部',
        onAction: widget.open,
      ),
      footer: Text(
        feed.failed.isEmpty ? '近 30 天 · 按标题关键词筛选' : '部分来源未更新，打开全部通知可重试',
      ),
      children: [
        for (final (i, item) in rows.indexed) ...[
          if (i > 0) const TodayVisualDivider(),
          TodayActionRow(
            title: item.title,
            subtitle: [
              item.board.label,
              item.publishedAt,
              if (feed.failed.contains(item.board)) '旧数据',
            ].join(' · '),
            onTap: () => _open(item),
            trailing: const Icon(CupertinoIcons.arrow_up_right_square),
          ),
        ],
      ],
    );
  }
}
