import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

import 'grades_presentation.dart';

/// Compact inset row representing one course grade inside [AppleSection].
class GradeCourseRow extends StatelessWidget {
  const GradeCourseRow({super.key, required this.course, required this.term});

  final GradeCourse course;
  final String term;

  static const double _narrowBreakpoint = 300.0;
  static const double _largeScaleThreshold = 1.3;
  static const double _maxScoreWidthFactor = 0.42;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);
    final creditLabel = course.credit == null
        ? '学分未提供'
        : '${academicNumber(course.credit!)} 学分';
    final courseType = course.courseType?.trim();

    return PressFeedback(
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => _GradeCourseDetails(course: course, term: term),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: GinkgoLayout.rowHeight),
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsFact,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final stacked =
                    constraints.maxWidth < _narrowBreakpoint ||
                    scale >= _largeScaleThreshold;
                final heading = Text(
                  course.name,
                  maxLines: stacked ? null : 2,
                  overflow: stacked ? TextOverflow.visible : TextOverflow.ellipsis,
                  style: GinkgoTypography.bodyCondensed.copyWith(
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                    height: 1.3,
                  ),
                );
                final metaStyle = GinkgoTypography.footnote.copyWith(
                  color: secondary,
                  fontFeatures: GinkgoTypography.tabularDigits,
                );
                final metadata = Wrap(
                  spacing: GinkgoSpacing.sm,
                  runSpacing: GinkgoSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(creditLabel, style: metaStyle),
                    if (courseType != null && courseType.isNotEmpty) ...[
                      Text('·', style: metaStyle.copyWith(color: tertiary)),
                      Text(courseType, style: metaStyle),
                    ],
                  ],
                );
                final scoreWidget = _GradeScoreTrailing(
                  course: course,
                  alignStart: stacked,
                );

                if (stacked) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading,
                            const SizedBox(height: GinkgoSpacing.xs),
                            metadata,
                            const SizedBox(height: GinkgoSpacing.sm),
                            scoreWidget,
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
                          heading,
                          const SizedBox(height: GinkgoSpacing.xs),
                          metadata,
                        ],
                      ),
                    ),
                    const SizedBox(width: GinkgoSpacing.md),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * _maxScoreWidthFactor,
                      ),
                      child: scoreWidget,
                    ),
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

class _GradeScoreTrailing extends StatelessWidget {
  const _GradeScoreTrailing({required this.course, this.alignStart = false});

  final GradeCourse course;
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final kind = classifyGradeCourse(course);
    final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final alignment = alignStart ? CrossAxisAlignment.start : CrossAxisAlignment.end;
    final textAlign = alignStart ? TextAlign.start : TextAlign.end;

    final Widget scoreDisplay;
    final String fallbackType;
    switch (kind) {
      case GradeScoreKind.numeric:
        final val = parseNumericGradeScore(course)!;
        fallbackType = '百分制';
        scoreDisplay = Text(
          course.score,
          textAlign: textAlign,
          style: GinkgoTypography.title2.copyWith(
            fontWeight: FontWeight.w700,
            color: numericGradeScoreColor(context, val),
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        );
      case GradeScoreKind.pass:
        fallbackType = '通过制';
        scoreDisplay = SoftStatusTag(
          label: course.score,
          tone: StatusTone.success,
          icon: CupertinoIcons.checkmark_circle_fill,
        );
      case GradeScoreKind.fail:
        fallbackType = '考核结果';
        scoreDisplay = SoftStatusTag(
          label: course.score,
          tone: StatusTone.danger,
          icon: CupertinoIcons.xmark_circle_fill,
        );
      case GradeScoreKind.letter:
        fallbackType = '等级制';
        scoreDisplay = SoftStatusTag(
          label: course.score,
          tone: letterGradeTone(course.score),
        );
      case GradeScoreKind.other:
        fallbackType = '原始成绩';
        scoreDisplay = Text(
          course.score,
          textAlign: textAlign,
          softWrap: true,
          style: GinkgoTypography.headline.copyWith(
            color: GinkgoColors.resourceBlue.resolveFrom(context),
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        );
    }

    final scoreTypeLabel = course.scoreType?.trim().isNotEmpty == true
        ? course.scoreType!.trim()
        : fallbackType;

    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        scoreDisplay,
        const SizedBox(height: GinkgoSpacing.xxs),
        Text(
          scoreTypeLabel,
          textAlign: textAlign,
          style: GinkgoTypography.caption.copyWith(
            color: kind == GradeScoreKind.other ? secondary : tertiary,
          ),
        ),
      ],
    );
  }
}

class _GradeCourseDetails extends StatelessWidget {
  const _GradeCourseDetails({required this.course, required this.term});

  final GradeCourse course;
  final String term;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('课程成绩')),
      child: SafeArea(
        child: ListView(
          children: [
            GinkgoCard(
              tinted: true,
              accent: GinkgoColors.resourceBlue,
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
                    course.name,
                    style: GinkgoTypography.title2.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.xs),
                  Text(
                    term,
                    style: GinkgoTypography.footnote.copyWith(color: secondary),
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  _GradeScoreTrailing(course: course, alignStart: true),
                ],
              ),
            ),
            AppleSection(
              header: const Text('学校成绩记录'),
              children: [
                AcademicFactRow(
                  label: '学分',
                  value: course.credit == null
                      ? '学校未提供'
                      : academicNumber(course.credit!),
                ),
                AcademicFactRow(
                  label: '课程类别',
                  value: course.courseType ?? '学校未提供',
                ),
                AcademicFactRow(
                  label: '计分方式',
                  value: course.scoreType ?? '学校未提供',
                ),
                AcademicFactRow(label: '课程代码', value: course.code ?? '学校未提供'),
                AcademicFactRow(label: '学期', value: term),
              ],
            ),
            const SizedBox(height: GinkgoSpacing.xl),
          ],
        ),
      ),
    );
  }
}
