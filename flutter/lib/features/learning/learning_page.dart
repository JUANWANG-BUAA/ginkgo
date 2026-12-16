import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/learning_ports.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'learning_cards.dart';
import 'learning_course_page.dart';
import 'learning_widgets.dart';

class LearningPage extends StatefulWidget {
  const LearningPage({
    super.key,
    required this.service,
    this.accountId,
    required this.fileActions,
  });

  final Object service;
  final String? accountId;

  /// The platform actions bound by the composition root.
  final PlatformActions fileActions;

  @override
  State<LearningPage> createState() => _LearningPageState();
}

class _TermGroup {
  const _TermGroup({
    required this.key,
    required this.label,
    required this.sortRank,
    required this.courses,
  });

  final String key;
  final String label;
  final int sortRank;
  final List<LearningCourse> courses;
}

class _LearningPageState extends State<LearningPage> {
  late RefreshSection<LearningRead<List<LearningCourse>>> courses;
  String query = '';
  int epoch = 0;
  bool _archivesExpanded = false;

  static final _termRankPattern = RegExp(r'^(\d{4})-(\d{4})-?([123])$');

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    courses = RefreshSection()..addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load({bool force = false}) {
    final gateway = LearningPorts.resolve(widget.service).courses;
    if (gateway == null) return Future.value();
    return learningRefresh(
      courses,
      () => gateway.learningCourses(forceRefresh: force),
      force,
    );
  }

  @override
  void didUpdateWidget(covariant LearningPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.accountId != widget.accountId) {
      epoch++;
      query = '';
      _archivesExpanded = false;
      courses.dispose();
      _attach();
    }
  }

  @override
  void dispose() {
    epoch++;
    courses.dispose();
    super.dispose();
  }

  int _termSortRank(String rawKey) {
    if (rawKey.isEmpty) return -1;
    final match = _termRankPattern.firstMatch(rawKey);
    if (match == null) return 0;
    final startYear = int.tryParse(match.group(1)!) ?? 0;
    final term = int.tryParse(match.group(3)!) ?? 0;
    return startYear * 10 + term;
  }

  String _compactTermLabel(String rawKey) {
    final match = _termRankPattern.firstMatch(rawKey.trim());
    if (match == null) return formatSchoolTerm(rawKey);
    final startYear = int.tryParse(match.group(1)!);
    final endYear = int.tryParse(match.group(2)!);
    final season = switch (match.group(3)!) {
      '1' => '秋季',
      '2' => '春季',
      '3' => '夏季',
      _ => '',
    };
    if (startYear == null || endYear == null || season.isEmpty) {
      return formatSchoolTerm(rawKey);
    }
    final displayYear = match.group(3) == '1' ? startYear : endYear;
    return '$displayYear $season';
  }

  List<_TermGroup> _groupByTerm(List<LearningCourse> rows) {
    final buckets = <String, List<LearningCourse>>{};
    for (final course in rows) {
      final raw = course.term?.trim() ?? '';
      final normalized = _termRankPattern.firstMatch(raw);
      final key = normalized != null
          ? '${normalized.group(1)}-${normalized.group(2)}${normalized.group(3)}'
          : raw;
      buckets.putIfAbsent(key, () => []).add(course);
    }
    final groups = <_TermGroup>[
      for (final entry in buckets.entries)
        _TermGroup(
          key: entry.key,
          label: entry.key.isEmpty ? '在修课程' : formatSchoolTerm(entry.key),
          sortRank: _termSortRank(entry.key),
          courses: entry.value,
        ),
    ];
    groups.sort((a, b) {
      final cmp = b.sortRank.compareTo(a.sortRank);
      if (cmp != 0) return cmp;
      return b.key.compareTo(a.key);
    });
    return groups;
  }

  void _openCourse(LearningCourse course) {
    final e = epoch;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => LearningCoursePage(
          course: course,
          service: widget.service,
          accountId: widget.accountId,
          saveFile: widget.fileActions.learningFileSaver,
          isOwnerCurrent: () => mounted && e == epoch,
        ),
      ),
    );
  }

  Widget _buildTermSection(_TermGroup group, {bool isPrimary = false}) =>
      AppleSection(
        header: TodaySectionHeader(
          title: group.label,
          badge: '${group.courses.length} 门',
          icon: isPrimary
              ? CupertinoIcons.calendar
              : CupertinoIcons.archivebox_fill,
          iconColor: isPrimary
              ? GinkgoColors.accent
              : CupertinoColors.secondaryLabel,
        ),
        children: [
          for (final course in group.courses)
            LearningCourseCard(
              key: ValueKey('learning-course-${course.id}'),
              course: course,
              onTap: () => _openCourse(course),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final lowerQuery = query.toLowerCase();
    final rows =
        courses.value?.data.where((c) {
          if (lowerQuery.isEmpty) return true;
          final formattedTerm = formatSchoolTerm(c.term);
          return '${c.name} ${c.teacher ?? ''} ${c.term ?? ''} $formattedTerm'
              .toLowerCase()
              .contains(lowerQuery);
        }).toList() ??
        [];

    final groups = _groupByTerm(rows);
    final currentGroup = groups.isNotEmpty ? groups.first : null;
    final archivedGroups = groups.length > 1
        ? groups.sublist(1)
        : const <_TermGroup>[];
    final archivedCount = archivedGroups.fold<int>(
      0,
      (sum, g) => sum + g.courses.length,
    );
    final showArchives = _archivesExpanded || lowerQuery.isNotEmpty;
    final latestCompactTerm = groups
        .where((g) => g.key.isNotEmpty)
        .map((g) => _compactTermLabel(g.key))
        .firstOrNull;

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: DesktopContentScope.desktopInsetFor(context),
          ),
          child: CustomScrollView(
            key: const Key('learning-scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              ApplePageHeader(
                largeTitle: const Text('SPOC 学习'),
                section: '学业',
                subtitle: '只读查看课程公告、资料与测验信息',
                icon: CupertinoIcons.book_circle,
                trailing: AppleToolbarButton(
                  label: '刷新课程',
                  busy: courses.loading,
                  onPressed:
                      LearningPorts.resolve(widget.service).courses != null &&
                          !courses.loading
                      ? () => _load(force: true)
                      : null,
                  child: courses.loading
                      ? const GinkgoActivity(size: 17)
                      : const Icon(CupertinoIcons.refresh),
                ),
              ),
              CupertinoSliverRefreshControl(onRefresh: () => _load(force: true)),
              if (courses.value?.data.isNotEmpty == true)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GinkgoSpacing.pageInset,
                      GinkgoSpacing.sm,
                      GinkgoSpacing.pageInset,
                      GinkgoSpacing.xs,
                    ),
                    child: CupertinoSearchTextField(
                      key: ValueKey('learning-search-$epoch'),
                      placeholder: '搜索已加载课程、教师或学期',
                      onChanged: (v) => setState(() => query = v.trim()),
                    ),
                  ),
                ),
              if (widget.service is! LearningCourseGateway)
                const SliverToBoxAdapter(
                  child: AppleSection(
                    children: [LearningText('当前服务暂不支持课程')],
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: SectionFeedback(
                    loading: courses.loading,
                    label: '正在读取课程…',
                    hasData: courses.value != null,
                    error: courses.error,
                    onRetry: () => _load(force: true),
                  ),
                ),
              if (courses.value != null)
                SliverToBoxAdapter(
                  child: SummaryStrip(
                    items: [
                      SummaryItem(
                        lowerQuery.isEmpty ? '已加载课程' : '匹配课程',
                        '${rows.length} 门',
                        icon: CupertinoIcons.book_circle,
                        tone: StatusTone.accent,
                      ),
                      if (latestCompactTerm != null)
                        SummaryItem(
                          '当前学期',
                          latestCompactTerm,
                          icon: CupertinoIcons.calendar,
                        ),
                    ],
                  ),
                ),
              if (courses.value != null && rows.isEmpty)
                SliverToBoxAdapter(
                  child: AppleSection(
                    children: [
                      AppleEmptyState(
                        icon: CupertinoIcons.book,
                        title: lowerQuery.isEmpty ? '暂无课程' : '没有匹配的已加载课程',
                        description: lowerQuery.isEmpty
                            ? '当前学期暂无已开放的 SPOC 课程记录。'
                            : '请尝试更换课程名、教师或学期关键词。',
                      ),
                    ],
                  ),
                ),
              if (currentGroup != null)
                SliverToBoxAdapter(
                  child: _buildTermSection(currentGroup, isPrimary: true),
                ),
              if (archivedGroups.isNotEmpty) ...[
                if (lowerQuery.isEmpty)
                  SliverToBoxAdapter(
                    child: AppleSection(
                      children: [
                        AppleListTile(
                          key: const Key('learning-archive-toggle'),
                  leading: GinkgoIconTile(
                    icon: CupertinoIcons.archivebox_fill,
                    size: GinkgoIconTokens.md,
                    iconSize: GinkgoIconTokens.glyphMd,
                    color: GinkgoColors.statusInactive,
                  ),
                          title: const Text('往期学期'),
                          subtitle: Text(
                            '${archivedGroups.length} 个学期 · $archivedCount 门课程',
                          ),
                          trailing: Icon(
                            showArchives
                                ? CupertinoIcons.chevron_up
                                : CupertinoIcons.chevron_down,
                            size: GinkgoIconTokens.glyphSm,
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                          ),
                          onTap: () => setState(
                            () => _archivesExpanded = !_archivesExpanded,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (showArchives)
                  for (final group in archivedGroups)
                    SliverToBoxAdapter(child: _buildTermSection(group)),
              ],
              const SliverToBoxAdapter(
                child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
