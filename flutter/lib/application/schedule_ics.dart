import 'dart:convert';
import 'dart:typed_data';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/school_schedule_clock.dart';

/// Exports the currently loaded week schedule (or a user-chosen subset) as a
/// standard RFC 5545 `.ics` calendar file (Asia/Shanghai).
Uint8List buildScheduleIcsBytes(
  ScheduleResponse data, {
  Set<String>? includedCourseIds,
  List<ScheduleCourse>? overrideCourses,
}) => Uint8List.fromList(
  utf8.encode(
    buildScheduleIcs(
      data,
      includedCourseIds: includedCourseIds,
      overrideCourses: overrideCourses,
    ),
  ),
);

String scheduleIcsFileName(ScheduleResponse data) {
  final term = data.termId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  final prefix = term.isEmpty ? 'ginkgo' : 'ginkgo-$term';
  return '$prefix-week${data.weekNumber}.ics';
}

String buildScheduleIcs(
  ScheduleResponse data, {
  Set<String>? includedCourseIds,
  List<ScheduleCourse>? overrideCourses,
}) {
  final week = data.weeks.cast<ScheduleWeek?>().firstWhere(
    (w) => w!.number == data.weekNumber,
    orElse: () => null,
  );
  final weekStart = DateTime.tryParse(week?.startDate ?? '');
  final sourceCourses = _selectedCourses(
    overrideCourses ?? data.courses,
    includedCourseIds,
  );
  final buf = StringBuffer()
    ..write('BEGIN:VCALENDAR\r\n')
    ..write('VERSION:2.0\r\n')
    ..write('PRODID:-//Ginkgo//BUAA Schedule//ZH\r\n')
    ..write('CALSCALE:GREGORIAN\r\n')
    ..write('X-WR-CALNAME:Ginkgo 第${data.weekNumber}周课表\r\n')
    ..write('X-WR-TIMEZONE:Asia/Shanghai\r\n');

  if (weekStart != null) {
    for (final course in sourceCourses) {
      final dayOffset = (course.day - 1).clamp(0, 6);
      final date = weekStart.add(Duration(days: dayOffset));
      final range = resolveCourseClockRange(course);
      final dtStart = _formatIcsLocal(date, range.start.$1, range.start.$2);
      final dtEnd = _formatIcsLocal(date, range.end.$1, range.end.$2);
      final uid = 'ginkgo-${data.termId}-w${data.weekNumber}-${course.id}@buaa';
      final descParts = [
        if (course.teacher?.trim().isNotEmpty == true)
          '教师：${course.teacher!.trim()}',
        '第 ${course.startSection}–${course.endSection} 节 · 第 ${data.weekNumber} 周',
      ];
      buf
        ..write('BEGIN:VEVENT\r\n')
        ..write('UID:${_escapeIcs(uid)}\r\n')
        ..write('DTSTART;TZID=Asia/Shanghai:$dtStart\r\n')
        ..write('DTEND;TZID=Asia/Shanghai:$dtEnd\r\n')
        ..write('SUMMARY:${_escapeIcs(course.name)}\r\n');
      if (course.place?.trim().isNotEmpty == true) {
        buf.write('LOCATION:${_escapeIcs(course.place!.trim())}\r\n');
      }
      buf
        ..write('DESCRIPTION:${_escapeIcs(descParts.join(' | '))}\r\n')
        ..write('END:VEVENT\r\n');
    }
  }
  buf.write('END:VCALENDAR\r\n');
  return buf.toString();
}

/// Exports the loaded week (or selected subset) in WakeUp `.wakeup_schedule`
/// 5-line JSON format with BUAA's 14-period timetable (`08:00–22:15`).
Uint8List buildWakeUpScheduleBytes(
  ScheduleResponse data, {
  Set<String>? includedCourseIds,
  List<ScheduleCourse>? overrideCourses,
}) => Uint8List.fromList(
  utf8.encode(
    buildWakeUpScheduleJson(
      data,
      includedCourseIds: includedCourseIds,
      overrideCourses: overrideCourses,
    ),
  ),
);

String scheduleWakeUpFileName(ScheduleResponse data) {
  final term = data.termId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  final prefix = term.isEmpty ? 'ginkgo' : 'ginkgo-$term';
  return '$prefix-week${data.weekNumber}.wakeup_schedule';
}

String buildWakeUpScheduleJson(
  ScheduleResponse data, {
  Set<String>? includedCourseIds,
  List<ScheduleCourse>? overrideCourses,
}) {
  final sourceCourses = _selectedCourses(
    overrideCourses ?? data.courses,
    includedCourseIds,
  );
  final firstWeekStart =
      data.weeks.firstOrNull?.startDate ??
      data.weeks
          .cast<ScheduleWeek?>()
          .firstWhere(
            (w) => w!.number == data.weekNumber,
            orElse: () => null,
          )
          ?.startDate ??
      '2026-09-01';

  final line1 = jsonEncode({
    'courseLen': 45,
    'id': 1,
    'name': 'BUAA 14 节作息',
    'sameBreakLen': false,
    'sameLen': true,
    'theBreakLen': 10,
  });

  final timeNodes = [
    for (var node = 1; node <= 14; node++)
      {
        'node': node,
        'startTime': formatClockHm(buaaSectionStart(node)),
        'endTime': formatClockHm(buaaSectionEnd(node)),
        'timeTable': 1,
      },
  ];
  final line2 = jsonEncode(timeNodes);

  final line3 = jsonEncode({
    'maxWeek': data.weeks.isEmpty ? 20 : data.weeks.last.number,
    'nodes': 14,
    'showSat': true,
    'showSun': true,
    'startDate': firstWeekStart,
    'sundayFirst': false,
    'tableName': 'Ginkgo 第${data.weekNumber}周',
    'timeTable': 1,
  });

  const palette = [
    '#FF2F6FED',
    '#FF0E8A6D',
    '#FF6D4AFF',
    '#FFC76A1A',
    '#FFD14343',
    '#FF0F766E',
  ];
  final courseIdByName = <String, int>{};
  final courseDefs = <Map<String, Object>>[];
  final courseSlots = <Map<String, Object>>[];

  for (final course in sourceCourses) {
    final numericId = courseIdByName.putIfAbsent(course.name, () {
      final nextId = courseDefs.length;
      courseDefs.add({
        'color': palette[nextId % palette.length],
        'courseName': course.name,
        'credit': 0.0,
        'id': nextId,
        'note': '',
        'tableId': 1,
      });
      return nextId;
    });
    final step = (course.endSection - course.startSection + 1).clamp(1, 14);
    final range = resolveCourseClockRange(course);
    courseSlots.add({
      'day': course.day.clamp(1, 7),
      'endTime': formatClockHm(range.end),
      'endWeek': data.weekNumber,
      'id': numericId,
      'level': 0,
      'ownTime': false,
      'room': course.place?.trim() ?? '',
      'startNode': course.startSection.clamp(1, 14),
      'startTime': formatClockHm(range.start),
      'startWeek': data.weekNumber,
      'step': step,
      'tableId': 1,
      'teacher': course.teacher?.trim() ?? '',
      'type': 0,
    });
  }

  final line4 = jsonEncode(courseDefs);
  final line5 = jsonEncode(courseSlots);
  return '$line1\n$line2\n$line3\n$line4\n$line5';
}

List<ScheduleCourse> _selectedCourses(
  List<ScheduleCourse> courses,
  Set<String>? includedCourseIds,
) {
  if (includedCourseIds == null) return courses;
  return [
    for (final c in courses)
      if (includedCourseIds.contains(c.id)) c,
  ];
}

String _formatIcsLocal(DateTime date, int hour, int minute) =>
    '${date.year.toString().padLeft(4, '0')}'
    '${date.month.toString().padLeft(2, '0')}'
    '${date.day.toString().padLeft(2, '0')}'
    'T${hour.toString().padLeft(2, '0')}'
    '${minute.toString().padLeft(2, '0')}00';

String _escapeIcs(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r', '')
    .replaceAll('\n', r'\n');
