import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/learning_context.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/learning_ports.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'learning_announcement_page.dart';
import 'learning_cards.dart';
import 'learning_course_tabs.dart';
import 'learning_resource_section.dart';
import 'learning_widgets.dart';

enum LearningCourseTab { resources, announcements, assessments }

class LearningCoursePage extends StatefulWidget {
  const LearningCoursePage({
    super.key,
    required this.course,
    required this.service,
    this.accountId,
    required this.saveFile,
    this.isOwnerCurrent,
  });

  final LearningCourse course;
  final Object service;
  final String? accountId;
  final LearningFileSaver? saveFile;
  final bool Function()? isOwnerCurrent;

  @override
  State<LearningCoursePage> createState() => _LearningCoursePageState();
}

class _LearningCoursePageState extends State<LearningCoursePage> {
  late RefreshSection<LearningRead<List<CourseAnnouncement>>> announcements;
  late RefreshSection<LearningRead<CourseResourcePage>> resources;
  late RefreshSection<LearningRead<List<CourseAssessment>>> assessments;
  late RefreshSection<LearningRead<List<LearningColumn>>> columns;
  String? announcementColumn, assessmentColumn, linkError;
  List<CourseResource> path = [];
  int page = 1, _courseEpoch = 0, _navEpoch = 0;
  String resourceQuery = '';
  LearningCourseTab tab = LearningCourseTab.resources;
  late LearningPorts ports = LearningPorts.resolve(widget.service);

  @override
  void initState() {
    super.initState();
    _attach();
  }

  bool _isCourseCurrent(int courseEpoch) =>
      mounted &&
      courseEpoch == _courseEpoch &&
      (widget.isOwnerCurrent?.call() ?? true);

  bool current(int navEpoch) =>
      mounted &&
      navEpoch == _navEpoch &&
      (widget.isOwnerCurrent?.call() ?? true);

  void _changed() {
    if (mounted) setState(() {});
  }

  void _attach() {
    ports = LearningPorts.resolve(widget.service);
    announcements = RefreshSection()..addListener(_changed);
    resources = RefreshSection()..addListener(_changed);
    assessments = RefreshSection()..addListener(_changed);
    columns = RefreshSection()..addListener(_changed);
    _resources();
    if (ports.context != null) _columns();
  }

  void _detach() {
    announcements.dispose();
    resources.dispose();
    assessments.dispose();
    columns.dispose();
  }

  @override
  void didUpdateWidget(covariant LearningCoursePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.course.id != widget.course.id ||
        oldWidget.accountId != widget.accountId) {
      _courseEpoch++;
      _navEpoch++;
      _detach();
      path = [];
      page = 1;
      resourceQuery = '';
      announcementColumn = null;
      assessmentColumn = null;
      linkError = null;
      tab = LearningCourseTab.resources;
      _attach();
    }
  }

  @override
  void dispose() {
    _courseEpoch++;
    _navEpoch++;
    _detach();
    super.dispose();
  }

  Future<void> _columns({bool force = false}) async {
    final service = widget.service;
    if (service is! CourseLearningContextGateway) return;
    final courseEpoch = _courseEpoch;
    final target = columns;
    await learningRefresh(
      target,
      () => service.learningColumns(widget.course.id, forceRefresh: force),
      force,
    );
    if (!_isCourseCurrent(courseEpoch) || target.error != null) return;
    final rows = target.value?.data ?? [];
    String? selected(String? old, String kind) {
      final options = rows.where((c) => c.kind == kind).toList();
      if (options.any((c) => c.id == old)) return old;
      return options.length == 1 ? options.single.id : null;
    }

    final a = selected(announcementColumn, 'announcement'),
        t = selected(assessmentColumn, 'assessment');
    if (a != announcementColumn) {
      announcements.dispose();
      announcements = RefreshSection()..addListener(_changed);
    }
    if (t != assessmentColumn) {
      assessments.dispose();
      assessments = RefreshSection()..addListener(_changed);
    }
    setState(() {
      announcementColumn = a;
      assessmentColumn = t;
    });
    if (tab == LearningCourseTab.announcements && a != null) {
      await _announcements(force: force);
    }
    if (tab == LearningCourseTab.assessments && t != null) {
      await _assessments(force: force);
    }
  }

  Future<void> _announcements({bool force = false}) {
    final col = announcementColumn;
    final context = ports.context;
    if (context != null) {
      if (col == null) return Future.value();
      return learningRefresh(
        announcements,
        () => context.courseAnnouncementsIn(
          widget.course.id,
          col,
          forceRefresh: force,
        ),
        force,
      );
    }
    final gateway = ports.announcements;
    if (gateway == null) return Future.value();
    return learningRefresh(
      announcements,
      () => gateway.courseAnnouncements(widget.course.id, forceRefresh: force),
      force,
    );
  }

  Future<void> _assessments({bool force = false}) {
    final col = assessmentColumn;
    final context = ports.context;
    if (context != null) {
      if (col == null) return Future.value();
      return learningRefresh(
        assessments,
        () => context.courseAssessmentsIn(
          widget.course.id,
          col,
          forceRefresh: force,
        ),
        force,
      );
    }
    final gateway = ports.assessments;
    if (gateway == null) return Future.value();
    return learningRefresh(
      assessments,
      () => gateway.courseAssessments(widget.course.id, forceRefresh: force),
      force,
    );
  }

  Future<void> _resources({bool force = false}) {
    final ids = path.map((f) => f.id).toList(), p = page;
    final context = ports.context;
    if (context != null) {
      return learningRefresh(
        resources,
        () => context.courseResourcesAt(
          widget.course.id,
          path: ids,
          page: p,
          forceRefresh: force,
        ),
        force,
      );
    }
    final gateway = ports.resources;
    if (gateway == null) return Future.value();
    return learningRefresh(
      resources,
      () => gateway.courseResources(
        widget.course.id,
        folder: ids.isEmpty ? null : ids.single,
        page: p,
        forceRefresh: force,
      ),
      force,
    );
  }

  void _selectTab(LearningCourseTab value) {
    if (tab == value) return;
    setState(() => tab = value);
    if (value == LearningCourseTab.announcements &&
        announcements.value == null &&
        !announcements.loading) {
      _announcements();
    }
    if (value == LearningCourseTab.assessments &&
        assessments.value == null &&
        !assessments.loading) {
      _assessments();
    }
  }

  void _navigate(List<CourseResource> nextPath, int nextPage) {
    _navEpoch++;
    resources.dispose();
    resources = RefreshSection()..addListener(_changed);
    setState(() {
      path = nextPath;
      page = nextPage;
      resourceQuery = '';
    });
    _resources();
  }

  void _selectAnnouncementColumn(String colId) {
    _navEpoch++;
    announcements.dispose();
    announcements = RefreshSection()..addListener(_changed);
    setState(() => announcementColumn = colId);
    _announcements();
  }

  void _selectAssessmentColumn(String colId) {
    _navEpoch++;
    assessments.dispose();
    assessments = RefreshSection()..addListener(_changed);
    setState(() => assessmentColumn = colId);
    _assessments();
  }

  bool get _currentTabBusy => switch (tab) {
    LearningCourseTab.announcements => announcements.loading,
    LearningCourseTab.resources => resources.loading,
    LearningCourseTab.assessments => assessments.loading,
  };

  void _refreshCurrentTab() {
    if (_currentTabBusy) return;
    switch (tab) {
      case LearningCourseTab.announcements:
        _announcements(force: true);
      case LearningCourseTab.resources:
        _resources(force: true);
      case LearningCourseTab.assessments:
        _assessments(force: true);
    }
  }

  void _openAnnouncement(CourseAnnouncement announcement) {
    final navEpoch = _navEpoch;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => LearningAnnouncementPage(
          service: widget.service,
          course: widget.course.id,
          column: announcementColumn,
          announcement: announcement,
          saveFile: widget.saveFile,
          isCurrent: () => current(navEpoch),
        ),
      ),
    );
  }

  Future<void> _showHealth() async {
    final learningContext = ports.context;
    if (learningContext == null) return;
    final courseEpoch = _courseEpoch;
    String content;
    try {
      final health = await learningContext.learningCapabilities(
        widget.course.id,
      );
      const labels = {
        'unknown': '尚未验证',
        'available': '本会话读取成功',
        'authRequired': '需要认证',
        'temporarilyUnavailable': '暂不可用',
        'protocolChanged': '协议或路径已变化',
        'accessDenied': '访问受限',
      };
      content = [
        '栏目：${labels[health.columns] ?? '尚未验证'}',
        '公告：${labels[health.announcements] ?? '尚未验证'}',
        '资料：${labels[health.resources] ?? '尚未验证'}',
        '测验：${labels[health.assessments] ?? '尚未验证'}',
        '资料下载：${labels[health.resourceDownload] ?? '尚未验证'}',
        '公告附件：${labels[health.announcementDownload] ?? '尚未验证'}',
      ].join('\n');
    } catch (_) {
      content = '暂未取得接口状态。';
    }
    if (!mounted || !_isCourseCurrent(courseEpoch)) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('学习接口状态'),
        content: Text(content),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  Future<void> _openSource() async {
    final courseEpoch = _courseEpoch;
    if (!await openSchoolLink(context, widget.course.sourceUrl) &&
        _isCourseCurrent(courseEpoch)) {
      setState(() => linkError = schoolLinkError);
    }
  }

  Future<LearningDownload> _download(CourseResource item) {
    final context = ports.context;
    if (context != null) {
      return context.courseResourceDownloadAt(
        widget.course.id,
        item.id,
        path: path.map((f) => f.id).toList(),
        page: page,
      );
    }
    final gateway = ports.resources;
    if (gateway == null) {
      throw StateError('当前服务不支持资料下载');
    }
    return gateway.courseResourceDownload(
      widget.course.id,
      item.id,
      folder: path.isEmpty ? null : path.single.id,
      page: page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasContext = ports.context != null;
    final courseVisual = spocCourseVisual(widget.course.id, widget.course.name);
    final openSource = httpsUri(widget.course.sourceUrl) != null
        ? _openSource
        : null;
    final items =
        resources.value?.data.items
            .where(
              (f) => f.name.toLowerCase().contains(resourceQuery.toLowerCase()),
            )
            .toList() ??
        [];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('课程详情'),
        previousPageTitle: '学习',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              key: const Key('learning-refresh'),
              padding: EdgeInsets.zero,
              minimumSize: GinkgoButtonTokens.minTarget,
              onPressed: _currentTabBusy ? null : _refreshCurrentTab,
              child: _currentTabBusy
                  ? const CupertinoActivityIndicator(radius: 9)
                  : const Icon(CupertinoIcons.refresh, semanticLabel: '刷新当前页'),
            ),
            if (hasContext) ...[
              const SizedBox(width: GinkgoSpacing.xs),
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: GinkgoButtonTokens.minTarget,
                onPressed: _showHealth,
                child: const Icon(
                  CupertinoIcons.info_circle,
                  semanticLabel: '学习接口状态',
                ),
              ),
            ],
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: DesktopContentScope.desktopInsetFor(context),
          ),
          child: ListView(
            padding: const EdgeInsets.only(
              bottom: GinkgoSpacing.bottomScrollClearance,
            ),
            children: [
              LearningCourseHeroCard(
                course: widget.course,
                onOpenSource: openSource,
              ),
              if (linkError != null) LearningText(linkError!, warning: true),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  GinkgoSpacing.base,
                  GinkgoSpacing.xs,
                  GinkgoSpacing.base,
                  GinkgoSpacing.xs,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<LearningCourseTab>(
                    groupValue: tab,
                    onValueChanged: (value) {
                      if (value != null) _selectTab(value);
                    },
                    children: const {
                      LearningCourseTab.resources: Text('资料'),
                      LearningCourseTab.announcements: Text('公告'),
                      LearningCourseTab.assessments: Text('测验'),
                    },
                  ),
                ),
              ),
              if (tab != LearningCourseTab.resources &&
                  hasContext &&
                  (columns.loading || columns.error != null))
                AppleSection(
                  header: TodaySectionHeader(
                    title: '课程栏目',
                    icon: CupertinoIcons.list_bullet,
                    iconColor: courseVisual.color,
                  ),
                  children: [
                    LearningReadStatus(
                      title: '栏目',
                      section: columns,
                      supported: true,
                      onRefresh: () => _columns(force: true),
                    ),
                  ],
                ),
              if (tab == LearningCourseTab.announcements)
                LearningAnnouncementSection(
                  accentColor: courseVisual.color,
                  hasContext: hasContext,
                  supported: hasContext
                      ? announcementColumn != null
                      : ports.announcements != null,
                  announcementColumn: announcementColumn,
                  columns: columns,
                  announcements: announcements,
                  onSelectColumn: _selectAnnouncementColumn,
                  onRefresh: () => _announcements(force: true),
                  onOpenAnnouncement: _openAnnouncement,
                )
              else if (tab == LearningCourseTab.resources)
                LearningResourceSection(
                  path: path,
                  page: page,
                  items: items,
                  resourceQuery: resourceQuery,
                  resources: resources,
                  supported: hasContext || ports.resources != null,
                  hasContext: hasContext,
                  saveFile: widget.saveFile,
                  contextToken:
                      '${widget.accountId}/${widget.course.id}/${path.map((f) => f.id).join('/')}/$page/$_navEpoch',
                  onQueryChanged: (value) =>
                      setState(() => resourceQuery = value),
                  onNavigate: _navigate,
                  onRefresh: () => _resources(force: true),
                  onDownload: _download,
                  accentColor: courseVisual.color,
                  onOpenSource: openSource,
                  isCurrent: () => current(_navEpoch),
                )
              else
                LearningAssessmentSection(
                  accentColor: courseVisual.color,
                  hasContext: hasContext,
                  supported: hasContext
                      ? assessmentColumn != null
                      : ports.assessments != null,
                  assessmentColumn: assessmentColumn,
                  columns: columns,
                  assessments: assessments,
                  onSelectColumn: _selectAssessmentColumn,
                  onRefresh: () => _assessments(force: true),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
