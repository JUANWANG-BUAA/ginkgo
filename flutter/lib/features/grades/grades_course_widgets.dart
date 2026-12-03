import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';

class GradeCourseRow extends StatelessWidget {
  const GradeCourseRow({super.key, required this.course, required this.term});
  final GradeCourse course;
  final String term;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: GinkgoSpacing.edgeInsetsCard,
    onPressed: () => Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _GradeCourseDetails(course: course, term: term),
      ),
    ),
    child: DefaultTextStyle(
      style: CupertinoTheme.of(context).textTheme.textStyle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.4;
          final heading = Text(
            course.name,
            style: AppleDesign.headline,
          );
          final score = _ScoreBadge(course: course);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stacked) ...[
                heading,
                const SizedBox(height: GinkgoSpacing.md),
                score,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: GinkgoSpacing.base),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.4,
                      ),
                      child: score,
                    ),
                  ],
                ),
              const SizedBox(height: GinkgoSpacing.md),
              Wrap(
                spacing: GinkgoSpacing.sm,
                runSpacing: GinkgoSpacing.sm,
                children: [
                  AcademicBadge(
                    course.credit == null
                        ? '学分未提供'
                        : '${_credit(course.credit!)} 学分',
                  ),
                  if (course.courseType?.isNotEmpty == true)
                    AcademicBadge(course.courseType!),
                ],
              ),
              if (course.code?.isNotEmpty == true) ...[
                const SizedBox(height: GinkgoSpacing.sm),
                Text(
                  course.code!,
                  style: AppleDesign.footnote.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.course});
  final GradeCourse course;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        course.score,
        style: AppleDesign.title2.copyWith(
          color: GinkgoColors.resourceBlue.resolveFrom(context),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      const SizedBox(height: GinkgoSpacing.xs),
      Text(
        course.scoreType ?? '原始成绩',
        style: AppleDesign.caption.copyWith(
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
    ],
  );
}

class _GradeCourseDetails extends StatelessWidget {
  const _GradeCourseDetails({required this.course, required this.term});
  final GradeCourse course;
  final String term;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    navigationBar: const CupertinoNavigationBar(middle: Text('课程成绩')),
    child: SafeArea(
      child: ListView(
        children: [
          FeatureIntro(
            icon: CupertinoIcons.chart_bar_alt_fill,
            title: course.name,
            description: term,
            color: CupertinoColors.systemBlue,
            prominent: true,
          ),
          AppleSection(
            header: const Text('学校成绩记录'),
            children: [
              Padding(
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _ScoreBadge(course: course),
                ),
              ),
              AcademicFactRow(
                label: '学分',
                value: course.credit == null
                    ? '学校未提供'
                    : _credit(course.credit!),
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

String _credit(double? value) => value == null ? '未提供' : academicNumber(value);
