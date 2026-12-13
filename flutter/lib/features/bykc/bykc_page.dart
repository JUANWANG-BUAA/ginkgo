import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/task_storage_scope.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_course_tile.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_detail_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_filter_section.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_statistics_view.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_widgets.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/long_page_scroll.dart';

export 'package:ginkgo_mirror/features/bykc/bykc_widgets.dart'
    show BykcStatisticsCard;

typedef BykcLoader =
    Future<BykcPartRead> Function({
      required BykcPart part,
      required bool forceRefresh,
    });

class BykcPage extends StatefulWidget {
  const BykcPage({
    super.key,
    this.demo = false,
    this.loader,
    this.service,
    this.scheduleService,
    this.taskService,
    this.accountId,
    this.localStore,
    this.imageSaver,
  });

  final bool demo;
  final BykcLoader? loader;
  final BykcGateway? service;
  final AcademicGateway? scheduleService;
  final LocalTaskGateway? taskService;
  final String? accountId;
  final LocalFeatureStore? localStore;
  final GalleryImageSaver? imageSaver;

  @override
  State<BykcPage> createState() => _BykcPageState();
}

class _BykcSnapshot {
  BykcCatalog? catalog;
  BykcChosenCourses? chosen;
  BykcStatistics? statistics;
  String? error;
  bool loading = false, attempted = false;
  Future<void>? task;
  Future<void>? forcedRun;

  bool get hasData => catalog != null || chosen != null || statistics != null;
}

class _BykcPageState extends State<BykcPage> {
  final parts = {for (final part in BykcPart.values) part: _BykcSnapshot()};
  final scrollController = ScrollController();
  final searchController = TextEditingController();
  int generation = 0;
  BykcPart selection = BykcPart.catalog;
  List<BykcCourse> visible = [];
  List<String> categories = ['全部'];
  List<String> campuses = ['全部'];
  BykcFilterState filterState = const BykcFilterState();
  bool _filterDirtyByUser = false;
  String query = '', termName = '学期课程目录';
  ScheduleResponse? _cachedSchedule;
  _BykcSnapshot get current => parts[selection]!;

  @override
  void initState() {
    super.initState();
    _restoreFilter();
    _loadCachedSchedule();
    load(BykcPart.catalog);
  }

  @override
  void didUpdateWidget(BykcPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.loader != widget.loader ||
        oldWidget.accountId != widget.accountId) {
      generation++;
      for (final part in BykcPart.values) {
        parts[part] = _BykcSnapshot();
      }
      visible = [];
      categories = ['全部'];
      campuses = ['全部'];
      filterState = const BykcFilterState();
      _filterDirtyByUser = false;
      query = '';
      termName = '学期课程目录';
      _cachedSchedule = null;
      searchController.clear();
      _restoreFilter();
      _loadCachedSchedule();
      load(selection);
    }
  }

  @override
  void dispose() {
    generation++;
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _restoreFilter() async {
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store == null || account == null || account.isEmpty) return;
    final epoch = generation;
    try {
      final raw = await store.read(account, kBykcFilterStoreNamespace);
      if (!mounted || epoch != generation || _filterDirtyByUser) return;
      final restored = BykcFilterState.decode(raw);
      setState(() {
        filterState = restored;
        _clampFilterOptions();
        filter();
      });
    } catch (_) {}
  }

  void _persistFilter(BykcFilterState next) {
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store == null || account == null || account.isEmpty) return;
    unawaited(
      store
          .write(account, kBykcFilterStoreNamespace, next.encode())
          .catchError((Object _) {}),
    );
  }

  Future<void> _loadCachedSchedule() async {
    final academic = widget.scheduleService;
    if (academic == null) return;
    final epoch = generation;
    try {
      final schedule = await academic.schedule(forceRefresh: false);
      if (!mounted || epoch != generation || schedule.failure != null) return;
      setState(() => _cachedSchedule = schedule);
    } catch (_) {}
  }

  void _clampFilterOptions() {
    var next = filterState;
    if (categories.length > 1 && !categories.contains(next.category)) {
      next = next.copyWith(category: '全部');
    }
    if (campuses.length > 1 && !campuses.contains(next.campus)) {
      next = next.copyWith(campus: '全部');
    }
    filterState = next;
  }

  Future<void> load(BykcPart part, {bool force = false}) {
    final snapshot = parts[part]!;
    final inFlight = snapshot.task;
    if (inFlight == null) {
      late final Future<void> run;
      run = _fetch(part, force: force).whenComplete(() {
        if (identical(snapshot.task, run)) snapshot.task = null;
      });
      return snapshot.task = run;
    }
    if (!force) return inFlight;
    final existingForced = snapshot.forcedRun;
    if (existingForced != null) return existingForced;
    final epoch = generation;
    late final Future<void> chained;
    chained = inFlight
        .then((_) async {
          if (!mounted || epoch != generation) return;
          await load(part, force: true);
        })
        .whenComplete(() {
          if (identical(snapshot.forcedRun, chained)) snapshot.forcedRun = null;
        });
    return snapshot.forcedRun = chained;
  }

  Future<BykcPartRead> _request(BykcPart part, bool force) {
    if (widget.loader != null) {
      return widget.loader!(part: part, forceRefresh: force);
    }
    final service = widget.service;
    if (service == null) throw StateError('当前页面没有可用的博雅服务');
    return service.bykcPart(part, forceRefresh: force);
  }

  Future<void> _fetch(BykcPart part, {required bool force}) async {
    final snapshot = parts[part]!;
    final epoch = generation;
    setState(() {
      snapshot.loading = true;
      snapshot.attempted = true;
      snapshot.error = null;
    });
    try {
      final result = await _request(part, force);
      if (!mounted || epoch != generation) return;
      setState(() {
        snapshot.error = result.failure == null
            ? null
            : failureMessage(result.failure);
        switch (result) {
          case BykcCatalogRead(:final data):
            if (data == null) return;
            snapshot.catalog = data;
            termName = data.currentTerm?.name ?? '学期课程目录';
            final sortedCategories =
                data.courses.map((course) => course.categoryLabel).toSet().toList()
                  ..sort();
            categories = ['全部', ...sortedCategories];
            campuses = extractBykcCampuses(data.courses);
            _clampFilterOptions();
            filter();
          case BykcChosenRead(:final data):
            if (data != null) snapshot.chosen = data;
          case BykcStatisticsRead(:final data):
            if (data != null) snapshot.statistics = data;
        }
      });
    } catch (_) {
      if (mounted && epoch == generation) {
        setState(() => snapshot.error = failureMessage(null));
      }
    } finally {
      if (mounted && epoch == generation) {
        setState(() => snapshot.loading = false);
      }
    }
  }

  void filter() {
    final all = parts[BykcPart.catalog]!.catalog?.courses ?? const [];
    visible = filterBykcCourses(
      all,
      filter: filterState,
      query: query,
      nowBeijing: todaySchoolNow(DateTime.now()),
    );
  }

  void _updateFilter(BykcFilterState next) {
    _filterDirtyByUser = true;
    setState(() {
      filterState = next;
      filter();
    });
    _persistFilter(next);
  }

  List<BykcConflictItem> _conflictsFor(BykcCourse course) => detectBykcConflicts(
    course,
    schedule: _cachedSchedule,
    chosen: parts[BykcPart.chosen]!.chosen?.courses,
  );

  Future<String?> _addSelectReminder(
    BykcCourse course,
    DateTime remindAt,
  ) async {
    if (!mounted) return '页面已关闭，请重新打开后再试。';
    final epoch = generation;
    final tasks = widget.taskService;
    if (tasks == null) return '当前模式暂不支持写入提醒。';
    final root = await TaskStorageScope.read(context)();
    if (!mounted || epoch != generation) return '账号或页面已切换，未写入提醒。';
    String two(int v) => v.toString().padLeft(2, '0');
    final due =
        '${remindAt.year}-${two(remindAt.month)}-${two(remindAt.day)}'
        'T${two(remindAt.hour)}:${two(remindAt.minute)}:00+08:00';
    await editLocalTasks(
      tasks,
      root: root,
      action: 'add',
      title: '博雅开抢：${course.name}',
      due: due,
    );
    return '已加入个人待办提醒（${two(remindAt.month)}-${two(remindAt.day)} ${two(remindAt.hour)}:${two(remindAt.minute)}）';
  }

  String _label(BykcPart part) => switch (part) {
    BykcPart.catalog => '课程库',
    BykcPart.chosen => '已选课程',
    BykcPart.statistics => '完成统计',
  };

  void _select(BykcPart part) {
    FocusScope.of(context).unfocus();
    if (scrollController.hasClients) scrollController.jumpTo(0);
    setState(() => selection = part);
    if (!parts[part]!.attempted) load(part);
  }

  void _open(BykcCourse course, {BykcChosenRecord? record}) {
    final conflicts = _conflictsFor(course);
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => BykcDetailPage(
          course: course,
          chosenRecord: record,
          conflicts: conflicts,
          imageSaver: widget.imageSaver,
          onAddSelectReminder:
              widget.taskService == null ? null : _addSelectReminder,
        ),
      ),
    );
  }

  Widget _status() {
    if (current.loading && !current.hasData) {
      return const GinkgoLoadingView(label: '正在读取博雅课程…');
    }
    return AppleSection(
      children: [
        SectionFeedback(
          loading: current.loading,
          label: '正在更新…',
          hasData: current.hasData,
          error: current.error,
          retryKey: ValueKey('bykc-retry-${selection.name}'),
          onRetry: () => load(selection, force: true),
        ),
      ],
    );
  }

  Widget _heading(String title, {String? detail}) =>
      BykcSectionHeading(title: title, detail: detail);

  Widget _courseList(List<Object> rows, {bool chosen = false}) =>
      SliverList.builder(
        itemCount: rows.length,
        addAutomaticKeepAlives: false,
        itemBuilder: (context, index) {
          final record = chosen ? rows[index] as BykcChosenRecord : null;
          final course = chosen ? record!.course : rows[index] as BykcCourse;
          final conflicts = chosen ? const <BykcConflictItem>[] : _conflictsFor(course);
          return Padding(
            padding: GinkgoSpacing.edgeInsetsPage,
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(index == 0 ? AppleDesign.groupRadius : 0),
                bottom: Radius.circular(
                  index == rows.length - 1 ? AppleDesign.groupRadius : 0,
                ),
              ),
              child: ColoredBox(
                color: CupertinoColors.secondarySystemGroupedBackground
                    .resolveFrom(context),
                child: Column(
                  children: [
                    BykcCourseTile(
                      course: course,
                      record: record,
                      conflicts: conflicts,
                      onTap: () => _open(course, record: record),
                    ),
                    if (index != rows.length - 1)
                      Padding(
                        padding: GinkgoSpacing.edgeInsetsPage,
                        child: Container(
                          height: 0.5,
                          color: CupertinoColors.separator
                              .resolveFrom(context)
                              .withValues(alpha: 0.2),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );

  List<Widget> _catalog() => [
    SliverToBoxAdapter(
      child: SummaryStrip(
        items: [
          SummaryItem('课程库', '${visible.length} 门', icon: CupertinoIcons.book),
          SummaryItem(
            '当前筛选',
            filterState.summaryLabel,
            icon: CupertinoIcons.slider_horizontal_3,
          ),
        ],
      ),
    ),
    SliverToBoxAdapter(
      child: BykcFilterSection(
        filter: filterState,
        categories: categories,
        campuses: campuses,
        onChanged: _updateFilter,
        onReset: () => _updateFilter(const BykcFilterState()),
      ),
    ),
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(
          left: GinkgoSpacing.pageInset,
          right: GinkgoSpacing.pageInset,
          top: GinkgoSpacing.base,
        ),
        child: CupertinoSearchTextField(
          key: const Key('bykc-search'),
          controller: searchController,
          placeholder: '搜索课程、教师或地点',
          onChanged: (value) => setState(() {
            query = value;
            filter();
          }),
        ),
      ),
    ),
    SliverToBoxAdapter(
      child: _heading(termName, detail: '${visible.length} 门课程'),
    ),
    if (visible.isEmpty)
      const SliverToBoxAdapter(
        child: AppleEmptyState(title: '没有匹配的课程', description: '可调整筛选条件或搜索关键词。'),
      )
    else
      _courseList(visible),
  ];

  List<Widget> _chosen() {
    final data = current.chosen!;
    final rows = data.courses ?? const <BykcChosenRecord>[];
    return [
      SliverToBoxAdapter(
        child: _heading(
          data.term?.name ?? '当前学期',
          detail: data.courses == null
              ? '上游未提供有效学期范围，暂不能查询已选记录。'
              : '已选 ${rows.length} 门 · 考勤和成绩以学校记录为准',
        ),
      ),
      if (data.courses != null && rows.isEmpty)
        const SliverToBoxAdapter(
          child: AppleEmptyState(
            title: '本学期暂无已选课程',
            description: '学校返回了 0 条记录。',
          ),
        ),
      _courseList(rows, chosen: true),
    ];
  }

  Widget _statistics() => BykcStatisticsView(data: current.statistics!);

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    child: LongPageScroll(
      controller: scrollController,
      child: CustomScrollView(
        key: const Key('bykc-scroll'),
        controller: scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          ApplePageHeader(
            largeTitle: const Text('博雅'),
            section: '学业',
            subtitle: '查看活动、课程与个人记录',
            icon: CupertinoIcons.book_solid,
            border: null,
            trailing: AppleToolbarButton(
              label: '刷新博雅',
              busy: current.loading,
              onPressed: current.loading
                  ? null
                  : () => load(selection, force: true),
              child: current.loading
                  ? const GinkgoActivity(size: 17)
                  : const Icon(CupertinoIcons.refresh),
            ),
          ),
          CupertinoSliverRefreshControl(
            onRefresh: () => load(selection, force: true),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                left: GinkgoSpacing.pageInset,
                right: GinkgoSpacing.pageInset,
                top: GinkgoSpacing.base,
              ),
              child: MediaQuery.textScalerOf(context).scale(14) > 20
                  ? ApplePickerTile<BykcPart>(
                      title: '查看',
                      value: selection,
                      values: BykcPart.values,
                      label: _label,
                      onSelected: _select,
                    )
                  : CupertinoSlidingSegmentedControl<BykcPart>(
                      groupValue: selection,
                      children: {
                        for (final part in BykcPart.values)
                          part: Text(_label(part)),
                      },
                      onValueChanged: (value) {
                        if (value != null) _select(value);
                      },
                    ),
            ),
          ),
          if (widget.demo)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: GinkgoSpacing.xl,
                  right: GinkgoSpacing.xl,
                  top: GinkgoSpacing.md,
                ),
                child: Text(
                  '离线合成样例',
                  style: AppleDesign.footnote.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ),
            ),
          if (current.loading || current.error != null)
            SliverToBoxAdapter(child: _status()),
          if (current.hasData)
            ...switch (selection) {
              BykcPart.catalog => _catalog(),
              BykcPart.chosen => _chosen(),
              BykcPart.statistics => [_statistics()],
            },
          const SliverToBoxAdapter(
            child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
          ),
        ],
      ),
    ),
  );
}
