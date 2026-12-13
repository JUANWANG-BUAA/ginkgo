import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/long_page_scroll.dart';

import 'schedule_controls.dart';
import 'schedule_course_detail.dart';
import 'schedule_desktop_inspector.dart';
import 'schedule_export_and_custom_sheets.dart';
import 'schedule_style.dart';
import 'schedule_views.dart';
import 'schedule_week_strip.dart';
import 'schedule_widgets.dart';

final _scheduleGraduateTermPattern = RegExp(r'^\d{5}$');

class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.service,
    this.fileActions = const PlatformActions(),
    this.accountId,
    this.onOpenCheckIn,
    this.initialViewMode = ScheduleViewMode.weekGrid,
  });
  final AcademicGateway service;
  final PlatformActions fileActions;
  final String? accountId;
  final VoidCallback? onOpenCheckIn;
  final ScheduleViewMode initialViewMode;
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final scrollController = ScrollController();

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  ScheduleResponse? data;
  String? error;
  String? notice;
  String? _localFeedback;
  bool _localError = false;
  bool busy = false;
  int selectedWeek = 0;
  String? selectedTerm;
  ScheduleViewMode viewMode = ScheduleViewMode.weekGrid;
  int selectedDay = 1;
  int requestId = 0;
  int _accountEpoch = 0;
  String search = '';
  bool searchVisible = false;
  List<ScheduleCourse> sorted = [];
  List<ScheduleCourse> filtered = [];
  List<CustomScheduleCourse> _customCourses = const [];
  ScheduleCourse? _inspectedCourse;
  Future<void>? _customCoursesRestore;
  bool _customCoursesLoadFailed = false;
  bool _editorOpen = false;
  Map<int, List<ScheduleCourse>> days = {};
  Map<int, ScheduleWeek> weeks = {};
  Map<String, ScheduleTerm> terms = {};

  @override
  void initState() {
    super.initState();
    viewMode = widget.initialViewMode;
    _customCoursesRestore = _restoreCustomCourses();
    load();
  }

  @override
  void didUpdateWidget(SchedulePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.accountId != widget.accountId) {
      _accountEpoch++;
      requestId++;
      data = null;
      error = null;
      notice = null;
      _localFeedback = null;
      _localError = false;
      busy = false;
      selectedWeek = 0;
      selectedTerm = null;
      selectedDay = 1;
      search = '';
      searchVisible = false;
      sorted = [];
      filtered = [];
      _customCourses = const [];
      _inspectedCourse = null;
      _customCoursesLoadFailed = false;
      days = {};
      weeks = {};
      terms = {};
      _customCoursesRestore = _restoreCustomCourses();
      load();
    }
  }

  Future<void> _restoreCustomCourses() async {
    final store = widget.service.isDemo
        ? null
        : widget.fileActions.localFeatureStore;
    final account = widget.accountId?.trim();
    if (store == null || account == null || account.isEmpty) return;
    final epoch = _accountEpoch;
    try {
      final raw = await store.read(account, kCustomScheduleNamespace);
      if (!mounted || epoch != _accountEpoch) return;
      setState(() {
        final decoded = CustomScheduleCourse.tryDecodeList(raw);
        _customCourses = decoded ?? const [];
        if (_customCoursesLoadFailed && decoded != null) {
          _localFeedback = null;
          _localError = false;
        }
        _customCoursesLoadFailed = decoded == null;
        if (data != null) _rebuildMergedCourses(data!);
      });
    } catch (_) {
      if (mounted && epoch == _accountEpoch) _customCoursesLoadFailed = true;
    }
  }

  void _rebuildMergedCourses(ScheduleResponse snapshot) {
    sorted = mergeWithCustomCourses(
      snapshot.courses,
      _customCourses,
      snapshot.weekNumber,
      termId: snapshot.termId,
    );
    filter();
  }

  void filter() {
    final query = search.trim().toLowerCase();
    filtered = sorted
        .where(
          (course) =>
              query.isEmpty ||
              [
                course.name,
                course.teacher ?? '',
                course.place ?? '',
              ].any((value) => value.toLowerCase().contains(query)),
        )
        .toList();
    days = {};
    for (final course in filtered) {
      days.putIfAbsent(course.day, () => []).add(course);
    }
  }

  Future<void> load({bool force = false, String? termId, int? week}) async {
    final id = ++requestId;
    final requestedTerm = termId ?? selectedTerm;
    final requestedWeek = termId != null
        ? week
        : (week ?? (selectedWeek == 0 ? null : selectedWeek));
    setState(() {
      busy = true;
      error = null;
      notice = null;
      _localFeedback = null;
    });
    try {
      final result = await widget.service.schedule(
        termId: requestedTerm,
        week: requestedWeek,
        forceRefresh: force,
      );
      if (!mounted || id != requestId) return;
      setState(() {
        busy = false;
        if (result.failure != null &&
            (result.termId.isEmpty ||
                (result.fetchedAt == null &&
                    result.courses.isEmpty &&
                    result.terms.isEmpty &&
                    result.weeks.isEmpty))) {
          failed(failureMessage(result.failure));
          return;
        }
        if (requestedWeek != null &&
            result.weekNumber != requestedWeek &&
            result.termId == (data?.termId ?? result.termId)) {
          failed('第 $requestedWeek 周尚未缓存');
          return;
        }
        final replaceSnapshot =
            data == null ||
            data!.termId != result.termId ||
            data!.weekNumber != result.weekNumber;
        data = result;
        selectedTerm = result.termId;
        selectedWeek = result.weekNumber;
        terms = {for (final term in result.terms) term.id: term};
        weeks = {for (final item in result.weeks) item.number: item};
        _rebuildMergedCourses(result);
        if (replaceSnapshot) {
          _inspectedCourse = null;
          selectedDay =
              scheduleTodayColumn(weeks[result.weekNumber]?.startDate) ??
              (days.keys.isEmpty ? 1 : days.keys.first);
        }
        notice = result.failure == null
            ? null
            : '${failureMessage(result.failure)}，正在显示上次结果。';
      });
    } catch (_) {
      if (!mounted || id != requestId) return;
      setState(() {
        busy = false;
        failed(failureMessage(null));
      });
    }
  }

  void failed(String message) {
    if (data == null) {
      error = message;
    } else {
      notice =
          '$message，正在显示${terms[data!.termId]?.name ?? '上次学期'}第 ${data!.weekNumber} 周课表。';
    }
  }

  void selectWeek(int week) {
    if (viewMode == ScheduleViewMode.semester ||
        viewMode == ScheduleViewMode.exam) {
      setState(() => viewMode = ScheduleViewMode.weekGrid);
    }
    load(week: week);
  }

  void _swipeWeek(int delta) {
    final snapshot = data;
    if (snapshot == null || snapshot.weeks.isEmpty) return;
    final currentIndex = snapshot.weeks.indexWhere(
      (w) => w.number == selectedWeek,
    );
    if (currentIndex < 0) return;
    final nextIndex = (currentIndex + delta).clamp(
      0,
      snapshot.weeks.length - 1,
    );
    if (nextIndex == currentIndex) return;
    selectWeek(snapshot.weeks[nextIndex].number);
  }

  Future<void> _exportSchedule() async {
    final snapshot = data;
    final saver = widget.fileActions.learningFileSaver;
    if (snapshot == null || saver == null || sorted.isEmpty) return;
    final epoch = _accountEpoch;
    final courses = sorted;
    bool current() => mounted && epoch == _accountEpoch && data == snapshot;
    unawaited(HapticFeedback.lightImpact());
    final choice = await showScheduleExportSheet(
      context,
      courses: courses,
      weekNumber: snapshot.weekNumber,
    );
    if (choice == null || !current()) return;
    try {
      final download = buildScheduleExportDownload(
        snapshot: snapshot,
        courses: courses,
        choice: choice,
      );
      final saved = await saver(download, current);
      if (saved != null && current()) {
        _localError = false;
        setState(
          () => _localFeedback = choice.format == ScheduleExportFormat.ics
              ? '已导出第 ${snapshot.weekNumber} 周日历文件 (.ics)'
              : '已导出第 ${snapshot.weekNumber} 周 WakeUp 兼容课表文件',
        );
      }
    } catch (_) {
      if (current()) {
        setState(() {
          _localError = true;
          _localFeedback = '导出课表失败，请重新导出';
        });
      }
    }
  }

  Future<void> _openCustomCourseEditor({CustomScheduleCourse? existing}) async {
    final snapshot = data;
    if (_editorOpen || busy || snapshot == null) return;
    _editorOpen = true;
    try {
      final epoch = _accountEpoch;
      if (_customCoursesLoadFailed) {
        _customCoursesRestore = _restoreCustomCourses();
      }
      await _customCoursesRestore;
      if (!mounted || epoch != _accountEpoch || data != snapshot) return;
      final store = widget.fileActions.localFeatureStore;
      final account = widget.accountId?.trim();
      if (store == null || account == null || account.isEmpty) return;
      if (_customCoursesLoadFailed) {
        setState(() {
          _localError = true;
          _localFeedback = '无法读取自建课程，已暂停修改以保护旧记录。请重新点按新增按钮重试。';
        });
        return;
      }
      await showCustomCourseEditorSheet(
        context,
        initialWeek: snapshot.weekNumber,
        termId: snapshot.termId,
        existing: existing,
        commit: (outcome) async {
          if (!mounted || epoch != _accountEpoch) return;
          final id = outcome.deletedId ?? outcome.saved!.id;
          final next = [
            for (final item in _customCourses)
              if (item.id != id) item,
            ?outcome.saved,
          ];
          await store.write(
            account,
            kCustomScheduleNamespace,
            CustomScheduleCourse.encodeList(next),
          );
          if (!mounted || epoch != _accountEpoch) return;
          setState(() {
            _customCourses = next;
            _rebuildMergedCourses(data ?? snapshot);
            _localError = false;
            _localFeedback = outcome.deletedId != null
                ? '已删除本机自建课程'
                : '已保存本机自建课程';
          });
        },
      );
    } finally {
      _editorOpen = false;
    }
  }

  Future<void> _showConflictCourses(List<ScheduleCourse> overlap) async {
    final chosen = await showScheduleConflictSheet(context, overlap);
    if (chosen != null && mounted) showCourse(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final splitDesktop = DesktopContentScope.canSplit(context);
    final snapshot = data;
    final inspected = _inspectedCourse;
    final scrollView = LongPageScroll(
      controller: scrollController,
      child: CustomScrollView(
        controller: scrollController,
        key: const Key('schedule-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
          SliverList.list(
            children: [
              if (data != null)
                ..._content(data!, inlineViewMode: splitDesktop)
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    GinkgoSpacing.pageInset,
                    GinkgoSpacing.sm,
                    GinkgoSpacing.pageInset,
                    GinkgoSpacing.xs,
                  ),
                  child: Text(
                    '课表',
                    style: GinkgoTypography.title.copyWith(
                      fontWeight: FontWeight.w700,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                if (error != null)
                  AppleStatusSection(
                    title: error!,
                    description: '请检查网络连接后重试。',
                    error: true,
                    action: '重试',
                    onAction: () => load(force: true),
                  )
                else
                  const ScheduleLoadingSection(),
              ],
              if (notice != null && data == null) _noticeBanner(),
              const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
            ],
          ),
        ],
      ),
    );
    final body = splitDesktop
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scrollView),
              if (inspected != null && snapshot != null)
                CallbackShortcuts(
                  key: ValueKey('schedule-inspector-${inspected.id}'),
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): () =>
                        setState(() => _inspectedCourse = null),
                  },
                  child: Focus(
                    autofocus: true,
                    child: ScheduleDesktopInspector(
                      course: inspected,
                      termName: terms[snapshot.termId]?.name ?? snapshot.termId,
                      weekNumber: snapshot.weekNumber,
                      week: weeks[snapshot.weekNumber],
                      dayTitle: scheduleDayTitle(
                        inspected.day,
                        weeks[snapshot.weekNumber]?.startDate,
                      ),
                      onOpenCheckIn: widget.onOpenCheckIn,
                      onClose: () => setState(() => _inspectedCourse = null),
                    ),
                  ),
                ),
            ],
          )
        : scrollView;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(child: body),
    );
  }

  Widget _noticeBanner() => ScheduleNoticeBanner(
    message: notice!,
    busy: busy,
    onRetry: () => load(force: true),
  );

  List<Widget> _content(
    ScheduleResponse snapshot, {
    bool inlineViewMode = false,
  }) {
    final isExam = viewMode == ScheduleViewMode.exam;
    final syncNote = snapshot.fetchedAt == null && widget.service.isDemo
        ? '离线合成样例'
        : '更新于 ${schoolTimestampLabel(snapshot.fetchedAt)}';
    final countSummary = isExam
        ? '${snapshot.exams.length} 场考试 · $syncNote'
        : snapshot.exams.isEmpty
        ? '${filtered.length} 节课 · $syncNote'
        : '${filtered.length} 节课 · ${snapshot.exams.length} 场考试 · $syncNote';

    return [
      ScheduleControls(
        snapshot: snapshot,
        terms: terms,
        weeks: weeks,
        selectedTerm: selectedTerm,
        selectedWeek: selectedWeek,
        busy: busy,
        searchActive: searchVisible || search.isNotEmpty,
        onSelectTerm: (termId) => load(termId: termId),
        onSelectWeek: selectWeek,
        onToggleSearch: () => setState(() {
          searchVisible = !searchVisible;
          if (!searchVisible && search.isNotEmpty) {
            search = '';
            filter();
          }
        }),
        onRefresh: () => load(force: true),
        canExport: sorted.isNotEmpty,
        onAddCustomCourse:
            widget.service.isDemo ||
                widget.fileActions.localFeatureStore == null ||
                widget.accountId?.trim().isNotEmpty != true
            ? null
            : _openCustomCourseEditor,
        onExportIcs: widget.fileActions.learningFileSaver == null
            ? null
            : _exportSchedule,
        examMode: isExam,
        desktopViewModeBar: inlineViewMode
            ? _viewModeSwitch(compact: true)
            : null,
      ),
      if (snapshot.weeks.isNotEmpty && !isExam)
        ScheduleWeekStrip(
          weeks: snapshot.weeks,
          selectedWeek: selectedWeek,
          onSelected: selectWeek,
        ),
      if (notice != null) _noticeBanner(),
      if (_localFeedback != null)
        ScheduleLocalFeedback(message: _localFeedback!, error: _localError),
      if (!inlineViewMode) _viewModeSwitch(),
      if (viewMode == ScheduleViewMode.weekGrid ||
          viewMode == ScheduleViewMode.dayList)
        ScheduleCourseBrowser(
          snapshot: snapshot,
          courses: filtered,
          days: days,
          weeks: weeks,
          mode: viewMode,
          search: search,
          searchVisible: searchVisible,
          selectedDay: selectedDay,
          onSelectedDay: (day) => setState(() => selectedDay = day),
          onSearchChanged: (value) => setState(() {
            search = value;
            filter();
          }),
          onCourseTap: showCourse,
          onConflictTap: _showConflictCourses,
          onSwipeWeek: _swipeWeek,
        )
      else if (viewMode == ScheduleViewMode.semester)
        ScheduleSemesterWeeks(weeks: snapshot.weeks, onSelected: selectWeek)
      else
        ScheduleExamList(
          exams: snapshot.exams,
          graduatePortal: _scheduleGraduateTermPattern.hasMatch(
            snapshot.termId.trim(),
          ),
        ),
      SummaryLine(
        isExam ? '考试安排' : '本周课表',
        countSummary,
        icon: CupertinoIcons.calendar,
      ),
    ];
  }

  Widget _viewModeSwitch({bool compact = false}) => ScheduleViewModeSwitch(
    viewMode: viewMode,
    compact: compact,
    onChanged: (value) => setState(() {
      viewMode = value;
      _inspectedCourse = null;
    }),
  );

  void showCourse(ScheduleCourse course) {
    if (isCustomScheduleCourse(course)) {
      final existing = _customCourses
          .where((c) => c.id == course.id)
          .firstOrNull;
      if (existing != null) {
        unawaited(_openCustomCourseEditor(existing: existing));
        return;
      }
    }
    if (DesktopContentScope.canSplit(context)) {
      setState(() => _inspectedCourse = course);
      return;
    }
    final snapshot = data!;
    final week = weeks[snapshot.weekNumber];
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (context) => ScheduleCourseDetailPage(
          course: course,
          termName: terms[snapshot.termId]?.name ?? snapshot.termId,
          weekNumber: snapshot.weekNumber,
          week: week,
          dayTitle: scheduleDayTitle(course.day, week?.startDate),
          onOpenCheckIn: widget.onOpenCheckIn,
        ),
      ),
    );
  }
}
