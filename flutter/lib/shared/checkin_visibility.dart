import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/shared/homework_visibility.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

/// Canonical per-course visibility key for iClass check-in entries.
String checkinCourseKey(CheckInCourse course) =>
    course.courseId ?? course.courseNum ?? course.id;

final _checkinSpacePattern = RegExp(r'[\s\u3000]+');
final _checkinClockPattern = RegExp(r'^(\d{1,2}):(\d{2})(?::00)?$');

/// Conservative course-name normalization for cross-system matching
/// (iClass <-> Academic Affairs timetable / SPOC).
String normalizeCheckinCourseName(String raw) => raw
    .trim()
    .replaceAll(_checkinSpacePattern, '')
    .replaceAll('（', '(')
    .replaceAll('）', ')')
    .replaceAll('：', ':')
    .toLowerCase();

/// Normalized names of courses confirmed as non-student (assistant/teacher) in
/// SPOC, excluding any name also confirmed as a student course.
Set<String> nonStudentCourseNamesFromHomework(HomeworkResponse? homework) {
  if (homework == null) return const {};
  final nonStudent = <String>{};
  final student = <String>{};
  for (final item in homework.items) {
    final name = normalizeCheckinCourseName(item.courseName);
    if (name.isEmpty) continue;
    if (isNonStudentCourseRole(item.courseRole)) {
      nonStudent.add(name);
    } else if (item.courseRole == 'student') {
      student.add(name);
    }
  }
  return nonStudent.difference(student);
}

bool _matchesNormalizedCourseName(String left, String right) {
  if (left.isEmpty || right.isEmpty) return false;
  if (left == right) return true;
  if (left.length >= 2 && right.length >= 2) {
    return left.contains(right) || right.contains(left);
  }
  return false;
}

/// Filter iClass check-in courses down to the student's own courses:
/// 1. Respects explicit user hiding in `CourseVisibility` (`iclass`).
/// 2. When [todaySchedule] is an error-free timetable confirmed for the same
///    school day as [checkinDate], keeps only iClass sessions matching a
///    student timetable course on that day so TA courses mixed into iClass
///    `get_stu_course_sched.action` never appear on Today.
/// 3. Otherwise excludes courses confirmed as TA/teacher in SPOC [homework].
List<CheckInCourse> personalCheckInCourses(
  Iterable<CheckInCourse> courses, {
  CourseVisibility? visibility,
  HomeworkResponse? homework,
  TodayResponse? todaySchedule,
  String? checkinDate,
}) {
  final spocNonStudent = nonStudentCourseNamesFromHomework(homework);
  final checkinDay = checkinDate == null ? null : todayDate(checkinDate);
  final scheduleConfirmedForDay =
      todaySchedule != null &&
      todaySchedule.failure == null &&
      checkinDay != null &&
      todayDate(todaySchedule.date) == checkinDay;
  final scheduleNames = scheduleConfirmedForDay
      ? [
          for (final course in todaySchedule.courses)
            normalizeCheckinCourseName(course.name),
        ].where((name) => name.isNotEmpty).toList(growable: false)
      : const <String>[];

  return courses
      .where((course) {
        if (visibility?.hidden('iclass', checkinCourseKey(course)) ?? false) {
          return false;
        }
        final name = normalizeCheckinCourseName(course.courseName);
        if (scheduleConfirmedForDay) {
          if (scheduleNames.isEmpty) return false;
          return scheduleNames.any(
            (schedName) => _matchesNormalizedCourseName(name, schedName),
          );
        }
        if (spocNonStudent.any(
          (taName) => _matchesNormalizedCourseName(name, taName),
        )) {
          return false;
        }
        return true;
      })
      .toList(growable: false);
}

DateTime? _checkInStart(String raw, DateTime day) {
  final clock = _checkinClockPattern.firstMatch(raw.trim());
  if (clock == null) return parseSchoolTimestamp(raw);
  final hour = int.parse(clock[1]!);
  final minute = int.parse(clock[2]!);
  if (hour > 23 || minute > 59) return null;
  return DateTime.utc(day.year, day.month, day.day, hour, minute);
}

/// Filtering personal courses allows partial titles, but an inline status
/// belongs to a specific session. Only pair a normalized title and Beijing
/// start time if both sources identify exactly one session at that time.
Map<TodayCourse, CheckInCourse> matchTodayCheckIns({
  required DateTime day,
  required Iterable<(TodayCourse, DateTime)> courses,
  required Iterable<CheckInCourse> checkins,
}) {
  final slots = <(String, DateTime), TodayCourse?>{};
  for (final (course, start) in courses) {
    final name = normalizeCheckinCourseName(course.name);
    if (name.isEmpty) continue;
    slots.update((name, start), (_) => null, ifAbsent: () => course);
  }
  final matches = <TodayCourse, CheckInCourse?>{};
  for (final session in checkins) {
    final start = _checkInStart(session.beginsAt, day);
    if (start == null) continue;
    final course =
        slots[(normalizeCheckinCourseName(session.courseName), start)];
    if (course == null) continue;
    matches.update(course, (_) => null, ifAbsent: () => session);
  }
  return {for (final entry in matches.entries) entry.key: ?entry.value};
}
