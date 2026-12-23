import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/task_agenda.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'today_action_row.dart';

import 'today_presentation.dart';

class TodayTasksSnapshot {
  TodayTasksSnapshot(this.items, this.loadedAt) : agenda = TaskAgenda(items);
  final TaskAgenda agenda;
  final List<LocalTaskRecord> items;
  final DateTime loadedAt;
}

class TodayTasksSection extends StatelessWidget {
  const TodayTasksSection({
    super.key,
    required this.section,
    required this.now,
    required this.onRetry,
    required this.onOpen,
    this.visibleHomeworkIds = const {},
    this.groups,
  });
  final RefreshSection<TodayTasksSnapshot> section;
  final DateTime now;
  final VoidCallback onRetry;
  final ValueChanged<String?> onOpen;
  final Set<String> visibleHomeworkIds;
  final TaskGroups? groups;

  @override
  Widget build(BuildContext context) {
    final data = section.value;
    final agenda = data?.agenda;
    final count = agenda?.pendingCount ?? 0;
    final completed = agenda?.completed.length ?? 0;
    if (data != null && count == 0 && section.error == null) {
      return const SizedBox.shrink();
    }

    // Deduplicate only the preview. The badge always counts the full local list.
    final pending =
        (groups ?? agenda?.at(now))?.pending ?? const <LocalTaskRecord>[];
    bool linked(LocalTaskRecord task) =>
        visibleHomeworkIds.contains(task.sourceAssignmentId);
    final linkedCount = visibleHomeworkIds.isEmpty
        ? 0
        : pending.where(linked).length;
    final visible = pending.where((task) => !linked(task)).take(3).toList();
    final remaining = count - linkedCount - visible.length;

    return TodayVisualSection(
      key: const Key('today-tasks'),
      header: TodaySectionHeader(
        icon: CupertinoIcons.checkmark_square_fill,
        title: '个人待办',
        badge: count > 0 ? '$count 项未完成' : null,
        actionLabel: '全部',
        onAction: () => onOpen(null),
      ),
      children: [
        if (section.loading || section.error != null)
          SectionFeedback(
            loading: section.loading,
            label: data == null ? '正在读取个人待办…' : '正在更新个人待办…',
            hasData: data != null,
            quietWhenRefreshing: true,
            error: section.error,
            onRetry: onRetry,
          ),
        if (data != null) ...[
          if (count == 0)
            TodayActionRow(
              key: const Key('today-open-tasks'),
              summary: true,
              title: section.error != null ? '待办状态尚未确认' : '当前没有未完成待办',
              subtitle: section.error != null
                  ? '显示上次读取结果，请重试确认。'
                  : '打开待办，查看已完成事项',
              onTap: () => onOpen(null),
            ),
          if (count > 0 && section.error != null)
            const TodayActionRow(
              summary: true,
              title: '保留上次读取的待办',
              subtitle: '显示上次读取结果，请重试确认。',
            ),
          for (final (index, task) in visible.indexed) ...[
            if (index > 0 || (count > 0 && section.error != null))
              const TodayVisualDivider(),
            _row(context, task, isPriority: index == 0),
          ],
          if (remaining > 0) ...[
            const TodayVisualDivider(),
            TodayActionRow(
              summary: true,
              title: '另有 $remaining 项未完成',
              onTap: () => onOpen(null),
            ),
          ],
          if (linkedCount > 0) ...[
            if (visible.isNotEmpty || section.error != null)
              const TodayVisualDivider(),
            TodayActionRow(
              key: const Key('today-tasks-linked-note'),
              summary: true,
              title: visible.isEmpty
                  ? '$linkedCount 项来自学校作业'
                  : '另有 $linkedCount 项来自学校作业',
              subtitle: '已在学校作业区显示，不在此重复；可在待办页查看',
              onTap: () => onOpen(null),
            ),
          ],
          if (completed > 0) ...[
            const TodayVisualDivider(),
            TodayActionRow(
              summary: true,
              title: '已完成 $completed 项',
              onTap: () => onOpen(null),
            ),
          ],
        ],
        if (data == null && !section.loading)
          TodayActionRow(title: '打开个人待办', onTap: () => onOpen(null)),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    LocalTaskRecord task, {
    bool isPriority = false,
  }) {
    final hasDue = task.due.trim().isNotEmpty;
    final status = _taskStatus(task);
    final tint = hasDue
        ? homeworkDeadlineTint(task.due, now)
        : AppleDesign.statusInactive;
    return GinkgoProgressiveRow(
      key: Key('today-task-${task.id}'),
      emphasized: isPriority,
      title: task.title,
      badgeLabel: status,
      badgeIcon: hasDue
          ? CupertinoIcons.clock_fill
          : CupertinoIcons.checkmark_square_fill,
      accent: tint,
      subtitle: task.sourceAssignmentId == null ? '个人事项' : '本机待办 · 来自学校作业',
      onTap: () => onOpen(task.id),
    );
  }

  String _taskStatus(LocalTaskRecord task) {
    if (task.due.trim().isEmpty) return '无截止时间';
    return homeworkCompactDeadline(task.due, now);
  }
}
