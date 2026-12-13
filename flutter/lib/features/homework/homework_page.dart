import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/shared/homework_feed.dart';
import 'package:ginkgo_mirror/shared/query_cache_scope.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_split_pane.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/widgets/course_range_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_list_slivers.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/features/homework/homework_visuals.dart';

import 'package:ginkgo_mirror/shared/today_time.dart';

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

class _HomeworkPageState extends State<HomeworkPage> {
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
  final searchController = TextEditingController();
  List<HomeworkItem> visible = [];
  bool includeTeaching = false;
  CourseVisibility? range;
  HomeworkItem? _selectedItem;

  DateTime get _clock => widget.now ?? todaySchoolNow(DateTime.now());

  bool get _allPersonalSubmitted {
    final items = personalHomeworkItems(data?.items ?? [], range);
    return items.isNotEmpty &&
        items.every((item) => item.status == HomeworkStatus.submitted);
  }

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

  void prepare() {
    final all = data?.items ?? <HomeworkItem>[];
    final personal = personalHomeworkItems(all, range);
    final clock = _clock;
    activePending = submitted = overduePending = unknown = overdue = 0;
    // Classify each deadline once per projection, including shared deadlines.
    final deadlines = <String?, bool>{};
    bool expired(HomeworkItem item) => deadlines.putIfAbsent(
      item.dueAt,
      () => isHomeworkOverdue(item.dueAt, clock),
    );
    for (final item in personal) {
      final isLate = expired(item);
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
    final query = search.trim().toLowerCase();
    final scoped = includeTeaching
        ? all.where(
            (item) =>
                !(range?.hidden('spoc', item.courseId ?? item.id) ?? false),
          )
        : personal;
    visible = scoped
        .where((item) {
          final isOverdue = expired(item);
          return switch (filter) {
            0 => item.status == HomeworkStatus.pending && !isOverdue,
            1 => item.status == HomeworkStatus.submitted,
            2 => item.status == HomeworkStatus.pending && isOverdue,
            4 => item.status == HomeworkStatus.unknown,
            _ => true,
          };
        })
        .where(
          (item) =>
              query.isEmpty ||
              [
                item.title,
                item.courseName,
                item.teacherName ?? '',
              ].any((s) => s.toLowerCase().contains(query)),
        )
        .toList();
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
      search = '';
      searchController.clear();
      visible = [];
      activePending = submitted = overduePending = unknown = overdue = 0;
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

  @override
  Widget build(BuildContext context) {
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
                : const Icon(CupertinoIcons.refresh, size: 24),
          ),
        ),
        CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
        if (notice != null)
          SliverToBoxAdapter(
            child: AppleSection(
              children: [
                Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          notice!,
                          style: GinkgoTypography.subheadline.copyWith(
                            color: AppleDesign.statusPending.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      CupertinoButton(
                        key: const Key('homework-retry-stale'),
                        minimumSize: GinkgoButtonTokens.minTarget,
                        padding: EdgeInsets.zero,
                        onPressed: busy ? null : () => load(force: true),
                        child: const Text('重试'),
                      ),
                    ],
                  ),
                ),
              ],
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
            prepare();
          }),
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
    if (range != null && data.items.isNotEmpty)
      SliverToBoxAdapter(
        child: GinkgoCard(
          key: const Key('homework-course-range'),
          margin: const EdgeInsets.only(
            left: GinkgoSpacing.pageInset,
            top: GinkgoSpacing.sm,
            right: GinkgoSpacing.pageInset,
          ),
          padding: GinkgoSpacing.edgeInsetsListTile,
          onTap: () => Navigator.of(context).push(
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
          ),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.slider_horizontal_3,
                size: GinkgoIconTokens.glyphMd,
                color: CupertinoTheme.of(context).primaryColor,
              ),
              const SizedBox(width: GinkgoSpacing.sm),
              Expanded(
                child: Text(
                  '管理课程范围',
                  style: GinkgoTypography.callout.copyWith(
                    fontWeight: FontWeight.w500,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              const CupertinoListTileChevron(),
            ],
          ),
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
                values: [0, 1, 2, 3, if (unknown > 0) 4],
                label: _filterLabel,
                onSelected: (value) => setState(() {
                  filter = value;
                  prepare();
                }),
              )
            : CupertinoSlidingSegmentedControl<int>(
                groupValue: filter <= 3 ? filter : null,
                onValueChanged: (value) => setState(() {
                  filter = value ?? 0;
                  prepare();
                }),
                children: {
                  for (final (index, id, text) in [
                    (0, 'pending', '待提交 $activePending'),
                    (1, 'submitted', '已提交 $submitted'),
                    (2, 'overdue', '已截止 $overduePending'),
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
          top: GinkgoSpacing.md,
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
              prepare();
            }),
          ),
        ),
      ),
    ),
    if (data.items.any((item) => isNonStudentCourseRole(item.courseRole)))
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: GinkgoSpacing.xl,
            top: GinkgoSpacing.sm,
            end: GinkgoSpacing.xl,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '包含助教课程\n筛选计数仅包含个人课程',
                  style: TextStyle(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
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
      unknown: unknown,
      filter: filter,
      includeTeaching: includeTeaching,
      allPersonalSubmitted: _allPersonalSubmitted,
      search: search,
      clock: _clock,
      service: widget.service,
      fileActions: widget.fileActions,
      onToggleFilter: _toggleFilter,
      selectedId: selectedId,
      onSelectItem: onSelectItem,
      onShowAll: () => setState(() {
        filter = 3;
        search = '';
        searchController.clear();
        prepare();
      }),
      onClearFilters: () => setState(() {
        filter = 0;
        search = '';
        searchController.clear();
        prepare();
      }),
    ),
  ];

  /// 快捷筛选再次点击同一项即回到默认「待提交」。
  void _toggleFilter(int value) => setState(() {
    filter = filter == value ? 0 : value;
    prepare();
  });
}
