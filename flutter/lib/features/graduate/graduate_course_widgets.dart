import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

import 'graduate_presentation.dart';

/// Trailing completion status tag shared by course rows and detail heroes.
class GraduateCourseStatusTag extends StatelessWidget {
  const GraduateCourseStatusTag({super.key, required this.completed});

  final bool? completed;

  @override
  Widget build(BuildContext context) => switch (completed) {
    true => const SoftStatusTag(
      label: '已完成',
      tone: StatusTone.success,
      icon: CupertinoIcons.checkmark_circle_fill,
    ),
    false => const SoftStatusTag(
      label: '在修中',
      tone: StatusTone.pending,
      showDot: true,
    ),
    null => const SoftStatusTag(label: '待确认', tone: StatusTone.uncertain),
  };
}

/// The credit and completion badges of one course (used on course detail hero).
class GraduateCourseBadges extends StatelessWidget {
  const GraduateCourseBadges({super.key, required this.row});

  final GraduateRow row;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: GinkgoSpacing.sm,
    runSpacing: GinkgoSpacing.xs,
    children: [
      SoftStatusTag(
        label: row.credit == null ? '学分未提供' : '${academicNumber(row.credit)} 学分',
        tone: StatusTone.neutral,
      ),
      GraduateCourseStatusTag(completed: row.completed),
    ],
  );
}

/// Compact 2-line inset course row designed to sit inside a parent-category
/// [AppleSection] without floating per-card shadows or dangling middots.
class GraduateCourseCard extends StatelessWidget {
  const GraduateCourseCard({
    super.key,
    required this.entry,
    this.showSubgroup = true,
  });

  final GraduateCourseEntry entry;
  final bool showSubgroup;

  static const double _narrowBreakpoint = 300.0;
  static const double _largeScaleThreshold = 1.3;
  static const EdgeInsets _semesterPadding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.small,
    vertical: GinkgoSpacing.xxs,
  );

  @override
  Widget build(BuildContext context) {
    final row = entry.row;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);
    final subgroup = showSubgroup
        ? splitGraduateCategory(entry.section).subgroup
        : null;
    final rawSemester = row.semester?.trim();
    final semester = (rawSemester != null && rawSemester.isNotEmpty)
        ? formatGraduateSemester(rawSemester)
        : null;
    final creditLabel = row.credit == null
        ? '学分未提供'
        : '${academicNumber(row.credit)} 学分';

    return PressFeedback(
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => GraduateCourseDetails(entry: entry),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: GinkgoLayout.rowHeight),
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsFact,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < _narrowBreakpoint ||
                    MediaQuery.textScalerOf(context).scale(1) >=
                        _largeScaleThreshold;
                final title = Text(
                  row.title,
                  maxLines: stacked ? null : 2,
                  overflow: stacked
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: GinkgoTypography.bodyCondensed.copyWith(
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                    height: 1.3,
                  ),
                );
                final metadata = Wrap(
                  spacing: GinkgoSpacing.sm,
                  runSpacing: GinkgoSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (subgroup != null && subgroup.isNotEmpty)
                      Text(
                        subgroup,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.caption.copyWith(
                          color: secondary,
                        ),
                      ),
                    if (semester != null)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: GinkgoColors.tertiarySystemFill.resolveFrom(
                            context,
                          ),
                          borderRadius: BorderRadius.circular(
                            GinkgoRadii.badge,
                          ),
                        ),
                        child: Padding(
                          padding: _semesterPadding,
                          child: Text(
                            semester,
                            style: GinkgoTypography.caption2.copyWith(
                              color: tertiary,
                              fontWeight: FontWeight.w500,
                              fontFeatures: GinkgoTypography.tabularDigits,
                            ),
                          ),
                        ),
                      ),
                    Text(
                      creditLabel,
                      style: GinkgoTypography.caption.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: GinkgoTypography.tabularDigits,
                      ),
                    ),
                  ],
                );
                final statusTag = GraduateCourseStatusTag(
                  completed: row.completed,
                );

                if (stacked) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            title,
                            const SizedBox(height: GinkgoSpacing.small),
                            metadata,
                            const SizedBox(height: GinkgoSpacing.sm),
                            statusTag,
                          ],
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      const CupertinoListTileChevron(),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title,
                          const SizedBox(height: GinkgoSpacing.small),
                          metadata,
                        ],
                      ),
                    ),
                    const SizedBox(width: GinkgoSpacing.md),
                    statusTag,
                    const SizedBox(width: GinkgoSpacing.sm),
                    const CupertinoListTileChevron(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The school record of one cultivation-plan course.
class GraduateCourseDetails extends StatelessWidget {
  const GraduateCourseDetails({super.key, required this.entry});

  final GraduateCourseEntry entry;

  @override
  Widget build(BuildContext context) {
    final split = splitGraduateCategory(entry.section);
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('培养方案课程')),
      child: SafeArea(
        child: ListView(
          children: [
            GinkgoCard(
              tinted: true,
              accent: GinkgoColors.accent,
              margin: const EdgeInsets.only(
                left: GinkgoSpacing.pageInset,
                top: GinkgoSpacing.md,
                right: GinkgoSpacing.pageInset,
              ),
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.row.title,
                    style: GinkgoTypography.title2.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  GraduateCourseBadges(row: entry.row),
                ],
              ),
            ),
            AppleSection(
              header: const Text('课程信息'),
              children: [
                SpocMetadataRow(label: '所属大类', value: split.parent),
                if (split.subgroup != null)
                  SpocMetadataRow(label: '所属课组', value: split.subgroup!),
                SpocMetadataRow(
                  label: '开课学期',
                  value: entry.row.semester ?? '学校未提供',
                ),
              ],
            ),
            AppleSection(
              header: const Text('学校执行报告'),
              children: [
                SpocMetadataRow(
                  label: '原始记录',
                  value: entry.row.detail,
                  selectable: true,
                ),
              ],
            ),
            const SizedBox(height: GinkgoSpacing.xl),
          ],
        ),
      ),
    );
  }
}
