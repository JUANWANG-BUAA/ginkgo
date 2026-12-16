import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/library_stats.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/resource_meter.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

/// Public counts are a snapshot, not a promise that a resource is bookable.
class LibraryStatsPage extends StatefulWidget {
  const LibraryStatsPage({super.key, required this.service});
  final LibrarySeatingGateway service;
  @override
  State<LibraryStatsPage> createState() => _LibraryStatsPageState();
}

class _LibraryStatsSnapshot {
  const _LibraryStatsSnapshot(this.campuses, this.updatedAt, this.fromCache);
  final List<LibraryCampusStats> campuses;
  final String? updatedAt;
  final bool fromCache;
}

class _LibraryStatsPageState extends State<LibraryStatsPage> {
  late final RefreshSection<_LibraryStatsSnapshot> section;
  int _selectedCampus = 0;

  List<LibraryCampusStats>? get campuses => section.value?.campuses;
  String? get updatedAt => section.value?.updatedAt;
  String? get error => section.error;
  bool get busy => section.loading;
  bool get fromCache => section.value?.fromCache ?? false;

  @override
  void initState() {
    super.initState();
    section = RefreshSection<_LibraryStatsSnapshot>()
      ..addListener(() {
        if (mounted) setState(() {});
      });
    load();
  }

  @override
  void didUpdateWidget(LibraryStatsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _selectedCampus = 0;
      section
        ..invalidate()
        ..value = null
        ..error = null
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
        final result = await service.libraryStats(forceRefresh: force);
        var next = section.value;
        final snapshot = result.data;
        if (snapshot != null) {
          final instant = snapshot.fetchedAt == null
              ? null
              : DateTime.tryParse(snapshot.fetchedAt!);
          final local = instant == null ? null : todaySchoolNow(instant);
          final formatted = local == null
              ? null
              : '${local.month}月${local.day}日 '
                    '${local.hour.toString().padLeft(2, '0')}:'
                    '${local.minute.toString().padLeft(2, '0')}（北京时间）';
          next = _LibraryStatsSnapshot(
            snapshot.campuses,
            formatted,
            snapshot.fromCache,
          );
        }
        return SectionResult(
          value: next,
          error: result.failure != null
              ? failureMessage(result.failure)
              : next == null
              ? '官网数据暂未读取到'
              : null,
        );
      },
      fallbackError: failureMessage(null),
      force: force,
    );
  }

  static const EdgeInsets _switcherPadding = EdgeInsets.only(
    left: GinkgoSpacing.pageInset,
    top: GinkgoSpacing.sm,
    right: GinkgoSpacing.pageInset,
  );
  static const EdgeInsets _notePadding = EdgeInsets.only(
    left: GinkgoSpacing.base,
    top: GinkgoSpacing.md,
    right: GinkgoSpacing.base,
    bottom: GinkgoSpacing.xs,
  );

  Widget? _buildTrailing(bool desktop) => SensitiveBalanceToolbar(
    desktop: desktop,
    busy: busy,
    refreshKey: const Key('library-stats-refresh'),
    refreshLabel: '刷新公共统计',
    onRefresh: () => load(force: true),
  );

  @override
  Widget build(BuildContext context) {
    final items = campuses;
    final desktop = AppleDesign.desktop(context);
    final freshnessText = widget.service.isDemo
        ? '离线演示'
        : updatedAt == null
        ? '图书馆实时统计'
        : '更新于 $updatedAt${fromCache ? ' · 缓存' : ''}';

    final showSwitcher = !desktop && items != null && items.length > 1;
    final safeIdx = items == null || items.isEmpty
        ? 0
        : _selectedCampus.clamp(0, items.length - 1);

    final children = <Widget>[
      DataFreshnessHeader(text: freshnessText),
      if (error != null && items == null)
        AppleStatusSection(
          title: error!,
          description: '公开信息无需预约登录，请稍后重试。',
          error: true,
          action: '重试',
          onAction: busy ? null : () => load(force: true),
        )
      else if (error != null && items != null)
        InlineStatusBanner(
          message: '$error，刷新未成功，保留上次人数与实际更新时间。',
          onRetry: busy ? null : () => load(force: true),
        ),
      if (items == null && busy)
        const AppleSection(
          children: [GinkgoLoadingView(label: '正在读取在馆数据…')],
        ),
      if (showSwitcher)
        Padding(
          padding: _switcherPadding,
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<int>(
              key: const Key('library-stats-campus-switcher'),
              groupValue: safeIdx,
              children: {
                for (var i = 0; i < items.length; i++)
                  i: Text(
                    items[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              },
              onValueChanged: (value) {
                if (value != null) setState(() => _selectedCampus = value);
              },
            ),
          ),
        ),
      if (items != null && items.isNotEmpty) ...[
        if (desktop)
          for (final campus in items) ..._campusBlocks(context, campus, true)
        else
          ..._campusBlocks(context, items[safeIdx], false),
        const DataFreshnessFooter(text: '公开数据为实时快照参考，实际可预约状态以预约页为准。'),
      ],
      const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
    ];

    return AdaptiveGroupedPageScaffold(
      title: '在馆与空间',
      section: '空间资源',
      subtitle: '学院路 · 沙河在馆人数与空间余量',
      icon: CupertinoIcons.person_2_fill,
      scrollKey: const Key('library-stats-scroll'),
      trailingBuilder: _buildTrailing,
      onRefresh: () => load(force: true),
      children: children,
    );
  }

  List<Widget> _campusBlocks(
    BuildContext context,
    LibraryCampusStats campus,
    bool showCampusTitle,
  ) {
    final rooms = List.of(campus.readingRooms)
      ..sort((a, b) => b.people.compareTo(a.people));
    final maxRoomPeople = rooms.fold<int>(
      1,
      (prev, r) => r.people > prev ? r.people : prev,
    );
    final roomLabelWidth = rooms.isEmpty
        ? null
        : measureDistributionColumnWidth(
            context,
            rooms.map((r) => r.name),
            fontWeight: FontWeight.w500,
            extraWidth: GinkgoSpacing.xs,
          );
    final roomTrailingWidth = rooms.isEmpty
        ? 0.0
        : measureDistributionColumnWidth(
            context,
            rooms.map((r) => '${r.people} 人'),
            extraWidth: GinkgoSpacing.xs,
          );

    return [
      if (showCampusTitle)
        Padding(
          padding: const EdgeInsets.only(
            left: GinkgoSpacing.xxl,
            top: GinkgoSpacing.lg,
            right: GinkgoSpacing.xxl,
          ),
          child: Semantics(
            header: true,
            child: Text(
              campus.name,
              style: GinkgoTypography.headline.copyWith(
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
        ),
      MetricHeroCard(
        key: Key('library-stats-${campus.id}'),
        eyebrow: '实时在馆人数',
        primaryValue: '${campus.people}',
        primaryUnit: '人',
        semanticLabel: '${campus.name}，实时在馆人数 ${campus.people} 人',
      ),
      if (rooms.isNotEmpty)
        AppleSection(
          header: const Text('部分公开区域人数'),
          children: [
            Padding(
              padding: _notePadding,
              child: Text(
                '仅统计官网公开的部分特色空间 · 柱长按峰值（$maxRoomPeople 人）对比',
                style: GinkgoTypography.caption.copyWith(
                  color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                ),
              ),
            ),
            for (final room in rooms)
              CompactDistributionBar(
                label: room.name,
                fillColor: GinkgoColors.resourceBlue.resolveFrom(context),
                fixedLabelWidth: roomLabelWidth,
                fixedTrailingWidth: roomTrailingWidth,
                fraction: (room.people / maxRoomPeople).clamp(0.0, 1.0),
                trailing: '${room.people} 人',
              ),
          ],
        ),
      AppleSection(
        header: const Text('空间余量'),
        children: [
          _metric('预约座位', '座', campus.seats),
          _metric('研讨间', '间', campus.studyRooms),
          _metric('寄存柜', '个', campus.lockers),
        ],
      ),
    ];
  }

  Widget _metric(String name, String unit, CountPair? pair) => ResourceMeter(
    label: name,
    unit: unit,
    available: pair?.available,
    total: pair?.total,
  );
}
