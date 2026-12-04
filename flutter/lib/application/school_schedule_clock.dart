import 'package:ginkgo_mirror/application/contracts.dart';

/// Canonical BUAA 14-period timetable and Beijing date/clock helpers shared by
/// schedule export, desktop widget sync, and BYKC conflict detection.
(int, int) buaaSectionStart(int section) => switch (section) {
  1 => (8, 0),
  2 => (8, 50),
  3 => (9, 50),
  4 => (10, 40),
  5 => (11, 30),
  6 => (14, 0),
  7 => (14, 50),
  8 => (15, 50),
  9 => (16, 40),
  10 => (17, 30),
  11 => (19, 0),
  12 => (19, 50),
  13 => (20, 40),
  _ => (21, 30),
};

(int, int) buaaSectionEnd(int section) {
  final (h, m) = buaaSectionStart(section);
  final total = h * 60 + m + 45;
  return ((total ~/ 60).clamp(0, 23), total % 60);
}

final _clockHmPattern = RegExp(r'(\d{1,2}):(\d{2})');
final _isoDatePrefixPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');
final _beijingDateTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})[T\s](\d{2}):(\d{2})(?::(\d{2}))?',
);

(int, int)? parseClockHm(String? raw) {
  if (raw == null) return null;
  final match = _clockHmPattern.firstMatch(raw);
  if (match == null) return null;
  final h = int.tryParse(match.group(1)!);
  final m = int.tryParse(match.group(2)!);
  if (h == null || m == null || h > 23 || m > 59) return null;
  return (h, m);
}

String formatClockHm((int, int) clock) =>
    '${clock.$1.toString().padLeft(2, '0')}:${clock.$2.toString().padLeft(2, '0')}';

({(int, int) start, (int, int) end}) resolveCourseClockRange(
  ScheduleCourse course,
) => (
  start: parseClockHm(course.startTime) ?? buaaSectionStart(course.startSection),
  end: parseClockHm(course.endTime) ?? buaaSectionEnd(course.endSection),
);

DateTime? parseIsoDateUtc(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final match = _isoDatePrefixPattern.firstMatch(raw.trim());
  if (match == null) return null;
  final y = int.tryParse(match.group(1)!);
  final mo = int.tryParse(match.group(2)!);
  final d = int.tryParse(match.group(3)!);
  if (y == null || mo == null || d == null) return null;
  return DateTime.utc(y, mo, d);
}

String formatIsoDateUtc(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime? parseBeijingDateTimeUtc(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final match = _beijingDateTimePattern.firstMatch(raw.trim());
  if (match == null) return null;
  final y = int.tryParse(match.group(1)!);
  final mo = int.tryParse(match.group(2)!);
  final d = int.tryParse(match.group(3)!);
  final h = int.tryParse(match.group(4)!);
  final mi = int.tryParse(match.group(5)!);
  final s = int.tryParse(match.group(6) ?? '0');
  if (y == null ||
      mo == null ||
      d == null ||
      h == null ||
      mi == null ||
      s == null) {
    return null;
  }
  return DateTime.utc(y, mo, d, h, mi, s);
}
