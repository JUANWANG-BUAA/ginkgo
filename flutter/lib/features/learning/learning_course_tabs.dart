import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'learning_cards.dart';
import 'learning_widgets.dart';

/// Column picker for SPOC courses exposing multiple announcement or assessment
/// sections upstream. Never guesses or selects the first column automatically.
class LearningColumnPicker extends StatelessWidget {
  const LearningColumnPicker({
    super.key,
    required this.title,
    required this.kind,
    required this.selected,
    required this.columns,
    required this.onSelect,
  });

  final String title;
  final String kind;
  final String? selected;
  final RefreshSection<LearningRead<List<LearningColumn>>> columns;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final options =
        columns.value?.data.where((c) => c.kind == kind).toList() ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (columns.value != null && options.isEmpty)
          LearningText('未发现可用$title栏目；不代表没有$title内容'),
        if (options.length > 1 && selected == null)
          LearningText('请选择$title栏目（不自动使用第一项）'),
        for (final c in options.length > 1 ? options : const <LearningColumn>[])
          CupertinoButton(
            key: ValueKey('learning-column-${c.id}'),
            onPressed: () => onSelect(c.id),
            child: Text('${selected == c.id ? '✓ ' : ''}${c.name}'),
          ),
      ],
    );
  }
}

/// Announcements tab card for [LearningCoursePage].
class LearningAnnouncementSection extends StatelessWidget {
  const LearningAnnouncementSection({
    super.key,
    required this.accentColor,
    required this.hasContext,
    required this.supported,
    required this.announcementColumn,
    required this.columns,
    required this.announcements,
    required this.onSelectColumn,
    required this.onRefresh,
    required this.onOpenAnnouncement,
  });

  final Color accentColor;
  final bool hasContext;
  final bool supported;
  final String? announcementColumn;
  final RefreshSection<LearningRead<List<LearningColumn>>> columns;
  final RefreshSection<LearningRead<List<CourseAnnouncement>>> announcements;
  final ValueChanged<String> onSelectColumn;
  final VoidCallback onRefresh;
  final ValueChanged<CourseAnnouncement> onOpenAnnouncement;

  @override
  Widget build(BuildContext context) {
    final count = announcements.value?.data.length;
    final showColumnPicker =
        hasContext &&
        columns.value?.data.where((c) => c.kind == 'announcement').length != 1;
    final showStatus =
        !supported ||
        announcements.loading ||
        announcements.error != null ||
        announcements.value?.stale == true;
    final hideRedundantHeader =
        count == 0 && !showStatus && !showColumnPicker;
    return AppleSection(
      header: hideRedundantHeader
          ? null
          : TodaySectionHeader(
              title: '公告',
              badge: count != null && count > 0 ? '$count 条' : null,
              icon: CupertinoIcons.bell_fill,
              iconColor: accentColor,
            ),
      children: [
        if (showColumnPicker)
          LearningColumnPicker(
            title: '公告',
            kind: 'announcement',
            selected: announcementColumn,
            columns: columns,
            onSelect: onSelectColumn,
          ),
        if (showStatus)
          LearningReadStatus(
            title: '公告',
            section: announcements,
            supported: supported,
            onRefresh: onRefresh,
          ),
        if (announcements.value case final read?) ...[
          if (read.data.isEmpty)
            const AppleEmptyState(
              icon: CupertinoIcons.bell_slash,
              title: '暂无公告',
              description: '当前课程暂未发布教学公告。',
            ),
          for (final a in read.data)
            LearningAnnouncementCard(
              key: ValueKey('learning-announcement-${a.id}'),
              announcement: a,
              onTap: () => onOpenAnnouncement(a),
            ),
        ],
      ],
    );
  }
}

/// Read-only assessments tab card for [LearningCoursePage].
class LearningAssessmentSection extends StatelessWidget {
  const LearningAssessmentSection({
    super.key,
    required this.accentColor,
    required this.hasContext,
    required this.supported,
    required this.assessmentColumn,
    required this.columns,
    required this.assessments,
    required this.onSelectColumn,
    required this.onRefresh,
  });

  final Color accentColor;
  final bool hasContext;
  final bool supported;
  final String? assessmentColumn;
  final RefreshSection<LearningRead<List<LearningColumn>>> columns;
  final RefreshSection<LearningRead<List<CourseAssessment>>> assessments;
  final ValueChanged<String> onSelectColumn;
  final VoidCallback onRefresh;

  String _summary(CourseAssessment item) {
    final parts = <String>[
      if (item.startsAt != null) '开始 ${item.startsAt}',
      if (item.dueAt != null) '截止 ${item.dueAt}',
      if (item.score != null) '成绩 ${item.score}',
    ];
    return parts.isEmpty ? '该测验暂无可用信息' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final count = assessments.value?.data.length;
    final showColumnPicker =
        hasContext &&
        columns.value?.data.where((c) => c.kind == 'assessment').length != 1;
    final showStatus =
        !supported ||
        assessments.loading ||
        assessments.error != null ||
        assessments.value?.stale == true;
    final hideRedundantHeader =
        count == 0 && !showStatus && !showColumnPicker;
    return AppleSection(
      header: hideRedundantHeader
          ? null
          : TodaySectionHeader(
              title: '测验',
              badge: count != null && count > 0 ? '$count 项' : null,
              icon: CupertinoIcons.doc_checkmark_fill,
              iconColor: accentColor,
            ),
      children: [
        if (showColumnPicker)
          LearningColumnPicker(
            title: '测验',
            kind: 'assessment',
            selected: assessmentColumn,
            columns: columns,
            onSelect: onSelectColumn,
          ),
        if (showStatus)
          LearningReadStatus(
            title: '测验',
            section: assessments,
            supported: supported,
            onRefresh: onRefresh,
          ),
        if (assessments.value case final read?) ...[
          if (read.data.isEmpty)
            const AppleEmptyState(
              icon: CupertinoIcons.doc_checkmark,
              title: '暂无测验',
              description: '当前课程暂无在线测验安排。',
            ),
          for (final item in read.data)
            LearningAssessmentCard(
              item: item,
              fallbackSummary: _summary(item),
            ),
        ],
      ],
    );
  }
}
