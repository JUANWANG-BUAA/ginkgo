import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

import 'graduate_presentation.dart';
import 'graduate_widgets.dart';

/// The three lenses on the graduate page: credit map, course list and the
/// student record.
class GraduateViewSwitcher extends StatelessWidget {
  const GraduateViewSwitcher({
    super.key,
    required this.view,
    required this.onChanged,
  });

  final GraduateView view;
  final ValueChanged<GraduateView> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      left: GinkgoSpacing.pageInset,
      top: GinkgoSpacing.pageInset,
      right: GinkgoSpacing.pageInset,
    ),
    child: MediaQuery.textScalerOf(context).scale(14) > 20
        ? ApplePickerTile<GraduateView>(
            title: '查看',
            value: view,
            values: GraduateView.values,
            label: _label,
            onSelected: onChanged,
          )
        : CupertinoSlidingSegmentedControl<GraduateView>(
            groupValue: view,
            children: const {
              GraduateView.credits: Padding(
                padding: EdgeInsets.all(GinkgoSpacing.sm),
                child: Text('学分地图'),
              ),
              GraduateView.courses: Padding(
                padding: EdgeInsets.all(GinkgoSpacing.sm),
                child: Text('课程'),
              ),
              GraduateView.profile: Padding(
                padding: EdgeInsets.all(GinkgoSpacing.sm),
                child: Text('学籍'),
              ),
            },
            onValueChanged: (value) {
              if (value != null) onChanged(value);
            },
          ),
  );

  String _label(GraduateView view) => switch (view) {
    GraduateView.credits => '学分地图',
    GraduateView.courses => '课程',
    GraduateView.profile => '学籍',
  };
}

/// Compact horizontal quick-jump strip connecting Graduate Admin directly to
/// closely related academic surfaces (Grades, Evaluation, Schedule, BYKC).
class GraduateQuickHub extends StatelessWidget {
  const GraduateQuickHub({super.key, required this.onOpenFeature});

  final ValueChanged<String> onOpenFeature;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        id: 'grades',
        label: '成绩与 GPA',
        icon: CupertinoIcons.chart_bar_alt_fill,
        color: GinkgoColors.resourcePurple,
      ),
      (
        id: 'exams',
        label: '考试安排',
        icon: CupertinoIcons.doc_checkmark_fill,
        color: GinkgoColors.accent,
      ),
      (
        id: 'teaching-evaluation',
        label: '课程评教',
        icon: CupertinoIcons.checkmark_rectangle,
        color: GinkgoColors.resourceTeal,
      ),
      (
        id: 'schedule',
        label: '周课表',
        icon: CupertinoIcons.calendar,
        color: GinkgoColors.resourceBlue,
      ),
      (
        id: 'bykc',
        label: '博雅课程',
        icon: CupertinoIcons.book_solid,
        color: GinkgoColors.accent,
      ),
    ];
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final surface = CupertinoColors.secondarySystemGroupedBackground
        .resolveFrom(context);
    final border = CupertinoColors.separator
        .resolveFrom(context)
        .withValues(alpha: dark ? 0.45 : 0.35);
    final labelColor = CupertinoColors.label.resolveFrom(context);

    return Padding(
      key: const Key('graduate-quick-hub'),
      padding: const EdgeInsets.only(top: GinkgoSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: GinkgoSpacing.edgeInsetsPage,
        child: Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: GinkgoSpacing.sm),
              CupertinoButton(
                key: Key('graduate-quick-${actions[i].id}'),
                padding: EdgeInsets.zero,
                minimumSize: GinkgoButtonTokens.minTarget,
                onPressed: () => onOpenFeature(actions[i].id),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                    border: Border.all(
                      color: border,
                      width: GinkgoSpacing.hairline,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GinkgoSpacing.md,
                      vertical: GinkgoSpacing.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          actions[i].icon,
                          size: GinkgoSpacing.pageInset,
                          color: actions[i].color,
                        ),
                        const SizedBox(width: GinkgoSpacing.small),
                        Text(
                          actions[i].label,
                          style: GinkgoTypography.footnote.copyWith(
                            color: labelColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact academic identity strip shown at the top of the credit map tab.
class GraduateIdentityBanner extends StatelessWidget {
  const GraduateIdentityBanner({
    super.key,
    required this.sections,
    required this.onOpenProfile,
  });

  final List<GraduateSection> sections;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final rows = sections.expand((s) => s.rows).toList(growable: false);
    if (rows.isEmpty) return const SizedBox.shrink();
    final rawPrimary =
        _findCleanField(rows, const ['学院', '院系']) ?? rows.first.detail;
    final primary = splitLeadingAcademicCode(rawPrimary).name;
    final rawMajor = _findCleanField(rows, const ['专业']);
    final meta = <String>[
      if (rawMajor != null) splitLeadingAcademicCode(rawMajor).name,
      ?_findCleanField(rows, const ['年级']),
      ?_findCleanField(rows, const ['培养层次', '层次']),
    ];
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return AppleSection(
      compactHeader: true,
      children: [
        AppleListTile(
          key: const Key('graduate-identity-banner'),
          leading: const GinkgoIconTile(
            icon: CupertinoIcons.person_crop_rectangle,
            size: GinkgoIconTokens.md,
            iconSize: GinkgoIconTokens.glyphMd,
            color: GinkgoColors.accent,
          ),
          title: Text(
            primary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GinkgoTypography.callout.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: meta.isEmpty
              ? Text(
                  '查看完整学籍信息',
                  style: GinkgoTypography.footnote.copyWith(color: secondary),
                )
              : Text(
                  meta.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GinkgoTypography.footnote.copyWith(color: secondary),
                ),
          trailing: const CupertinoListTileChevron(),
          onTap: onOpenProfile,
        ),
      ],
    );
  }
}

/// Loading, error and notice lines for one academic part.
class GraduatePartNotices extends StatelessWidget {
  const GraduatePartNotices({
    super.key,
    required this.title,
    required this.loading,
    required this.hasSections,
    required this.error,
    required this.notice,
    required this.onRetry,
  });

  final String title;
  final bool loading, hasSections;
  final String? error, notice;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final showFeedback = (!hasSections && loading) || error != null;
    if (!showFeedback && notice == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showFeedback)
          AppleSection(
            header: Text(title),
            children: [
              SectionFeedback(
                loading: loading && error == null,
                label: hasSections ? '正在更新$title…' : '正在加载$title…',
                hasData: hasSections,
                error: error,
                onRetry: onRetry,
              ),
            ],
          ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GinkgoSpacing.xl,
              vertical: GinkgoSpacing.md,
            ),
            child: Text(
              notice!,
              style: GinkgoTypography.footnote.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
      ],
    );
  }
}

/// Credit progress hero and (when no detailed credit map replaces it) the
/// legacy category groups of the school execution report.
class GraduateOverview extends StatelessWidget {
  const GraduateOverview({
    super.key,
    required this.sections,
    required this.expandedSections,
    required this.onExpanded,
    required this.onOpenCategory,
    required this.reportDataExpanded,
    required this.onReportDataExpanded,
    this.showCategories = true,
    this.showRawReportDisclosure = true,
  });

  final List<GraduateSection> sections;
  final Set<String> expandedSections;
  final void Function(String title, bool expanded) onExpanded;
  final ValueChanged<GraduateSection> onOpenCategory;
  final bool reportDataExpanded;
  final ValueChanged<bool> onReportDataExpanded;
  final bool showCategories;
  final bool showRawReportDisclosure;

  @override
  Widget build(BuildContext context) {
    if (sections.isEmpty) return const SizedBox.shrink();
    final summary = sections.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.progress != null)
          AppleSection(
            compactHeader: true,
            children: [GraduateCreditProgress(progress: summary.progress!)],
          ),
        if (showRawReportDisclosure)
          GraduateRawReportSection(
            summary: summary,
            expanded: reportDataExpanded,
            onExpanded: onReportDataExpanded,
          ),
        if (showCategories && sections.length > 1)
          AppleSection(
            header: const FeatureSectionTitle(
              '类别与课组',
              icon: CupertinoIcons.square_grid_2x2,
            ),
            children: [
              for (final section in sections.skip(1))
                GraduateCategoryRow(
                  section: section,
                  expanded: expandedSections.contains(section.title),
                  onExpanded: (value) => onExpanded(section.title, value),
                  onCourses: () => onOpenCategory(section),
                ),
            ],
          ),
      ],
    );
  }
}

/// Collapsible raw execution-report section placed quietly at the bottom of the
/// credit map view.
class GraduateRawReportSection extends StatelessWidget {
  const GraduateRawReportSection({
    super.key,
    required this.summary,
    required this.expanded,
    required this.onExpanded,
  });

  final GraduateSection summary;
  final bool expanded;
  final ValueChanged<bool> onExpanded;

  @override
  Widget build(BuildContext context) => AppleSection(
    children: [
      GraduateDisclosure(
        title: '报告原始数据',
        subtitle: summary.title,
        initiallyExpanded: expanded,
        onExpanded: onExpanded,
        children: [
          for (final row in summary.rows)
            SpocMetadataRow(
              label: row.title,
              value: row.detail,
              selectable: true,
            ),
        ],
      ),
    ],
  );
}

String? _findCleanField(List<GraduateRow> rows, List<String> keywords) {
  for (final row in rows) {
    final title = row.title.trim();
    final detail = row.detail.trim();
    if (isUpstreamMasked(detail)) continue;
    if (keywords.any((k) => title.contains(k))) return detail;
  }
  return null;
}
