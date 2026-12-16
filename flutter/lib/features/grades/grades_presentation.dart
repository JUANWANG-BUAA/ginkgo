import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';

/// Semantic classification of an upstream course grade value.
enum GradeScoreKind { numeric, pass, fail, letter, other }

const Set<String> _passTokens = {'通过', '合格', '免修', 'p', 'pass'};

const Set<String> _failTokens = {
  '不通过',
  '不合格',
  '未通过',
  '不及格',
  'f',
  'fail',
  '缺考',
  '旷考',
  '作弊',
  '取消资格',
};

const Set<String> _letterTokens = {
  '优',
  '优秀',
  '良',
  '良好',
  '中',
  '中等',
  '及格',
  'a+',
  'a',
  'a-',
  'b+',
  'b',
  'b-',
  'c+',
  'c',
  'c-',
  'd+',
  'd',
};

const Set<String> _highLetterTokens = {'优', '优秀', 'a+', 'a', 'a-'};

const Set<String> _unpublishedTokens = {'待发布', '未发布', '暂无', '未知'};

/// Parses a numeric grade score when available, otherwise returns null.
double? parseNumericGradeScore(GradeCourse course) =>
    course.scoreValue ?? double.tryParse(course.score.trim());

/// Classifies an upstream course score for semantic visual styling.
GradeScoreKind classifyGradeCourse(GradeCourse course) {
  if (parseNumericGradeScore(course) != null) {
    return GradeScoreKind.numeric;
  }
  final normalized = course.score.trim().toLowerCase();
  if (_passTokens.contains(normalized)) return GradeScoreKind.pass;
  if (_failTokens.contains(normalized)) return GradeScoreKind.fail;
  if (_letterTokens.contains(normalized)) return GradeScoreKind.letter;
  return GradeScoreKind.other;
}

/// Whether a single course uses a pass/fail grading scheme.
bool isPassFailGradeCourse(GradeCourse course) {
  final kind = classifyGradeCourse(course);
  if (kind == GradeScoreKind.pass || kind == GradeScoreKind.fail) {
    return true;
  }
  if (kind == GradeScoreKind.numeric) return false;
  final normalizedScore = course.score.trim().toLowerCase();
  if (_unpublishedTokens.contains(normalizedScore)) return false;
  final scoreType = course.scoreType?.trim() ?? '';
  return scoreType.contains('通过') || scoreType.contains('二级');
}

/// Whether the entire published term consists exclusively of pass/fail courses
/// with no weighted average or GPA provided by the school.
bool isPassFailOnlyTerm(GradeResponse data) =>
    data.summary.weightedAverage == null &&
    data.summary.gradePointAverage == null &&
    data.courses.isNotEmpty &&
    data.courses.every(isPassFailGradeCourse);

/// Counts confirmed passing courses in [courses].
int countPassedGradeCourses(List<GradeCourse> courses) => courses
    .where((course) => classifyGradeCourse(course) == GradeScoreKind.pass)
    .length;

/// Resolves semantic color for a numeric course score.
Color numericGradeScoreColor(BuildContext context, double score) {
  if (score >= 90) return GinkgoColors.statusSuccess.resolveFrom(context);
  if (score >= 80) return GinkgoColors.resourceBlue.resolveFrom(context);
  if (score >= 60) return CupertinoColors.label.resolveFrom(context);
  return GinkgoColors.statusDanger.resolveFrom(context);
}

/// Resolves the tone for a letter-grade badge (e.g. `优`, `A`, `不及格`).
StatusTone letterGradeTone(String score) {
  final normalized = score.trim().toLowerCase();
  if (_highLetterTokens.contains(normalized)) return StatusTone.accent;
  if (_failTokens.contains(normalized)) return StatusTone.danger;
  return StatusTone.neutral;
}
