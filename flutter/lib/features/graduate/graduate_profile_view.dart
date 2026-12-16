import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'graduate_presentation.dart';
import 'graduate_sections.dart';

/// Raw/fallback student record fields rendered with iOS LabeledContent rows.
class GraduateProfileSection extends StatelessWidget {
  const GraduateProfileSection({super.key, required this.section});

  final GraduateSection section;

  @override
  Widget build(BuildContext context) => AppleSection(
    header: Text(section.title),
    children: [
      for (final row in section.rows) _profileMetadataRow(context, row),
    ],
  );
}

/// The student record lens: an authentic iOS profile identity hero card with
/// academic code stripping, structured tags, and non-duplicative detail rows.
class GraduateProfileView extends StatelessWidget {
  const GraduateProfileView({
    super.key,
    required this.sections,
    required this.loading,
    required this.hasSections,
    required this.error,
    required this.notice,
    required this.onRetry,
  });

  final List<GraduateSection>? sections;
  final bool loading, hasSections;
  final String? error, notice;
  final VoidCallback onRetry;

  static const _heroCollegeKeywords = ['学院', '院系'];
  static const _heroMajorKeywords = ['专业'];
  static const _heroLevelKeywords = ['培养层次', '层次'];
  static const _heroStudyModeKeywords = ['学习方式'];
  static const _heroGradeKeywords = ['年级'];
  static const _heroCampusKeywords = ['校区'];
  static const _enrollmentKeywords = ['学籍状态'];

  @override
  Widget build(BuildContext context) {
    final rows = sections?.expand((s) => s.rows).toList(growable: false) ?? [];
    final collegeRow = _findRow(rows, _heroCollegeKeywords);
    final majorRow = _findRow(rows, _heroMajorKeywords);
    final levelRow = _findRow(rows, _heroLevelKeywords);
    final studyModeRow = _findRow(rows, _heroStudyModeKeywords);
    final gradeRow = _findRow(rows, _heroGradeKeywords);
    final campusRow = _findRow(rows, _heroCampusKeywords);
    final statusRow = _findRow(rows, _enrollmentKeywords);

    final collegeParsed = collegeRow == null
        ? null
        : splitLeadingAcademicCode(collegeRow.detail);
    final majorParsed = majorRow == null
        ? null
        : splitLeadingAcademicCode(majorRow.detail);
    final showHero = collegeParsed != null || majorParsed != null;

    final heroConsumed = <GraduateRow>{
      ?collegeRow,
      ?majorRow,
      ?levelRow,
      ?studyModeRow,
      ?gradeRow,
      ?campusRow,
      if (statusRow != null && !isUpstreamMasked(statusRow.detail)) statusRow,
    };

    final detailRows = <Widget>[];
    var hasMasked = false;
    if (showHero) {
      for (final row in rows) {
        if (heroConsumed.contains(row)) continue;
        if (isUpstreamMasked(row.detail)) hasMasked = true;
        detailRows.add(_profileMetadataRow(context, row));
      }
      final existingTitles = {for (final r in rows) r.title.trim()};
      if (majorParsed?.code != null && !existingTitles.contains('专业代码')) {
        detailRows.add(
          SpocMetadataRow(
            label: '专业代码',
            value: majorParsed!.code!,
            selectable: true,
          ),
        );
      }
      if (collegeParsed?.code != null && !existingTitles.contains('学院代码')) {
        detailRows.add(
          SpocMetadataRow(
            label: '学院代码',
            value: collegeParsed!.code!,
            selectable: true,
          ),
        );
      }
    }

    final levelText = levelRow?.detail.trim();
    final modeText = studyModeRow?.detail.trim();
    final combinedLevelMode = [
      if (levelText != null && levelText.isNotEmpty) levelText,
      if (modeText != null && modeText.isNotEmpty) modeText,
    ].join(' · ');

    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHero)
          AppleSection(
            compactHeader: true,
            children: [
              Padding(
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const GinkgoIconTile(
                          icon: CupertinoIcons.person_crop_rectangle_fill,
                          size: GinkgoIconTokens.lg,
                          iconSize: GinkgoIconTokens.glyphLg,
                          color: GinkgoColors.accent,
                        ),
                        const SizedBox(width: GinkgoSpacing.inset),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                majorParsed?.name ?? collegeParsed!.name,
                                style: GinkgoTypography.title2.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: labelColor,
                                ),
                              ),
                              if (majorParsed != null &&
                                  collegeParsed != null) ...[
                                const SizedBox(height: GinkgoSpacing.xxs),
                                Text(
                                  collegeParsed.name,
                                  style: GinkgoTypography.subheadline.copyWith(
                                    color: secondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (combinedLevelMode.isNotEmpty ||
                        gradeRow != null ||
                        campusRow != null ||
                        (statusRow != null &&
                            !isUpstreamMasked(statusRow.detail))) ...[
                      const SizedBox(height: GinkgoSpacing.inset),
                      Wrap(
                        spacing: GinkgoSpacing.sm,
                        runSpacing: GinkgoSpacing.small,
                        children: [
                          if (combinedLevelMode.isNotEmpty)
                            SoftStatusTag(
                              label: combinedLevelMode,
                              tone: StatusTone.accent,
                            ),
                          if (gradeRow != null)
                            SoftStatusTag(
                              label: gradeRow.detail.trim(),
                              tone: StatusTone.neutral,
                            ),
                          if (campusRow != null)
                            SoftStatusTag(
                              label: campusRow.detail.trim(),
                              tone: StatusTone.neutral,
                              icon: CupertinoIcons.location_solid,
                            ),
                          if (statusRow != null &&
                              !isUpstreamMasked(statusRow.detail))
                            SoftStatusTag(
                              label: statusRow.detail.trim(),
                              tone: StatusTone.success,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        GraduatePartNotices(
          title: '学籍信息',
          loading: loading,
          hasSections: hasSections,
          error: error,
          notice: notice,
          onRetry: onRetry,
        ),
        if (showHero && detailRows.isNotEmpty)
          AppleSection(
            header: const TodaySectionHeader(
              title: '学籍与代码详情',
              icon: CupertinoIcons.doc_text_fill,
              iconColor: GinkgoColors.accent,
            ),
            footer: hasMasked
                ? const Text('标有“系统已脱敏”的字段由学校教务系统脱敏返回，如需核对请前往研究生院官网。')
                : null,
            children: detailRows,
          )
        else if (!showHero)
          for (final section in sections ?? <GraduateSection>[])
            GraduateProfileSection(section: section),
        if (sections?.isEmpty == true)
          const AppleSection(
            children: [
              AppleEmptyState(title: '暂无学籍信息', description: '学校未返回可展示的学籍字段。'),
            ],
          ),
      ],
    );
  }
}

GraduateRow? _findRow(List<GraduateRow> rows, List<String> keywords) {
  for (final row in rows) {
    final title = row.title.trim();
    final detail = row.detail.trim();
    if (detail.isEmpty) continue;
    if (keywords.any((k) => title.contains(k))) return row;
  }
  return null;
}

Widget _profileMetadataRow(BuildContext context, GraduateRow row) {
  if (isUpstreamMasked(row.detail)) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsFact,
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.title,
              style: GinkgoTypography.subheadline.copyWith(color: secondary),
            ),
          ),
          const SizedBox(width: GinkgoSpacing.md),
          const SoftStatusTag(
            label: '系统已脱敏',
            tone: StatusTone.neutral,
            icon: CupertinoIcons.eye_slash_fill,
          ),
        ],
      ),
    );
  }
  return SpocMetadataRow(
    label: row.title,
    value: row.detail.trim(),
    selectable: true,
  );
}
