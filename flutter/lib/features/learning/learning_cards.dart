import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

import 'learning_widgets.dart';

/// Deterministic accent color for a SPOC course, shared between course lists,
/// course hero headers, and resource sections.
Color learningCourseAccent(String seed, [String courseName = '']) =>
    spocCourseVisual(seed, courseName).color;

/// Grouped iOS inset row for a SPOC course, using curated subject iconography
/// instead of raw character monograms.
class LearningCourseCard extends StatelessWidget {
  const LearningCourseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.showTerm = false,
  });

  final LearningCourse course;
  final VoidCallback onTap;
  final bool showTerm;

  static const double _tileSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final visual = spocCourseVisual(course.id, course.name);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    final hasTeacher = presentText(course.teacher);
    final formattedTerm = formatSchoolTerm(course.term);
    final hasTerm = showTerm && formattedTerm.isNotEmpty;
    final teacherText = formatSpocTeachers(course.teacher);
    final metaParts = <String>[
      if (hasTeacher) teacherText,
      if (hasTerm) formattedTerm,
    ];

    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: GinkgoLayout.isDesktopPlatform(context)
            ? GinkgoLayout.desktopRowHeight
            : GinkgoLayout.rowHeight,
      ),
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsListTile,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ExcludeSemantics(
              child: GinkgoIconTile(
                icon: visual.icon,
                size: _tileSize,
                iconSize: GinkgoIconTokens.glyphMd,
                color: visual.color,
              ),
            ),
            const SizedBox(width: GinkgoSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    course.name,
                    maxLines: MediaQuery.textScalerOf(context).scale(17) > 24
                        ? null
                        : 2,
                    overflow: TextOverflow.ellipsis,
                    style: GinkgoTypography.bodyCondensed.copyWith(
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                      height: 1.3,
                    ),
                  ),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: GinkgoSpacing.xs),
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            CupertinoIcons.person_fill,
                            size: GinkgoIconTokens.glyphXs,
                            color: secondary,
                          ),
                        ),
                        const SizedBox(width: GinkgoSpacing.xs),
                        Expanded(
                          child: Text(
                            metaParts.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GinkgoTypography.footnote.copyWith(
                              color: secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: GinkgoSpacing.sm),
            const ExcludeSemantics(child: CupertinoListTileChevron()),
          ],
        ),
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: true,
        child: PressFeedback(
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: GinkgoButtonTokens.minTarget,
            onPressed: onTap,
            child: row,
          ),
        ),
      ),
    );
  }
}

/// Identity hero card at the top of [LearningCoursePage], combining curated
/// course iconography, normalized term metadata, and a native portal row.
class LearningCourseHeroCard extends StatelessWidget {
  const LearningCourseHeroCard({
    super.key,
    required this.course,
    this.onOpenSource,
  });

  final LearningCourse course;
  final VoidCallback? onOpenSource;

  @override
  Widget build(BuildContext context) {
    final visual = spocCourseVisual(course.id, course.name);
    final accent = CupertinoDynamicColor.resolve(visual.color, context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final dividerColor = GinkgoSurfaceTokens.dividerColor(context);

    final hasTeacher = presentText(course.teacher);
    final formattedTerm = formatSchoolTerm(course.term);
    final hasTerm = formattedTerm.isNotEmpty;

    return GinkgoCard(
      margin: const EdgeInsets.fromLTRB(
        GinkgoSpacing.pageInset,
        GinkgoSpacing.md,
        GinkgoSpacing.pageInset,
        GinkgoSpacing.sm,
      ),
      accent: accent,
      tinted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: GinkgoIconTile(
                    icon: visual.icon,
                    size: GinkgoIconTokens.lg,
                    iconSize: GinkgoIconTokens.glyphLg,
                    color: accent,
                  ),
                ),
                const SizedBox(width: GinkgoSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        style: GinkgoTypography.title2.copyWith(
                          color: labelColor,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (hasTeacher || hasTerm) ...[
                        const SizedBox(height: GinkgoSpacing.sm),
                        Wrap(
                          spacing: GinkgoSpacing.sm,
                          runSpacing: GinkgoSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (hasTerm)
                              SoftStatusTag(
                                label: formattedTerm,
                                icon: CupertinoIcons.calendar,
                                tone: StatusTone.neutral,
                              ),
                            if (hasTeacher)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.person_2_fill,
                                    size: GinkgoIconTokens.glyphXs,
                                    color: secondary,
                                  ),
                                  const SizedBox(width: GinkgoSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      formatSpocTeachers(course.teacher),
                                      style: GinkgoTypography.footnote.copyWith(
                                        color: secondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onOpenSource != null) ...[
            Padding(
              padding: GinkgoSpacing.edgeInsetsPage,
              child: ColoredBox(
                color: dividerColor,
                child: const SizedBox(height: GinkgoSpacing.hairline),
              ),
            ),
            AppleListTile(
              leading: Icon(
                CupertinoIcons.globe,
                size: GinkgoIconTokens.glyphMd,
                color: accent,
              ),
              title: Text(
                '前往课程官网',
                style: GinkgoTypography.callout.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: Icon(
                CupertinoIcons.arrow_up_right,
                size: GinkgoIconTokens.glyphSm,
                color: accent,
              ),
              onTap: onOpenSource,
            ),
          ],
        ],
      ),
    );
  }
}

/// Announcement row card inside a SPOC course.
class LearningAnnouncementCard extends StatelessWidget {
  const LearningAnnouncementCard({
    super.key,
    required this.announcement,
    required this.onTap,
  });

  final CourseAnnouncement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: GinkgoSpacing.pageInset,
          vertical: GinkgoSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const ExcludeSemantics(
              child: GinkgoIconTile(
                icon: CupertinoIcons.bell_fill,
                size: GinkgoIconTokens.md,
                iconSize: GinkgoIconTokens.glyphMd,
                color: GinkgoColors.accent,
              ),
            ),
            const SizedBox(width: GinkgoSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GinkgoTypography.bodyCondensed.copyWith(
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.xs),
                  Text(
                    announcement.publishedAt ?? '发布时间未标注',
                    style: GinkgoTypography.caption.copyWith(color: secondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: GinkgoSpacing.sm),
            const ExcludeSemantics(child: CupertinoListTileChevron()),
          ],
        ),
      ),
    );
  }
}

/// Read-only assessment row with status iconography and color-coded tags.
class LearningAssessmentCard extends StatelessWidget {
  const LearningAssessmentCard({
    super.key,
    required this.item,
    required this.fallbackSummary,
  });

  final CourseAssessment item;
  final String fallbackSummary;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final hasAny =
        item.startsAt != null || item.dueAt != null || item.score != null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: GinkgoSpacing.pageInset,
        vertical: GinkgoSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: GinkgoIconTile(
              icon: CupertinoIcons.doc_checkmark_fill,
              size: GinkgoIconTokens.md,
              iconSize: GinkgoIconTokens.glyphMd,
              color: item.score != null
                  ? GinkgoColors.statusSuccess
                  : GinkgoColors.resourcePurple,
            ),
          ),
          const SizedBox(width: GinkgoSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: GinkgoTypography.bodyCondensed.copyWith(
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                ),
                const SizedBox(height: GinkgoSpacing.xs),
                if (!hasAny)
                  Text(
                    fallbackSummary,
                    style: GinkgoTypography.caption.copyWith(color: secondary),
                  )
                else
                  Wrap(
                    spacing: GinkgoSpacing.sm,
                    runSpacing: GinkgoSpacing.xs,
                    children: [
                      if (item.startsAt != null)
                        SoftStatusTag(
                          label: '开始 ${item.startsAt}',
                          icon: CupertinoIcons.play_fill,
                          tone: StatusTone.neutral,
                        ),
                      if (item.dueAt != null)
                        SoftStatusTag(
                          label: '截止 ${item.dueAt}',
                          icon: CupertinoIcons.clock_fill,
                          tone: StatusTone.pending,
                        ),
                      if (item.score != null)
                        SoftStatusTag(
                          label: '成绩 ${item.score}',
                          icon: CupertinoIcons.star_fill,
                          tone: StatusTone.success,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
