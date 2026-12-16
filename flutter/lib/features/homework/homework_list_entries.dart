import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

/// Flattened lazy row entry consumed by [SliverList.builder] on [HomeworkPage].
sealed class HomeworkRowEntry {
  const HomeworkRowEntry();
}

class HomeworkGroupHeaderEntry extends HomeworkRowEntry {
  const HomeworkGroupHeaderEntry({
    required this.title,
    required this.badge,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final String badge;
  final IconData icon;
  final Color iconColor;
}

class HomeworkItemEntry extends HomeworkRowEntry {
  const HomeworkItemEntry({
    required this.item,
    required this.isFirst,
    required this.isLast,
    this.emphasized = false,
    this.showCourseSubtitle = true,
  });

  final HomeworkItem item;
  final bool isFirst;
  final bool isLast;
  final bool emphasized;
  final bool showCourseSubtitle;
}

class HomeworkArchiveToggleEntry extends HomeworkRowEntry {
  const HomeworkArchiveToggleEntry({
    required this.title,
    required this.subtitle,
    required this.expanded,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
  });

  final String title;
  final String subtitle;
  final bool expanded;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
}

class _HomeworkGroup {
  const _HomeworkGroup({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.items,
    this.emphasizeFirst = false,
    this.showCourseSubtitle = true,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final List<HomeworkItem> items;
  final bool emphasizeFirst;
  final bool showCourseSubtitle;
}

void _appendGroupEntries(
  List<HomeworkRowEntry> out,
  _HomeworkGroup group, {
  required DateTime clock,
}) {
  if (group.items.isEmpty) return;
  out.add(
    HomeworkGroupHeaderEntry(
      title: group.title,
      badge: '${group.items.length} 项',
      icon: group.icon,
      iconColor: group.iconColor,
    ),
  );
  for (var i = 0; i < group.items.length; i++) {
    final item = group.items[i];
    final due = todayDue(item.dueAt);
    final urgent =
        group.emphasizeFirst &&
        i == 0 &&
        due != null &&
        due.difference(clock).inHours < 72;
    out.add(
      HomeworkItemEntry(
        item: item,
        isFirst: i == 0,
        isLast: i == group.items.length - 1,
        emphasized: urgent,
        showCourseSubtitle: group.showCourseSubtitle,
      ),
    );
  }
}

/// Groups visible assignments into scannable sections and archive toggles
/// while keeping lazy sliver virtualization intact for large course lists.
List<HomeworkRowEntry> buildHomeworkRowEntries({
  required List<HomeworkItem> visible,
  required int filter,
  required bool hasSearch,
  required DateTime clock,
  required bool olderOverdueExpanded,
  required VoidCallback? onToggleOlderOverdue,
  required bool allSubmittedExpanded,
  required VoidCallback? onToggleAllSubmitted,
}) {
  final out = <HomeworkRowEntry>[];
  if (visible.isEmpty) return out;

  if (filter == 0) {
    final soon = <HomeworkItem>[];
    final later = <HomeworkItem>[];
    for (final item in visible) {
      final due = todayDue(item.dueAt);
      if (due != null && due.difference(clock).inDays < 7) {
        soon.add(item);
      } else {
        later.add(item);
      }
    }
    _appendGroupEntries(
      out,
      _HomeworkGroup(
        title: '近期截止（7 天内）',
        icon: CupertinoIcons.flame_fill,
        iconColor: AppleDesign.statusPending,
        items: soon,
        emphasizeFirst: true,
      ),
      clock: clock,
    );
    _appendGroupEntries(
      out,
      _HomeworkGroup(
        title: soon.isNotEmpty ? '后续待交' : '待提交作业',
        icon: CupertinoIcons.calendar,
        iconColor: GinkgoColors.accent,
        items: later,
      ),
      clock: clock,
    );
    return out;
  }

  if (filter == 2) {
    final recent = <HomeworkItem>[];
    final older = <HomeworkItem>[];
    for (final item in visible) {
      final due = todayDue(item.dueAt);
      if (due != null && clock.difference(due).inDays <= 7) {
        recent.add(item);
      } else {
        older.add(item);
      }
    }
    sortHomeworkByDue(recent);
    final recentReversed = recent.reversed.toList();
    sortHomeworkByDue(older);
    final olderReversed = older.reversed.toList();

    _appendGroupEntries(
      out,
      _HomeworkGroup(
        title: '近 7 天截止',
        icon: CupertinoIcons.exclamationmark_circle_fill,
        iconColor: AppleDesign.statusDanger,
        items: recentReversed,
      ),
      clock: clock,
    );
    if (olderReversed.isNotEmpty) {
      final canCollapse =
          !hasSearch &&
          recentReversed.isNotEmpty &&
          olderReversed.length > 5 &&
          onToggleOlderOverdue != null;
      final showItems = !canCollapse || olderOverdueExpanded;
      if (canCollapse) {
        out.add(
          HomeworkArchiveToggleEntry(
            title: olderOverdueExpanded ? '收起更早归档' : '更早归档 · 查看全部',
            subtitle: '${olderReversed.length} 项较早截止未交作业',
            expanded: olderOverdueExpanded,
            isFirst: true,
            isLast: !showItems,
            onToggle: onToggleOlderOverdue,
          ),
        );
        if (showItems) {
          for (var i = 0; i < olderReversed.length; i++) {
            out.add(
              HomeworkItemEntry(
                item: olderReversed[i],
                isFirst: false,
                isLast: i == olderReversed.length - 1,
              ),
            );
          }
        }
      } else {
        _appendGroupEntries(
          out,
          _HomeworkGroup(
            title: recentReversed.isNotEmpty ? '更早截止' : '已截止未交',
            icon: CupertinoIcons.archivebox_fill,
            iconColor: AppleDesign.statusDanger,
            items: olderReversed,
          ),
          clock: clock,
        );
      }
    }
    return out;
  }

  if (filter == 1) {
    final byCourse = <String, List<HomeworkItem>>{};
    for (final item in visible) {
      byCourse.putIfAbsent(item.courseName, () => []).add(item);
    }
    for (final entry in byCourse.entries) {
      final items = List<HomeworkItem>.of(entry.value);
      sortHomeworkByDue(items);
      final ordered = items.reversed.toList();
      final visual = spocCourseVisual(
        ordered.first.courseId ?? '',
        entry.key,
      );
      _appendGroupEntries(
        out,
        _HomeworkGroup(
          title: entry.key,
          icon: visual.icon,
          iconColor: visual.color,
          items: ordered,
          showCourseSubtitle: false,
        ),
        clock: clock,
      );
    }
    return out;
  }

  if (filter == 4) {
    _appendGroupEntries(
      out,
      _HomeworkGroup(
        title: '待确认状态',
        icon: CupertinoIcons.question_circle_fill,
        iconColor: AppleDesign.statusUncertain,
        items: visible,
      ),
      clock: clock,
    );
    return out;
  }

  final pending = <HomeworkItem>[];
  final overdue = <HomeworkItem>[];
  final unknown = <HomeworkItem>[];
  final submitted = <HomeworkItem>[];
  for (final item in visible) {
    switch (item.status) {
      case HomeworkStatus.pending:
        if (isHomeworkOverdue(item.dueAt, clock)) {
          overdue.add(item);
        } else {
          pending.add(item);
        }
      case HomeworkStatus.unknown:
        unknown.add(item);
      case HomeworkStatus.submitted:
        submitted.add(item);
    }
  }
  sortHomeworkByDue(pending);
  _appendGroupEntries(
    out,
    _HomeworkGroup(
      title: '待提交',
      icon: CupertinoIcons.clock_fill,
      iconColor: AppleDesign.statusPending,
      items: pending,
      emphasizeFirst: true,
    ),
    clock: clock,
  );
  _appendGroupEntries(
    out,
    _HomeworkGroup(
      title: '已截止（未交）',
      icon: CupertinoIcons.exclamationmark_circle_fill,
      iconColor: AppleDesign.statusDanger,
      items: overdue,
    ),
    clock: clock,
  );
  _appendGroupEntries(
    out,
    _HomeworkGroup(
      title: '待确认',
      icon: CupertinoIcons.question_circle_fill,
      iconColor: AppleDesign.statusUncertain,
      items: unknown,
    ),
    clock: clock,
  );
  if (submitted.isNotEmpty) {
    final canCollapse =
        !hasSearch && visible.length > 8 && onToggleAllSubmitted != null;
    if (canCollapse) {
      out.add(
        HomeworkGroupHeaderEntry(
          title: '已提交归档',
          badge: '${submitted.length} 项',
          icon: CupertinoIcons.check_mark_circled_solid,
          iconColor: AppleDesign.statusSuccess,
        ),
      );
      out.add(
        HomeworkArchiveToggleEntry(
          title: allSubmittedExpanded ? '收起已提交归档' : '查看已提交归档',
          subtitle: '${submitted.length} 项已完成作业',
          expanded: allSubmittedExpanded,
          isFirst: true,
          isLast: !allSubmittedExpanded,
          onToggle: onToggleAllSubmitted,
        ),
      );
      if (allSubmittedExpanded) {
        for (var i = 0; i < submitted.length; i++) {
          out.add(
            HomeworkItemEntry(
              item: submitted[i],
              isFirst: false,
              isLast: i == submitted.length - 1,
            ),
          );
        }
      }
    } else {
      _appendGroupEntries(
        out,
        _HomeworkGroup(
          title: '已提交归档',
          icon: CupertinoIcons.check_mark_circled_solid,
          iconColor: AppleDesign.statusSuccess,
          items: submitted,
        ),
        clock: clock,
      );
    }
  }
  return out;
}
