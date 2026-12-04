import 'dart:convert';

import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/school_schedule_clock.dart';

const String kBykcFilterStoreNamespace = 'bykc_filters_v1';

enum BykcStatusFilter {
  all('全部状态'),
  actionable('可选与预告'),
  selectableNow('正在选课');

  const BykcStatusFilter(this.label);
  final String label;

  static BykcStatusFilter fromName(String? raw) => values.firstWhere(
    (v) => v.name == raw,
    orElse: () => BykcStatusFilter.all,
  );
}

enum BykcSignFilter {
  all('全部签到方式'),
  selfSignOnly('含签到配置');

  const BykcSignFilter(this.label);
  final String label;

  static BykcSignFilter fromName(String? raw) => values.firstWhere(
    (v) => v.name == raw,
    orElse: () => BykcSignFilter.all,
  );
}

enum BykcCourseWindow { selectable, upcoming, full, ended, unknown }

/// Multi-dimensional BYKC catalog filter persisted per account.
class BykcFilterState {
  const BykcFilterState({
    this.category = '全部',
    this.campus = '全部',
    this.status = BykcStatusFilter.all,
    this.signMode = BykcSignFilter.all,
  });

  final String category;
  final String campus;
  final BykcStatusFilter status;
  final BykcSignFilter signMode;

  bool get isDefault =>
      category == '全部' &&
      campus == '全部' &&
      status == BykcStatusFilter.all &&
      signMode == BykcSignFilter.all;

  int get activeFilterCount {
    var count = 0;
    if (category != '全部') count++;
    if (campus != '全部') count++;
    if (status != BykcStatusFilter.all) count++;
    if (signMode != BykcSignFilter.all) count++;
    return count;
  }

  String get summaryLabel {
    if (isDefault) return '全部课程';
    final parts = <String>[
      if (status != BykcStatusFilter.all) status.label,
      if (category != '全部') category,
      if (campus != '全部') campus,
      if (signMode != BykcSignFilter.all) signMode.label,
    ];
    return parts.join(' · ');
  }

  BykcFilterState copyWith({
    String? category,
    String? campus,
    BykcStatusFilter? status,
    BykcSignFilter? signMode,
  }) => BykcFilterState(
    category: category ?? this.category,
    campus: campus ?? this.campus,
    status: status ?? this.status,
    signMode: signMode ?? this.signMode,
  );

  Map<String, Object> toJson() => {
    'version': 1,
    'category': category,
    'campus': campus,
    'status': status.name,
    'signMode': signMode.name,
  };

  String encode() => jsonEncode(toJson());

  static BykcFilterState decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const BykcFilterState();
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const BykcFilterState();
      final category = (map['category'] as String?)?.trim();
      final campus = (map['campus'] as String?)?.trim();
      return BykcFilterState(
        category: (category == null || category.isEmpty) ? '全部' : category,
        campus: (campus == null || campus.isEmpty) ? '全部' : campus,
        status: BykcStatusFilter.fromName(map['status'] as String?),
        signMode: BykcSignFilter.fromName(map['signMode'] as String?),
      );
    } catch (_) {
      return const BykcFilterState();
    }
  }
}

/// Classifies a BYKC course relative to [nowBeijing] without fabricating
/// missing timestamps.
BykcCourseWindow classifyBykcCourseWindow(
  BykcCourse course,
  DateTime nowBeijing,
) {
  final details = course.details;
  if (details == null) return BykcCourseWindow.unknown;
  final end = parseBeijingDateTime(details.end);
  final selectEnd = parseBeijingDateTime(details.selectEnd);
  final selectStart = parseBeijingDateTime(details.selectStart);

  if (end != null && !end.isAfter(nowBeijing)) {
    return BykcCourseWindow.ended;
  }
  if (selectEnd != null && !selectEnd.isAfter(nowBeijing)) {
    return BykcCourseWindow.ended;
  }
  if (selectStart != null && selectStart.isAfter(nowBeijing)) {
    return BykcCourseWindow.upcoming;
  }
  final capacity = details.capacity;
  final enrolled = details.enrolled;
  if (capacity != null &&
      enrolled != null &&
      capacity > 0 &&
      enrolled >= capacity &&
      details.selected != true) {
    return BykcCourseWindow.full;
  }
  if (selectStart != null || selectEnd != null) {
    return BykcCourseWindow.selectable;
  }
  return BykcCourseWindow.unknown;
}

/// Normalizes upstream BYKC campus codes (e.g. `ALL` -> `全部校区`) so list
/// filters and detail views never display duplicate labels like `ALL、全部校区`.
String normalizeBykcCampusLabel(String raw) {
  final trimmed = raw.trim();
  if (trimmed.toUpperCase() == 'ALL') return '全部校区';
  return trimmed;
}

/// Deduplicates and normalizes a course's campus list while preserving order.
List<String> normalizeBykcCampuses(List<String> raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final campus in raw) {
    final normalized = normalizeBykcCampusLabel(campus);
    if (normalized.isNotEmpty && seen.add(normalized)) {
      result.add(normalized);
    }
  }
  return result;
}

List<String> extractBykcCampuses(List<BykcCourse> courses) {
  final set = <String>{};
  for (final c in courses) {
    set.addAll(normalizeBykcCampuses(c.details?.campuses ?? const <String>[]));
  }
  final sorted = set.toList()..sort();
  return ['全部', ...sorted];
}

List<BykcCourse> filterBykcCourses(
  List<BykcCourse> courses, {
  required BykcFilterState filter,
  required String query,
  required DateTime nowBeijing,
}) {
  final text = query.trim().toLowerCase();
  return courses.where((course) {
    if (filter.category != '全部' && course.categoryLabel != filter.category) {
      return false;
    }
    if (filter.campus != '全部') {
      final campuses = normalizeBykcCampuses(
        course.details?.campuses ?? const <String>[],
      );
      final targetCampus = normalizeBykcCampusLabel(filter.campus);
      if (!campuses.contains(targetCampus)) return false;
    }
    if (filter.signMode == BykcSignFilter.selfSignOnly &&
        course.details?.hasSignConfig != true) {
      return false;
    }
    if (filter.status != BykcStatusFilter.all) {
      final window = classifyBykcCourseWindow(course, nowBeijing);
      switch (filter.status) {
        case BykcStatusFilter.all:
          break;
        case BykcStatusFilter.actionable:
          if (window == BykcCourseWindow.ended ||
              window == BykcCourseWindow.full) {
            return false;
          }
        case BykcStatusFilter.selectableNow:
          if (window != BykcCourseWindow.selectable) return false;
      }
    }
    if (text.isNotEmpty) {
      final matches = [course.name, course.teacher, course.position]
          .whereType<String>()
          .any((v) => v.toLowerCase().contains(text));
      if (!matches) return false;
    }
    return true;
  }).toList();
}

/// One time-overlap conflict between a BYKC course and a schedule class or
/// another already-chosen BYKC course.
class BykcConflictItem {
  const BykcConflictItem({
    required this.source,
    required this.title,
    required this.timeLabel,
  });

  final String source;
  final String title;
  final String timeLabel;
}

/// Detects strict half-open `[start, end)` time overlaps between [target] and
/// the loaded week's [schedule] or other [chosen] BYKC courses. Touching
/// boundaries (e.g. 10:00–12:00 and 12:00–14:00) do not conflict.
List<BykcConflictItem> detectBykcConflicts(
  BykcCourse target, {
  ScheduleResponse? schedule,
  List<BykcChosenRecord>? chosen,
}) {
  final targetStart = parseBeijingDateTime(target.details?.start);
  final targetEnd = parseBeijingDateTime(target.details?.end);
  if (targetStart == null ||
      targetEnd == null ||
      !targetEnd.isAfter(targetStart)) {
    return const [];
  }

  final conflicts = <BykcConflictItem>[];
  if (schedule != null && schedule.failure == null) {
    final week = schedule.weeks.cast<ScheduleWeek?>().firstWhere(
      (w) => w!.number == schedule.weekNumber,
      orElse: () => null,
    );
    final weekStart = parseBeijingDate(week?.startDate);
    if (weekStart != null) {
      for (final course in schedule.courses) {
        final dayDate = weekStart.add(
          Duration(days: (course.day - 1).clamp(0, 6)),
        );
        final range = resolveCourseClockRange(course);
        final cStart = DateTime.utc(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          range.start.$1,
          range.start.$2,
        );
        final cEnd = DateTime.utc(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          range.end.$1,
          range.end.$2,
        );
        if (_overlaps(targetStart, targetEnd, cStart, cEnd)) {
          conflicts.add(
            BykcConflictItem(
              source: '课表',
              title: course.name,
              timeLabel:
                  '${formatClockHm(range.start)}–${formatClockHm(range.end)}',
            ),
          );
        }
      }
    }
  }

  if (chosen != null) {
    for (final record in chosen) {
      if (record.course.id == target.id) continue;
      final cStart = parseBeijingDateTime(record.course.details?.start);
      final cEnd = parseBeijingDateTime(record.course.details?.end);
      if (cStart == null || cEnd == null || !cEnd.isAfter(cStart)) continue;
      if (_overlaps(targetStart, targetEnd, cStart, cEnd)) {
        conflicts.add(
          BykcConflictItem(
            source: '已选博雅',
            title: record.course.name,
            timeLabel:
                '${formatClockHm((cStart.hour, cStart.minute))}–${formatClockHm((cEnd.hour, cEnd.minute))}',
          ),
        );
      }
    }
  }
  return conflicts;
}

/// Computes the 5-minute-prior registration reminder time for an upcoming BYKC
/// course, returning null when registration has already started or time is
/// missing.
DateTime? bykcSelectReminderTime(
  BykcCourse course, {
  required DateTime nowBeijing,
}) {
  final selectStart = parseBeijingDateTime(course.details?.selectStart);
  if (selectStart == null || !selectStart.isAfter(nowBeijing)) return null;
  final fiveMinBefore = selectStart.subtract(const Duration(minutes: 5));
  if (fiveMinBefore.isAfter(nowBeijing)) return fiveMinBefore;
  return selectStart;
}

DateTime? parseBeijingDateTime(String? raw) => parseBeijingDateTimeUtc(raw);

DateTime? parseBeijingDate(String? raw) => parseIsoDateUtc(raw);

bool _overlaps(DateTime aStart, DateTime aEnd, DateTime bStart, DateTime bEnd) =>
    aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
