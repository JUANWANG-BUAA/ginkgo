import 'dart:convert';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/school_schedule_clock.dart';

/// Builds a v2 multi-day widget payload JSON string from a single-day
/// [TodayResponse]. Remains backwards-compatible with v1 consumers by keeping
/// top-level `date` and `courses`.
String? buildTodayWidgetPayloadJson(TodayResponse value) {
  if (value.failure != null || value.date.isEmpty) return null;
  final courses = [
    for (final c in value.courses)
      {
        'name': c.name,
        'time': c.time ?? '',
        'place': c.place ?? '',
      },
  ];
  return jsonEncode({
    'version': 2,
    'date': value.date,
    'courses': courses,
    'days': [
      {'date': value.date, 'courses': courses},
    ],
  });
}

/// Builds a v2 multi-day widget payload JSON string covering all 7 days of the
/// loaded [ScheduleResponse] week so the Android home-screen widget can
/// automatically show tomorrow's classes after today's end and roll past
/// midnight without opening the app.
String? buildScheduleWeekWidgetPayloadJson(ScheduleResponse data) {
  if (data.failure != null || data.termId.isEmpty) return null;
  final week = data.weeks.cast<ScheduleWeek?>().firstWhere(
    (w) => w!.number == data.weekNumber,
    orElse: () => null,
  );
  final weekStart = parseIsoDateUtc(week?.startDate);
  if (weekStart == null) return null;

  final byDay = <int, List<ScheduleCourse>>{
    for (var d = 1; d <= 7; d++) d: <ScheduleCourse>[],
  };
  for (final course in data.courses) {
    byDay[course.day.clamp(1, 7)]!.add(course);
  }

  final days = <Map<String, Object>>[];
  for (var d = 1; d <= 7; d++) {
    final list = byDay[d]!
      ..sort((a, b) {
        final section = a.startSection.compareTo(b.startSection);
        return section != 0 ? section : a.name.compareTo(b.name);
      });
    final date = weekStart.add(Duration(days: d - 1));
    days.add({
      'date': formatIsoDateUtc(date),
      'courses': [
        for (final c in list)
          {
            'name': c.name,
            'time': formatWidgetCourseTime(c),
            'place': c.place ?? '',
          },
      ],
    });
  }
  return jsonEncode({'version': 2, 'days': days});
}

String formatWidgetCourseTime(ScheduleCourse course) {
  final range = resolveCourseClockRange(course);
  return '${formatClockHm(range.start)}–${formatClockHm(range.end)}';
}
