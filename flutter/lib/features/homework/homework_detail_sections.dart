import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/homework/homework_widgets.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

/// Top identity banner on [HomeworkDetailPage] matching the course accent
/// instead of a generic decorative icon.
class HomeworkDetailHeroCard extends StatelessWidget {
  const HomeworkDetailHeroCard({
    super.key,
    required this.item,
    required this.effectiveStatus,
    required this.effectiveDueAt,
    required this.clock,
  });

  final HomeworkItem item;
  final HomeworkStatus effectiveStatus;
  final String? effectiveDueAt;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    final courseVisual = spocCourseVisual(item.courseId ?? '', item.courseName);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final roleLabel = isNonStudentCourseRole(item.courseRole)
        ? homeworkCourseRoleLabel(item.courseRole)
        : null;
    final subtitleText = roleLabel != null
        ? '${item.courseName} · $roleLabel'
        : item.courseName;

    return GinkgoCard(
      margin: const EdgeInsets.fromLTRB(
        GinkgoSpacing.pageInset,
        GinkgoSpacing.md,
        GinkgoSpacing.pageInset,
        GinkgoSpacing.sm,
      ),
      padding: GinkgoSpacing.edgeInsetsCard,
      accent: courseVisual.color,
      tinted: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: GinkgoIconTile(
              icon: courseVisual.icon,
              size: GinkgoIconTokens.lg,
              iconSize: GinkgoIconTokens.glyphLg,
              color: courseVisual.color,
            ),
          ),
          const SizedBox(width: GinkgoSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: GinkgoTypography.title2.copyWith(
                    fontSize: GinkgoTypography.focusTitleSize,
                    color: labelColor,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: GinkgoSpacing.sm),
                Wrap(
                  spacing: GinkgoSpacing.sm,
                  runSpacing: GinkgoSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    HomeworkStatusBadge(
                      status: effectiveStatus,
                      dueAt: effectiveDueAt,
                      clock: clock,
                    ),
                    Text(
                      subtitleText,
                      style: GinkgoTypography.footnote.copyWith(
                        color: secondary,
                        fontWeight: FontWeight.w500,
                      ),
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

/// State-aware deadline / receipt summary card (`Key('homework-deadline-summary')`).
///
/// Submitted assignments show a calm receipt card and suppress both the live
/// countdown and the urgent `00:00` warning. Pending assignments surface the
/// relative countdown and a compact evening-before callout for `00:00` cutoffs.
class HomeworkDeadlineCard extends StatelessWidget {
  const HomeworkDeadlineCard({
    super.key,
    required this.submitted,
    required this.statusLabel,
    required this.dueAt,
    required this.submittedAt,
    required this.clock,
  });

  final bool submitted;
  final String statusLabel;
  final String? dueAt;
  final String? submittedAt;
  final DateTime clock;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;

    if (submitted) {
      final successColor = AppleDesign.statusSuccess.resolveFrom(context);
      final submittedTime = submittedAt?.trim().isNotEmpty == true
          ? schoolTimestampLabel(submittedAt)
          : null;
      return GinkgoCard(
        key: const Key('homework-deadline-summary'),
        margin: const EdgeInsets.fromLTRB(
          GinkgoSpacing.pageInset,
          GinkgoSpacing.xs,
          GinkgoSpacing.pageInset,
          GinkgoSpacing.sm,
        ),
        padding: GinkgoSpacing.edgeInsetsCard,
        accent: AppleDesign.statusSuccess,
        tinted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  size: GinkgoIconTokens.glyphLg,
                  color: successColor,
                ),
                const SizedBox(width: GinkgoSpacing.sm),
                Expanded(
                  child: Text(
                    '作业已提交',
                    style: GinkgoTypography.headline.copyWith(
                      color: successColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (submittedTime != null) ...[
              const SizedBox(height: GinkgoSpacing.xs),
              Text(
                '提交时间 · $submittedTime',
                style: GinkgoTypography.subheadline.copyWith(
                  color: labelColor,
                  fontFeatures: GinkgoTypography.tabularDigits,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (dueAt?.trim().isNotEmpty == true) ...[
              const SizedBox(height: GinkgoSpacing.xs),
              Text(
                '原截止时间 · 北京时间 ${homeworkTimestampLabel(dueAt)}',
                style: GinkgoTypography.footnote.copyWith(
                  color: secondary,
                  fontFeatures: GinkgoTypography.tabularDigits,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final isOverdue = isHomeworkOverdue(dueAt, clock);
    final relative = homeworkRelativeDeadline(dueAt, clock);
    final instant = parseSchoolTimestamp(dueAt);
    final tintColor = homeworkDeadlineTint(dueAt, clock).resolveFrom(context);
    final amberText = AppleDesign.statusPending.resolveFrom(context);
    final calloutBg = (dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706))
        .withValues(alpha: dark ? 0.18 : 0.09);

    String? midnightHint;
    if (instant != null &&
        isHomeworkMidnight(instant) &&
        instant.difference(clock) > const Duration(minutes: 1)) {
      final prev = instant.subtract(const Duration(days: 1));
      final prevWeekday = schoolWeekdays[prev.weekday - 1];
      midnightHint = '建议在 ${prev.month}月${prev.day}日（$prevWeekday）23:59 前完成提交';
    }

    return GinkgoCard(
      key: const Key('homework-deadline-summary'),
      margin: const EdgeInsets.fromLTRB(
        GinkgoSpacing.pageInset,
        GinkgoSpacing.xs,
        GinkgoSpacing.pageInset,
        GinkgoSpacing.sm,
      ),
      padding: GinkgoSpacing.edgeInsetsCard,
      accent: isOverdue
          ? AppleDesign.statusDanger
          : homeworkDeadlineTint(dueAt, clock),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '截止时间 · 北京时间',
                  style: GinkgoTypography.footnote.copyWith(
                    color: secondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                isOverdue && statusLabel == '待提交' ? '已截止 · 未提交' : statusLabel,
                style: GinkgoTypography.caption.copyWith(
                  color: tintColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.xs),
          Text(
            homeworkTimestampLabel(dueAt),
            style: GinkgoTypography.title2.copyWith(
              color: labelColor,
              fontWeight: FontWeight.w700,
              fontFeatures: GinkgoTypography.tabularDigits,
            ),
          ),
          if (relative != null) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              relative,
              style: GinkgoTypography.subheadline.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: GinkgoTypography.tabularDigits,
                color: isOverdue
                    ? AppleDesign.statusDanger.resolveFrom(context)
                    : tintColor,
              ),
            ),
          ],
          if (midnightHint != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: calloutBg,
                borderRadius: BorderRadius.circular(GinkgoRadii.compact),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: GinkgoSpacing.md,
                  vertical: GinkgoSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      CupertinoIcons.exclamationmark_circle_fill,
                      size: GinkgoIconTokens.glyphSm,
                      color: amberText,
                    ),
                    const SizedBox(width: GinkgoSpacing.sm),
                    Expanded(
                      child: Text(
                        midnightHint,
                        style: GinkgoTypography.caption.copyWith(
                          color: amberText,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Assignment description card with cleaned plain-text paragraphs or a calm
/// empty state when the instructor did not enter prose instructions.
class HomeworkDescriptionSection extends StatelessWidget {
  const HomeworkDescriptionSection({
    super.key,
    required this.content,
    this.accentColor = GinkgoColors.accent,
  });

  final String? content;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final trimmed = content?.trim();
    final hasContent = trimmed != null && trimmed.isNotEmpty;
    return AppleSection(
      header: TodaySectionHeader(
        title: '作业说明',
        icon: CupertinoIcons.doc_text,
        iconColor: accentColor,
      ),
      children: [
        if (hasContent)
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SpocSelectableText(
                formatHomeworkBody(trimmed),
                style: GinkgoTypography.callout.copyWith(
                  textBaseline: TextBaseline.alphabetic,
                  height: 1.55,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ),
          )
        else
          const AppleEmptyState(
            icon: CupertinoIcons.doc_text,
            title: '老师暂未填写文字说明',
            description: '如有具体要求，请查看下方附件或前往官网。',
          ),
      ],
    );
  }
}

/// Grouped iOS LabeledContent card replacing stacked `_field` boxes.
class HomeworkMetadataSection extends StatelessWidget {
  const HomeworkMetadataSection({
    super.key,
    required this.item,
    required this.detail,
    this.submitted = false,
  });

  final HomeworkItem item;
  final HomeworkDetailResponse detail;
  final bool submitted;

  @override
  Widget build(BuildContext context) {
    final hasSubmittedAt = detail.submittedAt?.trim().isNotEmpty == true;
    final submittedLabel = hasSubmittedAt
        ? schoolTimestampLabel(detail.submittedAt)
        : '尚未提交';
    final scoreLabel = formatSpocScoreValue(detail.score ?? item.score);

    return AppleSection(
      header: TodaySectionHeader(
        title: '课程与时间',
        icon: CupertinoIcons.info_circle,
        iconColor: GinkgoColors.accent,
      ),
      children: [
        SpocMetadataRow(
          label: '授课教师',
          value: formatSpocTeachers(item.teacherName),
          icon: CupertinoIcons.person_2,
          selectable: true,
        ),
        SpocMetadataRow(
          label: '发布时间',
          value: schoolTimestampLabel(detail.publishedAt ?? item.publishedAt),
          icon: CupertinoIcons.calendar,
        ),
        if (!(submitted && hasSubmittedAt))
          SpocMetadataRow(
            label: '提交时间',
            value: submittedLabel,
            icon: CupertinoIcons.clock,
          ),
        SpocMetadataRow(
          label: '作业分值',
          value: scoreLabel,
          icon: CupertinoIcons.rosette,
        ),
      ],
    );
  }
}
