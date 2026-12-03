import 'dart:convert';
import 'dart:math' as math;

import 'package:ginkgo_mirror/application/contracts.dart';

const String kGradeSimPresetsNamespace = 'grade_sim_presets_v1';

/// Declarative, code-free local filter rule for selective weighted average and
/// GPA estimation (e.g. postgraduate recommendation or scholarship previews).
class GradeRulePreset {
  const GradeRulePreset({
    required this.name,
    this.includeCourseTypes = const [],
    this.excludeCourseTypes = const [],
    this.excludeNameKeywords = const [],
    this.minCredit,
  });

  final String name;
  final List<String> includeCourseTypes;
  final List<String> excludeCourseTypes;
  final List<String> excludeNameKeywords;
  final double? minCredit;

  static const List<GradeRulePreset> builtIn = [
    GradeRulePreset(name: '全部有效成绩'),
    GradeRulePreset(
      name: '仅必修与核心课',
      includeCourseTypes: ['必修', '核心'],
    ),
    GradeRulePreset(
      name: '排除选修与体育',
      excludeCourseTypes: ['选修', '公选'],
      excludeNameKeywords: ['体育'],
    ),
  ];

  Map<String, Object?> toJson() => {
    'version': 1,
    'name': name,
    'includeCourseTypes': includeCourseTypes,
    'excludeCourseTypes': excludeCourseTypes,
    'excludeNameKeywords': excludeNameKeywords,
    if (minCredit != null) 'minCredit': minCredit,
  };

  String encodeJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  static GradeRulePreset? parseJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final version = decoded['version'];
      if (version != null && version != 1) return null;
      final name = (decoded['name'] as String?)?.trim();
      if (name == null || name.isEmpty || name.length > 60) return null;
      List<String> stringList(String key) {
        final value = decoded[key];
        if (value == null) return const [];
        if (value is! List) throw const FormatException('expected list');
        return value
            .map((e) => e is String ? e.trim() : '')
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }

      final minCreditRaw = decoded['minCredit'];
      double? minCredit;
      if (minCreditRaw != null) {
        if (minCreditRaw is! num || minCreditRaw < 0 || minCreditRaw > 50) {
          return null;
        }
        minCredit = minCreditRaw.toDouble();
      }
      return GradeRulePreset(
        name: name,
        includeCourseTypes: stringList('includeCourseTypes'),
        excludeCourseTypes: stringList('excludeCourseTypes'),
        excludeNameKeywords: stringList('excludeNameKeywords'),
        minCredit: minCredit,
      );
    } catch (_) {
      return null;
    }
  }

  static List<GradeRulePreset> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <GradeRulePreset>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final parsed = parseJson(jsonEncode(item));
          if (parsed != null) out.add(parsed);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  static String encodeList(List<GradeRulePreset> presets) =>
      jsonEncode([for (final p in presets) p.toJson()]);
}

/// Checks whether a course has both a valid numeric score and positive credit.
String? gradeNumericIneligibilityReason(GradeCourse course) {
  final score = course.scoreValue;
  if (score == null || !score.isFinite || score < 0 || score > 100) {
    return '非百分制数字成绩';
  }
  final credit = course.credit;
  if (credit == null || !credit.isFinite || credit <= 0) {
    return '无有效学分';
  }
  return null;
}

/// Applies a declarative [preset] to [courses] and returns the set of matching
/// eligible course IDs plus per-course exclusion reasons.
({Set<String> selectedIds, Map<String, String> reasons}) applyGradeRulePreset(
  List<GradeCourse> courses,
  GradeRulePreset preset,
) {
  final selected = <String>{};
  final reasons = <String, String>{};
  for (final course in courses) {
    final ineligible = gradeNumericIneligibilityReason(course);
    if (ineligible != null) {
      reasons[course.id] = ineligible;
      continue;
    }
    if (preset.minCredit != null && (course.credit ?? 0) < preset.minCredit!) {
      reasons[course.id] = '学分低于 ${preset.minCredit}';
      continue;
    }
    final type = (course.courseType ?? '').trim();
    if (preset.includeCourseTypes.isNotEmpty) {
      final matched = preset.includeCourseTypes.any(
        (kw) => type.contains(kw),
      );
      if (!matched) {
        reasons[course.id] = '课程性质不匹配规则';
        continue;
      }
    }
    final excludedType = preset.excludeCourseTypes
        .where((kw) => type.contains(kw))
        .firstOrNull;
    if (excludedType != null) {
      reasons[course.id] = '命中排除性质：$excludedType';
      continue;
    }
    final lowerName = course.name.toLowerCase();
    final excludedKw = preset.excludeNameKeywords
        .where((kw) => lowerName.contains(kw.toLowerCase()))
        .firstOrNull;
    if (excludedKw != null) {
      reasons[course.id] = '命中排除关键词：$excludedKw';
      continue;
    }
    selected.add(course.id);
  }
  return (selectedIds: selected, reasons: reasons);
}

/// Local-only calculation result for a user-chosen subset of courses.
class GradeSimulationResult {
  const GradeSimulationResult({
    required this.includedCount,
    required this.excludedCount,
    required this.nonNumericCount,
    required this.totalCredits,
    required this.weightedAverage,
    required this.buaaGpa,
  });

  final int includedCount;
  final int excludedCount;
  final int nonNumericCount;
  final double totalCredits;
  final double? weightedAverage;
  final double? buaaGpa;
}

/// Standard BUAA 4.0 GPA curve for numeric percentage scores.
double buaaCourseGpa(double score) {
  if (score < 60.0) return 0.0;
  final clamped = math.min(100.0, score);
  final delta = 100.0 - clamped;
  return 4.0 - 3.0 * delta * delta / 1600.0;
}

GradeSimulationResult simulateSelectedGrades(
  List<GradeCourse> courses,
  Set<String> selectedIds,
) {
  var included = 0;
  var excluded = 0;
  var nonNumeric = 0;
  var totalCredits = 0.0;
  var scoreSum = 0.0;
  var gpaSum = 0.0;

  for (final course in courses) {
    if (gradeNumericIneligibilityReason(course) != null) {
      nonNumeric++;
      continue;
    }
    if (!selectedIds.contains(course.id)) {
      excluded++;
      continue;
    }
    final credit = course.credit!;
    final score = course.scoreValue!;
    included++;
    totalCredits += credit;
    scoreSum += score * credit;
    gpaSum += buaaCourseGpa(score) * credit;
  }

  return GradeSimulationResult(
    includedCount: included,
    excludedCount: excluded,
    nonNumericCount: nonNumeric,
    totalCredits: totalCredits,
    weightedAverage: totalCredits > 0 ? scoreSum / totalCredits : null,
    buaaGpa: totalCredits > 0 ? gpaSum / totalCredits : null,
  );
}

String formatGradeSimulationSummary(
  GradeSimulationResult result, {
  required String termName,
  required String presetName,
}) {
  final avg = result.weightedAverage == null
      ? '—'
      : result.weightedAverage!.toStringAsFixed(2);
  final gpa = result.buaaGpa == null ? '—' : result.buaaGpa!.toStringAsFixed(3);
  return 'Ginkgo 成绩本地试算（$termName · $presetName）\n'
      '已纳入：${result.includedCount} 门（${result.totalCredits.toStringAsFixed(1)} 学分）\n'
      '加权均分：$avg | 北航 4.0 GPA：$gpa\n'
      '说明：本地试算结果仅供参考，不代表学校教务或推免认定。';
}
