import 'dart:convert';

import 'package:ginkgo_mirror/application/contracts.dart';

const String kCustomScheduleNamespace = 'custom_courses_v1';
const String kCustomCourseIdPrefix = 'ginkgo-custom:';

bool isCustomScheduleCourse(ScheduleCourse course) =>
    course.id.startsWith(kCustomCourseIdPrefix);

/// A local, user-authored custom course stored separately from official school
/// timetables and never overwritten by upstream refreshes.
class CustomScheduleCourse {
  const CustomScheduleCourse({
    required this.id,
    required this.name,
    required this.day,
    required this.startSection,
    required this.endSection,
    required this.startWeek,
    required this.endWeek,
    this.place,
    this.teacher,
    this.termId,
  });

  final String id;
  final String name;
  final int day;
  final int startSection;
  final int endSection;
  final int startWeek;
  final int endWeek;
  final String? place;
  final String? teacher;
  // Legacy entries were saved without a term. Keep them visible until edited.
  final String? termId;

  bool appliesToWeek(int week) => week >= startWeek && week <= endWeek;

  ScheduleCourse toScheduleCourse() => ScheduleCourse(
    id: id,
    name: '$name（自建）',
    day: day,
    startSection: startSection,
    endSection: endSection,
    place: place?.trim().isEmpty == true ? null : place?.trim(),
    teacher: teacher?.trim().isEmpty == true ? '本机自建课程' : teacher?.trim(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'day': day,
    if (termId != null) 'termId': termId,
    'startSection': startSection,
    'endSection': endSection,
    'startWeek': startWeek,
    'endWeek': endWeek,
    if (place != null && place!.trim().isNotEmpty) 'place': place!.trim(),
    if (teacher != null && teacher!.trim().isNotEmpty)
      'teacher': teacher!.trim(),
  };

  static String? normalizeTerm(String? value) {
    final term = value?.trim();
    return term == null || term.isEmpty ? null : term;
  }

  static CustomScheduleCourse? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = raw['id'];
    final name = raw['name'];
    final place = raw['place'];
    final teacher = raw['teacher'];
    final term = raw['termId'];
    if (id is! String ||
        name is! String ||
        place is! String? ||
        teacher is! String? ||
        term is! String?) {
      return null;
    }
    final day = raw['day'];
    final startSection = raw['startSection'];
    final endSection = raw['endSection'];
    final startWeek = raw['startWeek'];
    final endWeek = raw['endWeek'];
    if (!id.trim().startsWith(kCustomCourseIdPrefix) ||
        name.trim().isEmpty ||
        day is! int ||
        startSection is! int ||
        endSection is! int ||
        startWeek is! int ||
        endWeek is! int) {
      return null;
    }
    if (day < 1 ||
        day > 7 ||
        startSection < 1 ||
        endSection < startSection ||
        endSection > 14 ||
        startWeek < 1 ||
        endWeek < startWeek ||
        endWeek > 30) {
      return null;
    }
    return CustomScheduleCourse(
      id: id.trim(),
      name: name.trim(),
      day: day,
      termId: normalizeTerm(term),
      startSection: startSection,
      endSection: endSection,
      startWeek: startWeek,
      endWeek: endWeek,
      place: place?.trim(),
      teacher: teacher?.trim(),
    );
  }

  static String encodeList(List<CustomScheduleCourse> items) => jsonEncode({
    'version': 1,
    'items': [for (final item in items) item.toJson()],
  });

  static List<CustomScheduleCourse> decodeList(String? raw) =>
      tryDecodeList(raw) ?? const [];

  /// A corrupt or newer file must not be overwritten by the next edit.
  static List<CustomScheduleCourse>? tryDecodeList(String? raw) {
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        return null;
      }
      final items = decoded['items'];
      if (items is! List) return null;
      final out = <CustomScheduleCourse>[];
      final seen = <String>{};
      for (final entry in items) {
        final parsed = fromJson(entry);
        if (parsed == null || !seen.add(parsed.id)) return null;
        out.add(parsed);
      }
      return out;
    } catch (_) {
      return null;
    }
  }
}

/// Merges official school courses with active local custom courses for
/// [weekNumber] without mutating or replacing any official entry.
List<ScheduleCourse> mergeWithCustomCourses(
  List<ScheduleCourse> official,
  List<CustomScheduleCourse> custom,
  int weekNumber, {
  String? termId,
}) {
  final term = CustomScheduleCourse.normalizeTerm(termId);
  final merged = <ScheduleCourse>[
    ...official,
    for (final item in custom)
      if ((item.termId == null || item.termId == term) &&
          item.appliesToWeek(weekNumber))
        item.toScheduleCourse(),
  ];
  merged.sort((a, b) {
    final day = a.day.compareTo(b.day);
    if (day != 0) return day;
    final section = a.startSection.compareTo(b.startSection);
    return section == 0 ? a.name.compareTo(b.name) : section;
  });
  return merged;
}
