import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/application/graduate_credit_map.dart';

/// Warm soft-amber fill for pending / in-progress credit bar segments so
/// unconfirmed credits never look like completed green or heavy brown blocks.
const CupertinoDynamicColor graduatePendingBarColor =
    CupertinoDynamicColor.withBrightness(
      color: Color(0xA6F59E0B),
      darkColor: Color(0x8CFBBF24),
    );

/// Crisp amber legend dot / label color matching [graduatePendingBarColor].
const CupertinoDynamicColor graduatePendingLegendColor =
    CupertinoDynamicColor.withBrightness(
      color: Color(0xFFD97706),
      darkColor: Color(0xFFFBBF24),
    );

final _leadingAcademicCodePattern = RegExp(r'^(\d{2,10})\s+(.+)$');
final _upstreamMaskPattern = RegExp(r'^\*+$');
final _semesterPattern = RegExp(
  r'^(\d{4})-(\d{4})学年\s*第([一二三123])学期$',
);

/// Extracts a leading numeric academic/department code (e.g. `085406 控制工程`
/// -> `(code: '085406', name: '控制工程')`), keeping unmatched strings intact.
({String? code, String name}) splitLeadingAcademicCode(String raw) {
  final trimmed = raw.trim();
  final match = _leadingAcademicCodePattern.firstMatch(trimmed);
  if (match == null) return (code: null, name: trimmed);
  return (code: match.group(1)!, name: match.group(2)!.trim());
}

/// Returns `true` when an upstream profile value is empty or masked with `*`.
bool isUpstreamMasked(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty || _upstreamMaskPattern.hasMatch(trimmed);
}

/// Formats verbose upstream semester strings (`2026-2027学年 第一学期` -> `2026 秋`)
/// while preserving any custom/unrecognized label verbatim.
String formatGraduateSemester(String raw) {
  final trimmed = raw.trim();
  final match = _semesterPattern.firstMatch(trimmed);
  if (match == null) return trimmed;
  final startYear = match.group(1)!;
  final termToken = match.group(3)!;
  final season = switch (termToken) {
    '一' || '1' => '秋',
    '二' || '2' => '春',
    '三' || '3' => '夏',
    _ => '',
  };
  return season.isEmpty ? trimmed : '$startYear $season';
}

/// Splits a cultivation-plan category path on ` · ` into parent & subgroup.
({String parent, String? subgroup}) splitGraduateCategory(String section) {
  final idx = section.indexOf(' · ');
  if (idx < 0) return (parent: section.trim(), subgroup: null);
  final parent = section.substring(0, idx).trim();
  final sub = section.substring(idx + 3).trim();
  if (parent.isEmpty) return (parent: section.trim(), subgroup: null);
  return (parent: parent, subgroup: sub.isEmpty ? null : sub);
}

/// A child subgroup attached under a parent [GraduateCreditCategoryGroup].
class GraduateCreditChildItem {
  const GraduateCreditChildItem({
    required this.node,
    required this.shortTitle,
  });

  final GraduateCreditNode node;
  final String shortTitle;
}

/// Pure presentation grouping of upstream credit map nodes into 2 levels
/// (parent category card + nested subgroup rows), performing zero arithmetic.
class GraduateCreditCategoryGroup {
  const GraduateCreditCategoryGroup({
    required this.title,
    this.parentNode,
    this.children = const [],
  });

  final String title;
  final GraduateCreditNode? parentNode;
  final List<GraduateCreditChildItem> children;
}

/// Groups flat upstream [nodes] containing `Parent · Subgroup` paths into
/// cohesive parent/child cards while preserving upstream sequence.
List<GraduateCreditCategoryGroup> groupGraduateCreditNodes(
  List<GraduateCreditNode> nodes,
) {
  final groups = <_MutableCreditGroup>[];
  final byTitle = <String, _MutableCreditGroup>{};

  for (final node in nodes) {
    final split = splitGraduateCategory(node.title);
    if (split.subgroup == null) {
      final existing = byTitle[split.parent];
      if (existing != null && existing.parentNode == null) {
        existing.parentNode = node;
      } else {
        final created = _MutableCreditGroup(title: node.title, parentNode: node);
        byTitle[node.title] = created;
        groups.add(created);
      }
    } else {
      final parentGroup = byTitle.putIfAbsent(split.parent, () {
        final created = _MutableCreditGroup(title: split.parent);
        groups.add(created);
        return created;
      });
      parentGroup.children.add(
        GraduateCreditChildItem(node: node, shortTitle: split.subgroup!),
      );
    }
  }

  return [
    for (final g in groups)
      GraduateCreditCategoryGroup(
        title: g.title,
        parentNode: g.parentNode,
        children: List<GraduateCreditChildItem>.unmodifiable(g.children),
      ),
  ];
}

class _MutableCreditGroup {
  _MutableCreditGroup({required this.title, this.parentNode});

  final String title;
  GraduateCreditNode? parentNode;
  final List<GraduateCreditChildItem> children = [];
}

/// Groups cultivation-plan courses by their top-level parent category.
class GraduateCourseGroup {
  const GraduateCourseGroup({
    required this.parentCategory,
    required this.entries,
  });

  final String parentCategory;
  final List<GraduateCourseEntry> entries;
}

/// Groups [entries] by their top-level parent category (`Parent · Subgroup` ->
/// `Parent`), preserving upstream encounter order.
List<GraduateCourseGroup> groupGraduateCoursesByParent(
  List<GraduateCourseEntry> entries,
) {
  final order = <String>[];
  final buckets = <String, List<GraduateCourseEntry>>{};
  for (final entry in entries) {
    final parent = splitGraduateCategory(entry.section).parent;
    final list = buckets[parent];
    if (list == null) {
      order.add(parent);
      buckets[parent] = [entry];
    } else {
      list.add(entry);
    }
  }
  return [
    for (final parent in order)
      GraduateCourseGroup(
        parentCategory: parent,
        entries: List<GraduateCourseEntry>.unmodifiable(buckets[parent]!),
      ),
  ];
}
