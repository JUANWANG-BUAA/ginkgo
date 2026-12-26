import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/task_storage_scope.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/top_bounce_scroll_physics.dart';
import 'package:ginkgo_mirror/features/settings/network_diagnostics_page.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/shared/homework_feed.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/query_cache_scope.dart';
import 'package:ginkgo_mirror/shared/school_clock_state.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'today_checkin_section.dart';
import 'today_course_focus.dart';
import 'today_course_section.dart';
import 'today_desktop_board.dart';
import 'today_grade_notice_banner.dart';
import 'today_homework_section.dart';
import 'today_page_actions.dart';
import 'today_page_header.dart';
import 'today_status_strip.dart';
import 'today_tasks_section.dart';
import 'today_exam_section.dart';
import 'today_notices_section.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({
    super.key,
    required this.service,
    required this.fileActions,
    this.verifiedRoute,
    this.accountName,
    this.accountId,
    this.storageRoot,
    this.now,
    this.onOpenFeature,
  });
  final MirrorService service;

  /// The platform actions bound by the composition root.
  final PlatformActions fileActions;
  final VerifiedRouteGateway? verifiedRoute;
  final ValueChanged<String>? onOpenFeature;
  final String? accountName;
  final String? accountId;

  /// Same local task directory used by TasksPage; injectable in tests.
  final String? storageRoot;

  /// An instant, converted to Beijing wall time for presentation.
  final DateTime Function()? now;
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends SchoolClockState<TodayPage> {
  /// Opens the pages the dashboard links to; only one route at a time.
  final navigator = TodayNavigator();

  bool? _active;
  bool _internalRouteInactive = false;
  bool _coursesExpanded = false;
  bool _captivePortal = false;
  bool _examsVisible = false;
  int? _weekNumber;
  String? _lastActiveDate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    final returning = _active == false && active;
    _active = active;
    if (!active && navigator.opening) _internalRouteInactive = true;
    final internalReturn = returning && _internalRouteInactive;
    if (returning) _internalRouteInactive = false;
    if (returning &&
        ((!internalReturn && !navigator.opening) ||
            _lastActiveDate != schoolDateString(_now))) {
      final generation = _generation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _generation && clockActive) {
          setState(() => _gradeNoticeToken++);
          if (_lastActiveDate != schoolDateString(_now)) {
            onClockChanged();
          } else {
            unawaited(_loadTasks(afterEdit: true));
          }
        }
      });
    }
  }

  int _generation = 0;
  int examRefreshToken = 0;
  int _gradeNoticeToken = 0;
  int routeRevision = 0;
  DateTime get _now => todaySchoolNow((widget.now ?? DateTime.now)());
  late RefreshSection<TodayTasksSnapshot> tasks;
  late RefreshSection<TodayResponse> courses;
  late HomeworkFeed homework;
  late RefreshSection<CheckInResponse> checkin;
  TodayResponse? get data => courses.value;
  String? get error => courses.error;
  bool get busy =>
      courses.loading || homework.loading || tasks.loading || checkin.loading;

  @override
  void initState() {
    super.initState();
    _lastActiveDate = schoolDateString(_now);
    _createSection();
  }

  @override
  void onClockChanged({bool resumed = false}) {
    final day = schoolDateString(_now);
    final changed = _lastActiveDate != day;
    final stale = data?.date.isNotEmpty == true && data!.date != day;
    _lastActiveDate = day;
    if (changed) {
      courses.invalidate();
      _weekNumber = null;
      checkin.dispose();
      checkin = RefreshSection<CheckInResponse>()..addListener(_changed);
    }
    if (changed || (resumed && stale && !courses.loading)) {
      // Each section coalesces its own pending refresh. A slow homework
      // request must never prevent today's courses from advancing.
      unawaited(load(force: true, includeCheckIn: false));
    } else {
      _changed();
    }
  }

  void _createSection() {
    _generation++;
    _coursesExpanded = false;
    _examsVisible = false;
    _weekNumber = null;
    tasks = RefreshSection<TodayTasksSnapshot>()..addListener(_changed);
    courses = RefreshSection<TodayResponse>()..addListener(_changed);
    homework = QueryCacheScope.homework(context, widget.service, _changed);
    checkin = RefreshSection<CheckInResponse>()..addListener(_changed);
    load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(TodayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.accountName != widget.accountName ||
        oldWidget.accountId != widget.accountId ||
        oldWidget.storageRoot != widget.storageRoot) {
      tasks.dispose();
      courses.dispose();
      homework.detach(_changed);
      checkin.dispose();
      _createSection();
    }
  }

  @override
  void dispose() {
    _generation++;
    tasks.dispose();
    courses.dispose();
    homework.detach(_changed);
    checkin.dispose();
    super.dispose();
  }

  Future<void> load({bool force = false, bool includeCheckIn = true}) async {
    final day = _lastActiveDate;
    final generation = _generation;
    examRefreshToken++;
    final today = schoolDateString(_now);
    final confirmedNoClassesToday =
        data != null &&
        courses.error == null &&
        data!.date == today &&
        data!.courses.isEmpty;
    final eagerCheckIn =
        force &&
        includeCheckIn &&
        (!confirmedNoClassesToday || checkin.value != null);
    await Future.wait([
      _loadCourses(force: force),
      _loadHomework(force: force),
      _loadTasks(),
      if (eagerCheckIn) _loadCheckIn(force: true),
    ]);
    if (force &&
        includeCheckIn &&
        day == _lastActiveDate &&
        !eagerCheckIn &&
        mounted &&
        generation == _generation &&
        data != null &&
        data!.courses.isNotEmpty) {
      await _loadCheckIn(force: true);
    }
    if (mounted && generation == _generation) {
      setState(() => routeRevision++);
      unawaited(_checkCaptivePortal(generation));
    }
  }

  Future<void> _checkCaptivePortal(int generation) async {
    final probe = widget.fileActions.networkStatus;
    if (probe == null || _errorSections == 0) {
      if (_captivePortal && mounted) setState(() => _captivePortal = false);
      return;
    }
    try {
      final status = await probe();
      if (!mounted || generation != _generation) return;
      final isCaptive = status == 'captivePortal';
      if (isCaptive != _captivePortal) {
        setState(() => _captivePortal = isCaptive);
      }
    } catch (_) {}
  }

  Future<void> _loadCourses({bool force = false}) => courses.refresh(
    () async {
      final result = await widget.service.today(forceRefresh: force);
      final replacesYesterday =
          data?.date != _lastActiveDate && result.date == _lastActiveDate;
      final useFallback =
          result.fetchedAt != null && (data == null || replacesYesterday);
      return SectionResult(
        value: result.failure == null || useFallback ? result : null,
        error: result.failure == null ? null : failureMessage(result.failure),
      );
    },
    fallbackError: '本地服务暂时不可用，请重试',
    force: force,
  );

  Future<void> _loadCheckIn({bool force = false}) => checkin.refresh(
    () async {
      final result = await widget.service.checkin(forceRefresh: force);
      return SectionResult(
        value: result.failure == null || (checkin.value == null && result.stale)
            ? result
            : null,
        error: result.failure == null ? null : failureMessage(result.failure),
        failure: result.failure,
      );
    },
    fallbackError: '签到状态暂时无法读取',
    force: force,
  );

  Future<void> _loadHomework({bool force = false}) =>
      homework.load(context, force: force);

  Future<String> _tasksRoot() async =>
      widget.storageRoot ?? await TaskStorageScope.read(context)();

  Future<void> _loadTasks({bool afterEdit = false}) {
    final service = widget.service;
    return tasks.refresh(
      () async {
        final root = await _tasksRoot();
        final items = await editLocalTasks(service, root: root, action: 'load');
        return SectionResult(value: TodayTasksSnapshot(items, _now));
      },
      fallbackError: '无法读取个人待办，请重试。',
      force: afterEdit,
    );
  }

  Future<void> _openTasks(String? id) {
    final generation = _generation;
    return navigator.openTasks(
      context,
      service: widget.service,
      fileActions: widget.fileActions,
      storageRoot: widget.storageRoot,
      taskId: id,
      isCurrent: () => mounted && generation == _generation,
      reload: () => _loadTasks(afterEdit: true),
      onFailure: (message) {
        tasks.error = message;
        _changed();
      },
    );
  }

  Future<void> _openHomework(HomeworkItem item) {
    final generation = _generation;
    return navigator.openHomework(
      context,
      service: widget.service,
      fileActions: widget.fileActions,
      storageRoot: widget.storageRoot,
      item: item,
      isCurrent: () => mounted && generation == _generation,
      reload: () => _loadTasks(afterEdit: true),
      onFailure: (message) {
        tasks.error = message;
        _changed();
      },
    );
  }

  List<String> get _loadingLabels => [
    if (courses.loading) '今日课表',
    if (homework.loading) '学校作业',
    if (checkin.loading) '课程签到',
  ];

  int get _readySections => [
    courses.value != null && courses.error == null,
    homework.value != null && homework.error == null,
    checkin.value != null && checkin.error == null,
  ].where((ok) => ok).length;

  int get _errorSections => [
    courses.error != null,
    homework.error != null,
    tasks.error != null,
    checkin.error != null,
  ].where((failed) => failed).length;

  void _openDiagnostics() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => NetworkDiagnosticsPage(service: widget.service),
      ),
    );
  }

  bool _isAllQuietToday(
    CourseVisibility? visibility,
    DateTime now,
    TodayHomeworkSummary summary,
  ) => isAllQuietToday(
    now: now,
    errorSections: _errorSections,
    examsVisible: _examsVisible,
    courseData: data,
    homeworkData: homework.value,
    hasOpenHomework: summary.pending.isNotEmpty || summary.unknownCount > 0,
    tasksData: tasks.value,
    checkinData: checkin.value,
    visibility: visibility,
  );

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final dateLabel = todayHeaderDateLabel(now, _weekNumber);
    final horizontalInset = DesktopContentScope.desktopInsetFor(
      context,
      maxWidth: 820.0,
    );
    final bottomClearance =
        GinkgoSpacing.bottomScrollClearance +
        MediaQuery.paddingOf(context).bottom;
    final physics = MediaQuery.disableAnimationsOf(context)
        ? const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics())
        : const AlwaysScrollableScrollPhysics(parent: TopBounceScrollPhysics());

    final visibility = CourseVisibilityScope.of(context);
    final hasCoursesToday = data != null && data!.courses.isNotEmpty;
    // A retained timetable is useful for display, not for excluding new sessions.
    final confirmedSchedule = !courses.loading && error == null;
    final personalCheckIns = TodayCheckInSection.personalCourses(
      checkin.value,
      visibility: visibility,
      homework: homework.value,
      todaySchedule: confirmedSchedule ? data : null,
    );
    final canMatch =
        confirmedSchedule &&
        !checkin.loading &&
        checkin.error == null &&
        checkin.value?.date == data?.date &&
        checkin.value?.stale == false;
    final preview = hasCoursesToday
        ? TodayCoursePreview(
            data!,
            now,
            expanded: _coursesExpanded,
            checkins: canMatch ? personalCheckIns : const [],
          )
        : null;

    final splitDesktop = DesktopContentScope.canSplit(context);
    final open = widget.onOpenFeature;
    final shortcuts = TodayDesktopShortcuts.forPage(context, open);
    final statusStrip = TodayStatusStrip(
      demo: widget.service.isDemo,
      accountId: widget.accountId,
      loadingLabels: _loadingLabels,
      readySections: _readySections,
      errorSections: _errorSections,
      routeRevision: routeRevision,
      captivePortal: _captivePortal,
      onOpenWifiSettings: widget.fileActions.openWifiSettings,
      verifiedRoute:
          widget.verifiedRoute ??
          ServiceCapabilities.resolve(widget.service).verifiedRoute,
      onOpenDiagnostics: _openDiagnostics,
    );
    final courseSection = data == null
        ? TodayCoursePlaceholder(
            loading: courses.loading,
            error: error,
            onRetry: () => _loadCourses(force: true),
          )
        : SectionReveal(
            key: const Key('today-course-content'),
            child: TodayCourseSection(
              data: data!,
              now: now,
              loading: courses.loading,
              error: error,
              expanded: _coursesExpanded,
              onToggleExpanded: () =>
                  setState(() => _coursesExpanded = !_coursesExpanded),
              onRetry: () => _loadCourses(force: true),
              onOpenSchedule: open == null ? null : () => open('schedule'),
              demo: widget.service.isDemo,
              checkinSection: checkin,
              preview: preview,
              onCheckInRetry: () => _loadCheckIn(force: true),
              onOpenCheckIn: () => widget.onOpenFeature?.call('checkin'),
            ),
          );
    final gradeNoticeBanner = TodayGradeNoticeBanner(
      accountId: widget.accountId,
      localStore: widget.service.isDemo
          ? null
          : widget.fileActions.localFeatureStore,
      refreshToken: _gradeNoticeToken,
      onOpenGrades: widget.onOpenFeature == null
          ? null
          : () => widget.onOpenFeature!('grades'),
    );
    final checkInSection = TodayCheckInSection(
      section: checkin,
      now: now,
      hasCoursesToday: hasCoursesToday,
      personal: personalCheckIns,
      handledByCourses: hasCoursesToday,
      fusedCourseIds: preview?.fusedIds ?? const {},
      onRetry: () => _loadCheckIn(force: true),
      onOpen: () => widget.onOpenFeature?.call('checkin'),
    );
    final examSection = TodayExamSection(
      key: ValueKey(_generation),
      service: widget.service,
      now: now,
      refreshToken: examRefreshToken,
      onOpen: widget.onOpenFeature,
      onVisibilityChanged: (visible) {
        if (_examsVisible != visible && mounted) {
          setState(() => _examsVisible = visible);
        }
      },
      onWeekNumberChanged: (week) {
        if (_weekNumber != week && mounted) {
          setState(() => _weekNumber = week);
        }
      },
    );
    final homeworkSummary = TodayHomeworkSummary(
      homework.value,
      visibility,
      now,
    );
    final taskGroups = tasks.value?.agenda.at(now);
    final taskDeadline = taskGroups?.nextDeadline;
    final homeworkDeadline = homeworkCutoff(
      homeworkSummary.pending.firstOrNull?.dueAt,
    );
    watchSchoolClock(
      now,
      deadline:
          homeworkDeadline == null ||
              (taskDeadline != null && taskDeadline.isBefore(homeworkDeadline))
          ? taskDeadline
          : homeworkDeadline,
    );
    final homeworkSection = TodayHomeworkSection(
      summary: homeworkSummary,
      section: homework,
      now: now,
      onOpenItem: _openHomework,
      onRetry: () => _loadHomework(force: true),
      onOpen: widget.onOpenFeature == null
          ? null
          : () => widget.onOpenFeature!('homework'),
    );
    final tasksSection = TodayTasksSection(
      section: tasks,
      groups: taskGroups,
      now: now,
      visibleHomeworkIds: homeworkSummary.visible
          .map((item) => item.id)
          .toSet(),
      onRetry: _loadTasks,
      onOpen: _openTasks,
    );
    final allQuiet = _isAllQuietToday(visibility, now, homeworkSummary);
    final allQuietView = TodayAllQuietView(now: now, refreshing: busy);

    return PageRefreshShortcut(
      onRefresh: busy ? null : () => load(force: true),
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
          context,
        ),
        child: CustomScrollView(
          key: const Key('today-scroll'),
          physics: physics,
          slivers: [
            TodayPageHeader(
              title: '今天',
              dateLabel: dateLabel,
              shortcuts: shortcuts.header,
              busy: busy,
              onRefresh: () => load(force: true),
            ),
            CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
            if (shortcuts.body != null)
              SliverToBoxAdapter(child: shortcuts.body),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: horizontalInset),
              sliver: SliverList.list(
                children: [
                  if (splitDesktop)
                    TodayDesktopBoard(
                      statusStrip: statusStrip,
                      gradeNoticeBanner: gradeNoticeBanner,
                      courseSection: courseSection,
                      homeworkSection: homeworkSection,
                      checkInSection: checkInSection,
                      examSection: examSection,
                      tasksSection: tasksSection,
                      allQuiet: allQuiet,
                      allQuietView: allQuietView,
                      onOpenFeature: widget.onOpenFeature,
                    )
                  else ...[
                    TodayDateContext(label: dateLabel),
                    statusStrip,
                    courseSection,
                    gradeNoticeBanner,
                    checkInSection,
                    examSection,
                    homeworkSection,
                    tasksSection,
                    if (allQuiet) allQuietView,
                  ],
                  if (!splitDesktop && widget.onOpenFeature != null)
                    if (ServiceCapabilities.resolve(widget.service)
                            .departmentNotices
                        case final boards?)
                      TodayNoticesSection(
                        news: widget.service,
                        departments: boards,
                        now: now,
                        refreshToken: examRefreshToken,
                        open: () => widget.onOpenFeature!('notices'),
                      ),
                  SizedBox(height: bottomClearance),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
