import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:ginkgo_mirror/application/contracts.dart';

const String kGradeBaselineNamespace = 'grade_baseline_v1';
const String kGradeNoticeNamespace = 'grade_new_notice_v1';
const int _maxTrackedTerms = 8;

/// Account-isolated digest-only baseline map across up to [_maxTrackedTerms]
/// semesters so checking an older semester never wipes the current semester's
/// grade baseline. Stores SHA-256 digests rather than raw scores or names.
class GradeBaseline {
  const GradeBaseline({
    required this.terms,
    required this.updatedAt,
  });

  final Map<String, Map<String, String>> terms;
  final String updatedAt;

  Map<String, String>? entriesFor(String termId) => terms[termId];

  String encode() => jsonEncode({
    'version': 2,
    'terms': terms,
    'updatedAt': updatedAt,
  });

  static GradeBaseline? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final version = map['version'];
      final updatedAt = (map['updatedAt'] as String?)?.trim() ?? '';
      if (version == 2) {
        final rawTerms = map['terms'];
        if (rawTerms is! Map) return null;
        final parsed = <String, Map<String, String>>{};
        for (final entry in rawTerms.entries) {
          if (entry.key is! String || entry.value is! Map) continue;
          final termId = (entry.key as String).trim();
          if (termId.isEmpty) continue;
          final inner = <String, String>{};
          for (final item in (entry.value as Map).entries) {
            if (item.key is String && item.value is String) {
              inner[item.key as String] = item.value as String;
            }
          }
          parsed[termId] = inner;
        }
        return parsed.isEmpty
            ? null
            : GradeBaseline(terms: parsed, updatedAt: updatedAt);
      }
      // Backwards-compatible v1 single-term upgrade.
      if (version == 1) {
        final termId = (map['termId'] as String?)?.trim();
        final rawEntries = map['entries'];
        if (termId == null || termId.isEmpty || rawEntries is! Map) return null;
        final entries = <String, String>{};
        for (final e in rawEntries.entries) {
          if (e.key is String && e.value is String) {
            entries[e.key as String] = e.value as String;
          }
        }
        return GradeBaseline(
          terms: {termId: entries},
          updatedAt: updatedAt,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}

/// Privacy-safe count-only banner payload for newly detected grades.
class GradeNewNotice {
  const GradeNewNotice({
    required this.termId,
    required this.newCount,
    required this.updatedCount,
    required this.detectedAt,
  });

  final String termId;
  final int newCount;
  final int updatedCount;
  final String detectedAt;

  int get totalChanges => newCount + updatedCount;

  String encode() => jsonEncode({
    'version': 1,
    'termId': termId,
    'newCount': newCount,
    'updatedCount': updatedCount,
    'detectedAt': detectedAt,
  });

  static GradeNewNotice? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      if (map['version'] != 1) return null;
      final termId = (map['termId'] as String?)?.trim() ?? '';
      final newCount = map['newCount'];
      final updatedCount = map['updatedCount'];
      if (termId.isEmpty || newCount is! int || updatedCount is! int) {
        return null;
      }
      if (newCount < 0 || updatedCount < 0 || newCount + updatedCount == 0) {
        return null;
      }
      return GradeNewNotice(
        termId: termId,
        newCount: newCount,
        updatedCount: updatedCount,
        detectedAt: (map['detectedAt'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

class GradeDiffOutcome {
  const GradeDiffOutcome({
    required this.baseline,
    required this.isFirstBaseline,
    required this.newlyPublished,
    required this.scoreUpdated,
  });

  final GradeBaseline baseline;
  final bool isFirstBaseline;
  final List<GradeCourse> newlyPublished;
  final List<GradeCourse> scoreUpdated;

  bool get hasChanges => newlyPublished.isNotEmpty || scoreUpdated.isNotEmpty;
}

/// Compares a freshly loaded [GradeResponse] against [previous] for the same
/// term while preserving baselines for other terms. Establishing a term's first
/// baseline never reports false-positive alerts.
GradeDiffOutcome? diffGradeResponse(
  GradeBaseline? previous,
  GradeResponse current, {
  required String timestamp,
}) {
  final termId = current.termId.trim();
  if (current.failure != null || termId.isEmpty) return null;

  final nextEntries = <String, String>{};
  for (final course in current.courses) {
    final score = course.score.trim();
    if (score.isEmpty) continue;
    nextEntries[_courseKeyDigest(termId, course)] = _scoreDigest(score);
  }

  final mergedTerms = <String, Map<String, String>>{
    if (previous != null)
      for (final entry in previous.terms.entries)
        if (entry.key != termId) entry.key: entry.value,
    termId: nextEntries,
  };
  while (mergedTerms.length > _maxTrackedTerms) {
    mergedTerms.remove(mergedTerms.keys.first);
  }
  final nextBaseline = GradeBaseline(
    terms: mergedTerms,
    updatedAt: timestamp,
  );

  final previousTermEntries = previous?.entriesFor(termId);
  if (previousTermEntries == null) {
    return GradeDiffOutcome(
      baseline: nextBaseline,
      isFirstBaseline: true,
      newlyPublished: const [],
      scoreUpdated: const [],
    );
  }

  final newlyPublished = <GradeCourse>[];
  final scoreUpdated = <GradeCourse>[];
  for (final course in current.courses) {
    final score = course.score.trim();
    if (score.isEmpty) continue;
    final key = _courseKeyDigest(termId, course);
    final digest = _scoreDigest(score);
    final oldDigest = previousTermEntries[key];
    if (oldDigest == null) {
      newlyPublished.add(course);
    } else if (oldDigest != digest) {
      scoreUpdated.add(course);
    }
  }

  return GradeDiffOutcome(
    baseline: nextBaseline,
    isFirstBaseline: false,
    newlyPublished: newlyPublished,
    scoreUpdated: scoreUpdated,
  );
}

String _courseKeyDigest(String termId, GradeCourse course) =>
    sha256.convert(utf8.encode('$termId::${course.id}::${course.name}')).toString();

String _scoreDigest(String score) =>
    sha256.convert(utf8.encode(score)).toString();
