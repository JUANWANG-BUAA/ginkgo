import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_list_slivers.dart';
import 'package:ginkgo_mirror/features/homework/homework_visuals.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/shared/homework_feed.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/query_cache_scope.dart';
import 'package:ginkgo_mirror/shared/school_clock_state.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/course_range_page.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

class HomeworkPage extends StatefulWidget {
  const HomeworkPage({
    super.key,
    required this.service,
    required this.fileActions,
    this.initialFilter = 0,
    this.now,
  });

  final AcademicGateway service;

  /// The platform actions bound by the composition root.
  final PlatformActions fileActions;
  final int initialFilter;
  final DateTime? now;

  @override
  State<HomeworkPage> createState() => _HomeworkPageState();
}

class _HomeworkPageState extends SchoolClockState<HomeworkPage> {
  late HomeworkFeed section;
  HomeworkResponse? get data => section.value;
  String? get error => data == null ? section.error : null;
  String? get notice => data != null && section.error != null
      ? '${section.error}，正在显示上次结果。'
      : null;
  bool get busy => section.loading;
  late int filter; // 0: 待提交, 1: 已提交, 2: 已截止, 3: 全部, 4: 待确认
  int activePending = 0, submitted = 0, overduePending = 0, unknown = 0;
  int overdue = 0;
  String search = '';
  int matchingCount = 0;
  List<HomeworkItem> _scoped = const [];
  final _expired = <String?, bool>{};
  DateTime? _nextDeadline;
  late DateTime _projectedAt;
  final searchController = TextEditingController();
  List<HomeworkItem> visible = [];
  bool includeTeaching = false;
  bool _olderOverdueExpanded = false;
  bool _allSubmittedExpanded = false;
  CourseVisibility? range;
  HomeworkItem? _selectedItem;

  static const double _refreshGlyphSize = 24.0;

  DateTime get _clock => widget.now ?? todaySchoolNow(DateTime.now());

  bool get _allPersonalSubmitted =>
      submitted > 0 && activePending + overduePending + unknown == 0;

  String _filterLabel(int value) => switch (value) {
    0 => data == null ? '待提交' : '待提交 $activePending',
    1 => data == null ? '已提交' : '已提交 $submitted',
    2 => data == null ? '已截止' : '已截止 $overduePending',
    4 => '待确认 $unknown',
    _ => '全部',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    range = CourseVisibilityScope.of(context);
    prepare();
  }

  void prepare([DateTime? time]) {
    final all = data?.items ?? <HomeworkItem>[];
    final personal = personalHomeworkItems(all, range);
    final clock = _projectedAt = time ?? _clock;
    _nextDeadline = null;
    activePending = submitted = overduePending = unknown = overdue = 0;
    _scoped = includeTeaching
        ? all
              .where(
                (item) =>
                    !(range?.hidden('spoc', item.courseId ?? item.id) ?? false),
              )
              .toList(growable: false)
        : personal;

    // Classify each distinct deadline once, not on every search keystroke.
    _expired.clear();
    for (final item in _scoped) {
      final due = item.dueAt;
      final isLate = _expired.putIfAbsent(
        due,
        () => isHomeworkOverdue(due, clock),
      );
      if (isLate || item.status != HomeworkStatus.pending) continue;
      final cutoff = homeworkCutoff(due);
      if (cutoff != null &&
          cutoff.isAfter(clock) &&
          (_nextDeadline == null || cutoff.isBefore(_nextDeadline!))) {
        _nextDeadline = cutoff;
      }
    }
    for (final item in personal) {
      final isLate = _expired[item.dueAt]!;
      if (isLate) overdue++;
      switch (item.status) {
        case HomeworkStatus.pending:
          if (isLate) {
            overduePending++;
          } else {
            activePending++;
          }
        case HomeworkStatus.submitted:
          submitted++;
        case HomeworkStatus.unknown:
          unknown++;
      }
    }
    _applyFilters();
  }

  void _applyFilters() {
    final query = search.trim().toLowerCase();
    matchingCount = 0;
    visible = [];
    for (final item in _scoped) {
      if (query.isNotEmpty &&
          !item.title.toLowerCase().contains(query) &&
          !item.courseName.toLowerCase().contains(query) &&
          !(item.teacherName?.toLowerCase().contains(query) ?? false)) {
        continue;
      }
      matchingCount++;
      final matchesFilter = switch (filter) {
        0 =>
          item.status == HomeworkStatus.pending &&
              _expired[item.dueAt] == false,
        1 => item.status == HomeworkStatus.submitted,
        2 => item.status == HomeworkStatus.pending && _expired[item.dueAt]!,
        4 => item.status == HomeworkStatus.unknown,
        _ => true,
      };
      if (matchesFilter) visible.add(item);
    }
    if (filter == 0) sortHomeworkByDue(visible);
  }

  void _homeworkChanged() {
    if (mounted) setState(prepare);
  }

  @override
  void initState() {
    super.initState();
    filter = widget.initialFilter;
    section = QueryCacheScope.homework(
      context,
      widget.service,
      _homeworkChanged,
    );
    load();
  }

  @override
  void didUpdateWidget(HomeworkPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      section.detach(_homeworkChanged);
      section = QueryCacheScope.homework(
        context,
        widget.service,
        _homeworkChanged,
      );
      _selectedItem = null;
      _olderOverdueExpanded = false;
      _allSubmittedExpanded = false;
      search = '';
      searchController.clear();
      filter = widget.initialFilter;
      includeTeaching = false;
      prepare();
      load();
    } else if (oldWidget.now != widget.now) {
      prepare();
    }
  }

  @override
  void dispose() {
    section.detach(_homeworkChanged);
    searchController.dispose();
    super.dispose();
  }

  Future<void> load({bool force = false}) =>
      section.load(context, force: force, markRead: true);

  void _openCourseRange(HomeworkResponse data) {
    if (range == null) return;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CourseRangePage(
          preferences: range!,
          system: 'spoc',
          courses: {
            for (final item in data.items)
              item.courseId ?? item.id: item.courseName,
          },
          courseRoles: {
            for (final item in data.items)
              if (homeworkCourseRoleLabel(item.courseRole) != null)
                item.courseId ?? item.id: homeworkCourseRoleLabel(
                  item.courseRole,
                )!,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clock = _clock;
    // Reclassify only on a crossed cutoff or a clock correction. A minute
    // tick otherwise leaves the cached status filters unchanged.
    if (clock.isBefore(_projectedAt) ||
        (_nextDeadline != null && !clock.isBefore(_nextDeadline!))) {
      prepare(clock);
    }
    watchSchoolClock(
      clock,
      deadline: _nextDeadline,
      enabled: _nextDeadline != null,
    );
    final splitDesktop = DesktopContentScope.canSplit(context);
    final items = data?.items;
    final activeSelected = _selectedItem != null && items != null
        ? items.where((i) => i.id == _selectedItem!.id).firstOrNull
        : null;
    final master = CustomScrollView(
      key: const Key('homework-scroll'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        ApplePageHeader(
          largeTitle: const Text('作业'),
          section: '学业',
          subtitle: '区分个人作业状态与助教课程',
          icon: CupertinoIcons.doc_text,
          border: null,
          trailing: AppleToolbarButton(
            label: '刷新作业',
            busy: busy,
            onPressed: busy ? null : () => load(force: true),
            child: busy
                ? const GinkgoActivity(size: 17)
                : const Icon(CupertinoIcons.refresh, size: _refreshGlyphSize),
          ),
        ),
        CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
        if (notice != null)
          SliverToBoxAdapter(
            child: InlineStatusBanner(
              message: notice!,
              isError: false,
              retryKey: const Key('homework-retry-stale'),
              onRetry: busy ? null : () => load(force: true),
            ),
          ),
        if (error != null)
          SliverToBoxAdapter(
            child: AppleEmptyState(
              title: error!,
              description: '',
              error: true,
              action: '重试',
              onAction: () => load(force: true),
            ),
          )
        else if (data == null)
          const SliverToBoxAdapter(child: GinkgoLoadingView(label: '正在读取作业…'))
        else
          ..._content(
            data!,
            clock: clock,
            selectedId: splitDesktop ? activeSelected?.id : null,
            onSelectItem: splitDesktop
                ? (item) => setState(() => _selectedItem = item)
                : null,
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
        ),
      ],
    );
    final child = splitDesktop
        ? DesktopSplitPane(
            onEscape: activeSelected != null
                ? () => setState(() => _selectedItem = null)
                : null,
            master: master,
            detail: activeSelected != null
                ? HomeworkDetailPage(
                    key: ValueKey('hw-detail-${activeSelected.id}'),
                    item: activeSelected,
                    service: widget.service,
                    fileActions: widget.fileActions,
                    embedded: true,
                    onClose: () => setState(() => _selectedItem = null),
                  )
                : const DesktopDetailEmptyState(
                    icon: CupertinoIcons.doc_text,
                    title: '选择一项作业',
                    description: '在左侧列表中点击任意作业，在此查看正文说明与提交附件。',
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

  List<Widget> _content(
    HomeworkResponse data, {
    required DateTime clock,
    String? selectedId,
    ValueChanged<HomeworkItem>? onSelectItem,
  }) => [
    if (data.items.isNotEmpty)
      SliverToBoxAdapter(
        child: HomeworkTelemetryCard(
          pending: activePending + overduePending,
          submitted: submitted,
          overdue: overdue,
          unknown: unknown,
          overduePending: overduePending,
          termCode: data.termCode,
          demo: widget.service.isDemo,
          selectedFilter: filter,
          onSelectFilter: (value) => setState(() {
            filter = value;
            _applyFilters();
          }),
          onManageRange: range != null ? () => _openCourseRange(data) : null,
        ),
      ),
    if (data.rolesComplete == false)
      const SliverToBoxAdapter(
        child: AppleSection(
          children: [
            AppleListTile(
              title: Text('作业结果不完整'),
              subtitle: Text('课程身份未能全部核对；已显示的作业仍可查看。'),
            ),
          ],
        ),
      ),
    SliverToBoxAdapter(
      key: const Key('homework-status-summary'),
      child: Padding(
        padding: const EdgeInsets.only(
          left: GinkgoSpacing.pageInset,
          top: GinkgoSpacing.md,
          right: GinkgoSpacing.pageInset,
        ),
        child: MediaQuery.textScalerOf(context).scale(14) > 20
            ? ApplePickerTile<int>(
                title: '作业状态',
                value: filter,
                values: [0, 2, 1, 3, if (unknown > 0) 4],
                label: _filterLabel,
                onSelected: (value) => setState(() {
                  filter = value;
                  _applyFilters();
                }),
              )
            : CupertinoSlidingSegmentedControl<int>(
                groupValue: filter <= 3 ? filter : null,
                onValueChanged: (value) => setState(() {
                  filter = value ?? 0;
                  _applyFilters();
                }),
                children: {
                  for (final (index, id, text) in [
                    (0, 'pending', '待提交 $activePending'),
                    (2, 'overdue', '已截止 $overduePending'),
                    (1, 'submitted', '已提交 $submitted'),
                    (3, 'all', '全部'),
                  ])
                    index: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: GinkgoLayout.isDesktopPlatform(context)
                            ? 0
                            : GinkgoSpacing.touchTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(text, key: Key('homework-filter-$id')),
                        ),
                      ),
                    ),
                },
              ),
      ),
    ),
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(
          left: GinkgoSpacing.pageInset,
          top: GinkgoSpacing.sm,
          right: GinkgoSpacing.pageInset,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: GinkgoLayout.isDesktopPlatform(context)
                ? 0
                : GinkgoSpacing.touchTarget,
          ),
          child: CupertinoSearchTextField(
            key: const Key('homework-search'),
            controller: searchController,
            placeholder: '搜索作业、课程或教师',
            onChanged: (value) => setState(() {
              search = value;
              _applyFilters();
            }),
          ),
        ),
      ),
    ),
    if (data.items.any((item) => isNonStudentCourseRole(item.courseRole)))
      SliverToBoxAdapter(
        child: GinkgoCard(
          margin: const EdgeInsets.only(
            left: GinkgoSpacing.pageInset,
            top: GinkgoSpacing.sm,
            right: GinkgoSpacing.pageInset,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: GinkgoSpacing.pageInset,
            vertical: GinkgoSpacing.small,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '包含助教课程',
                      style: GinkgoTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w500,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    Text(
                      '筛选计数仅包含个人课程',
                      style: GinkgoTypography.caption.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: '包含助教课程',
                child: CupertinoSwitch(
                  value: includeTeaching,
                  onChanged: (value) => setState(() {
                    includeTeaching = value;
                    prepare();
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    ...buildHomeworkListSlivers(
      context: context,
      data: data,
      visible: visible,
      matchingCount: matchingCount,
      unknown: unknown,
      filter: filter,
      includeTeaching: includeTeaching,
      allPersonalSubmitted: _allPersonalSubmitted,
      search: search,
      clock: clock,
      service: widget.service,
      fileActions: widget.fileActions,
      onToggleFilter: _toggleFilter,
      olderOverdueExpanded: _olderOverdueExpanded,
      onToggleOlderOverdue: () =>
          setState(() => _olderOverdueExpanded = !_olderOverdueExpanded),
      allSubmittedExpanded: _allSubmittedExpanded,
      onToggleAllSubmitted: () =>
          setState(() => _allSubmittedExpanded = !_allSubmittedExpanded),
      selectedId: selectedId,
      onSelectItem: onSelectItem,
      onShowAll: () {
        FocusScope.of(context).unfocus();
        setState(() {
          filter = 3;
          _applyFilters();
        });
      },
      onClearFilters: () => setState(() {
        filter = 0;
        search = '';
        searchController.clear();
        _applyFilters();
      }),
    ),
  ];

  /// 快捷筛选再次点击同一项即回到默认「待提交」。
  void _toggleFilter(int value) => setState(() {
    filter = filter == value ? 0 : value;
    _applyFilters();
  });
}
