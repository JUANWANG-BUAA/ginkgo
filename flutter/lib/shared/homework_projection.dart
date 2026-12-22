import 'package:ginkgo_mirror/application/contracts.dart' show HomeworkItem;
import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/school_rules.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
export 'package:ginkgo_mirror/shared/homework_visibility.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

/// Classify a homework deadline against Beijing wall clock time.
///
/// Follows the specification in docs/NEXT-STAGE-PLAN-2026-10-23.md:
/// - Undated: null or empty
/// - Date-only YYYY-MM-DD: deadline is the end of that day (next-day 00:00:00 is exclusive upper bound)
/// - Exact timestamp: overdue when beijing_now >= deadline
/// - Invalid: malformed or impossible calendar date/time (kept distinct, never coerced to today or overdue)
HomeworkDeadlineStatus classifyHomeworkDeadline(
  String? dueAt, [
  DateTime? beijingNow,
]) => schoolRules.homeworkDeadline(
  dueAt,
  beijingNow ?? todaySchoolNow(DateTime.now()),
);

/// Helper to test if a deadline is strictly classified as overdue.
bool isHomeworkOverdue(String? dueAt, [DateTime? beijingNow]) =>
    classifyHomeworkDeadline(dueAt, beijingNow) ==
    HomeworkDeadlineStatus.overdue;

/// Exclusive boundary for presentation updates only. The domain classifies
/// the actual status, including dates with no time and invalid timestamps.
DateTime? homeworkCutoff(String? dueAt) {
  final text = dueAt?.trim() ?? '';
  return todayDate(text)?.add(const Duration(days: 1)) ??
      parseSchoolTimestamp(text);
}

bool isHomeworkMidnight(DateTime instant) =>
    instant.hour == 0 && instant.minute == 0 && instant.second == 0;

String _clock(DateTime instant) {
  String two(int n) => n.toString().padLeft(2, '0');
  final time = '${two(instant.hour)}:${two(instant.minute)}';
  return instant.second == 0 ? time : '$time:${two(instant.second)}';
}

/// Preserve the actual cutoff, including nonzero seconds, on all homework
/// surfaces. Courses and other services keep their own time formatting.
String homeworkTimestampLabel(String? dueAt) {
  final instant = parseSchoolTimestamp(dueAt);
  if (instant == null) return schoolTimestampLabel(dueAt);
  final month = instant.month.toString().padLeft(2, '0');
  final day = instant.day.toString().padLeft(2, '0');
  return '$month月$day日 ${_clock(instant)}';
}

String _lastHour(Duration remaining, String prefix) =>
    remaining.inMinutes < 1 ? '不足 1 分钟' : '$prefix ${remaining.inMinutes} 分钟';

String? homeworkRelativeDeadline(String? dueAt, [DateTime? beijingNow]) {
  final text = dueAt?.trim() ?? '';
  if (text.isEmpty) return null;

  final now = beijingNow ?? todaySchoolNow(DateTime.now());
  final status = classifyHomeworkDeadline(text, now);

  if (status == HomeworkDeadlineStatus.invalid ||
      status == HomeworkDeadlineStatus.undated) {
    return null;
  }

  final dateOnly = todayDate(text);
  if (dateOnly != null) {
    final exclusiveUpperBound = dateOnly.add(const Duration(days: 1));
    if (status == HomeworkDeadlineStatus.overdue) {
      final diff = now.difference(exclusiveUpperBound);
      final days = diff.inDays + 1;
      return '已超期 $days 天';
    } else {
      final diff = exclusiveUpperBound.difference(now);
      if (diff.inHours == 0) return '今天内截止（${_lastHour(diff, '还剩')}）';
      final days = diff.inDays;
      final hours = diff.inHours % 24;
      return days > 0
          ? (hours > 0 ? '还剩 $days 天 $hours 小时' : '还剩 $days 天')
          : '今天内截止（还剩 $hours 小时）';
    }
  }

  final instant = parseSchoolTimestamp(text);
  if (instant == null) return null;

  final isMidnight = isHomeworkMidnight(instant);
  final midnightNote = isMidnight
      ? '即${schoolWeekdays[instant.subtract(const Duration(days: 1)).weekday - 1]}晚前'
      : '';

  if (status == HomeworkDeadlineStatus.overdue) {
    final diff = now.difference(instant);
    final days = diff.inDays;
    final hours = diff.inHours;
    final overdueDesc = days > 0
        ? '已超期 $days 天'
        : (hours > 0 ? '已超期 $hours 小时' : '刚截止');
    return midnightNote.isNotEmpty
        ? '$midnightNote · $overdueDesc'
        : overdueDesc;
  } else {
    final diff = instant.difference(now);
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;
    final remaining = days > 0
        ? (hours > 0 ? '还剩 $days 天 $hours 小时' : '还剩 $days 天')
        : (hours > 0
              ? '还剩 $hours 小时${minutes > 0 ? ' $minutes 分' : ''}'
              : _lastHour(diff, '还剩'));
    return midnightNote.isNotEmpty ? '$midnightNote · $remaining' : remaining;
  }
}

/// Compact date and countdown for local tasks on the Today page.
String homeworkCompactDeadline(String? dueAt, [DateTime? beijingNow]) {
  final text = dueAt?.trim() ?? '';
  if (text.isEmpty) return '截止时间待确认';

  final now = beijingNow ?? todaySchoolNow(DateTime.now());
  final status = classifyHomeworkDeadline(text, now);

  if (status == HomeworkDeadlineStatus.invalid) {
    return '时间待确认 · $text';
  }

  final dateOnly = todayDate(text);
  if (dateOnly != null) {
    final exclusiveUpperBound = dateOnly.add(const Duration(days: 1));
    if (status == HomeworkDeadlineStatus.overdue) {
      final diff = now.difference(exclusiveUpperBound);
      final days = diff.inDays + 1;
      return '已截止 · 超期 $days 天';
    } else {
      final diff = exclusiveUpperBound.difference(now);
      final days = diff.inDays;
      final hours = diff.inHours % 24;
      final remaining = days > 0
          ? (hours > 0 ? '剩 $days天$hours时' : '剩 $days 天')
          : hours > 0
          ? '剩 $hours 小时'
          : _lastHour(diff, '剩');
      final isToday =
          dateOnly.year == now.year &&
          dateOnly.month == now.month &&
          dateOnly.day == now.day;
      return isToday
          ? '今天截止 · $remaining'
          : '${dateOnly.month}/${dateOnly.day} 当天截止 · $remaining';
    }
  }

  final instant = parseSchoolTimestamp(text);
  if (instant == null) return text;

  if (status == HomeworkDeadlineStatus.overdue) {
    final diff = now.difference(instant);
    final days = diff.inDays;
    final hours = diff.inHours;
    final overdueDesc = days > 0
        ? '超期 $days 天'
        : (hours > 0 ? '超期 $hours 小时' : '刚截止');
    return '已截止 · $overdueDesc';
  }

  // Not overdue: active deadline
  final diff = instant.difference(now);
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final remaining = days > 0
      ? (hours > 0 ? '剩 $days天$hours时' : '剩 $days 天')
      : (hours > 0 ? '仅剩 $hours 小时' : _lastHour(diff, '仅剩'));

  final weekday = schoolWeekdays[instant.weekday - 1];
  return '$weekday ${_clock(instant)} 截止 · $remaining';
}

/// Crisp short countdown label for a status pill (e.g. "剩 35 天", "仅剩 6 小时",
/// "今天截止", "已超期 2 天").
String homeworkCountdownBadge(String? dueAt, [DateTime? beijingNow]) {
  final text = dueAt?.trim() ?? '';
  if (text.isEmpty) return '截止待确认';
  final now = beijingNow ?? todaySchoolNow(DateTime.now());
  final status = classifyHomeworkDeadline(text, now);
  if (status == HomeworkDeadlineStatus.invalid ||
      status == HomeworkDeadlineStatus.undated) {
    return '时间待确认';
  }
  final dateOnly = todayDate(text);
  if (dateOnly != null) {
    final bound = dateOnly.add(const Duration(days: 1));
    if (status == HomeworkDeadlineStatus.overdue) {
      return '已超期 ${now.difference(bound).inDays + 1} 天';
    }
    final diff = bound.difference(now);
    if (diff.inDays > 0) return '剩 ${diff.inDays} 天';
    return diff.inHours == 0 ? _lastHour(diff, '仅剩') : '今天截止';
  }
  final instant = parseSchoolTimestamp(text);
  if (instant == null) return '时间待确认';
  if (status == HomeworkDeadlineStatus.overdue) {
    final diff = now.difference(instant);
    if (diff.inDays > 0) return '已超期 ${diff.inDays} 天';
    if (diff.inHours > 0) return '已超期 ${diff.inHours} 小时';
    return '刚截止';
  }
  final diff = instant.difference(now);
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  if (days >= 7) return '剩 $days 天';
  if (days > 0) return hours > 0 ? '剩 $days天$hours时' : '剩 $days 天';
  if (hours > 0) return '仅剩 $hours 小时';
  return _lastHour(diff, '仅剩');
}

/// Concise clock/date deadline string paired next to [homeworkCountdownBadge].
String? homeworkDueSummary(String? dueAt, [DateTime? beijingNow]) {
  final text = dueAt?.trim() ?? '';
  if (text.isEmpty) return null;
  final now = beijingNow ?? todaySchoolNow(DateTime.now());
  final status = classifyHomeworkDeadline(text, now);
  if (status == HomeworkDeadlineStatus.invalid ||
      status == HomeworkDeadlineStatus.undated) {
    return null;
  }
  final dateOnly = todayDate(text);
  if (dateOnly != null) {
    return '${dateOnly.month}月${dateOnly.day}日截止';
  }
  final instant = parseSchoolTimestamp(text);
  if (instant == null) return null;
  final weekday = schoolWeekdays[instant.weekday - 1];
  return '${instant.month}月${instant.day}日 $weekday ${_clock(instant)}';
}

/// Color for the deadline status:
/// - Overdue -> statusDanger (red)
/// - Urgent (< 24 hours) -> statusDanger (red/alert)
/// - Soon (1–7 days) -> statusPending (warm amber)
/// - Calm (> 7 days) -> accent (calm brand green)
/// - Invalid / Undated -> statusUncertain (gray)
CupertinoDynamicColor homeworkDeadlineTint(
  String? dueAt, [
  DateTime? beijingNow,
]) {
  final text = dueAt?.trim() ?? '';
  if (text.isEmpty) return AppleDesign.statusUncertain;

  final now = beijingNow ?? todaySchoolNow(DateTime.now());
  final status = classifyHomeworkDeadline(text, now);

  if (status == HomeworkDeadlineStatus.overdue) {
    return AppleDesign.statusDanger;
  }
  if (status == HomeworkDeadlineStatus.invalid ||
      status == HomeworkDeadlineStatus.undated) {
    return AppleDesign.statusUncertain;
  }

  final effectiveDue = todayDue(text);
  if (effectiveDue != null) {
    final remainingHours = effectiveDue.difference(now).inHours;
    if (remainingHours < 24) return AppleDesign.statusDanger;
    if (remainingHours >= 24 * 7) return AppleDesign.accent;
  }

  return AppleDesign.statusPending;
}

/// Stable ordering, with invalid or absent deadlines last. Parse each date only
/// once instead of crossing the parser boundary for every sort comparison.
void sortHomeworkByDue(List<HomeworkItem> items) {
  if (items.length < 2) return;
  final parsed = <String?, DateTime?>{};
  final dates = [
    for (final item in items)
      parsed.putIfAbsent(item.dueAt, () => todayDue(item.dueAt)),
  ];
  final order = List<int>.generate(items.length, (i) => i)
    ..sort((a, b) {
      final left = dates[a], right = dates[b];
      if (left == null) return right == null ? a.compareTo(b) : 1;
      if (right == null) return -1;
      final comparison = left.compareTo(right);
      return comparison == 0 ? a.compareTo(b) : comparison;
    });
  final sorted = [for (final index in order) items[index]];
  items.setAll(0, sorted);
}
