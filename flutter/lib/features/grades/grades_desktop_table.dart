import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';

enum GradesSortMode { original, scoreDesc, creditDesc }

/// Compact desktop course-grades table with instant sorting and an inline
/// detail panel below the table.
class GradesDesktopTable extends StatefulWidget {
  const GradesDesktopTable({
    super.key,
    required this.courses,
    required this.termName,
  });

  final List<GradeCourse> courses;
  final String termName;

  @override
  State<GradesDesktopTable> createState() => _GradesDesktopTableState();
}

class _GradesDesktopTableState extends State<GradesDesktopTable> {
  GradesSortMode _sortMode = GradesSortMode.original;
  GradeCourse? _selectedCourse;

  List<GradeCourse> get _sortedCourses {
    final items = List<GradeCourse>.of(widget.courses);
    switch (_sortMode) {
      case GradesSortMode.original:
        return items;
      case GradesSortMode.scoreDesc:
        items.sort((a, b) {
          final sa = double.tryParse(a.score.trim()) ?? -1;
          final sb = double.tryParse(b.score.trim()) ?? -1;
          final cmp = sb.compareTo(sa);
          if (cmp != 0) return cmp;
          return b.score.compareTo(a.score);
        });
        return items;
      case GradesSortMode.creditDesc:
        items.sort((a, b) => (b.credit ?? -1).compareTo(a.credit ?? -1));
        return items;
    }
  }

  String _creditLabel(double? credit) =>
      credit == null ? '未提供' : academicNumber(credit);

  @override
  Widget build(BuildContext context) {
    final rows = _sortedCourses;
    final activeSelected = _selectedCourse == null
        ? null
        : widget.courses
              .where((c) => c.id == _selectedCourse!.id)
              .firstOrNull;
    final headerStyle = GinkgoTypography.caption.copyWith(
      fontWeight: FontWeight.w600,
      color: CupertinoColors.secondaryLabel.resolveFrom(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: Row(
            children: [
              const Expanded(
                child: FeatureSectionTitle(
                  '课程成绩',
                  icon: CupertinoIcons.book,
                  color: GinkgoColors.resourceBlue,
                ),
              ),
              GinkgoActionButton(
                key: const Key('grades-sort-default'),
                label: '默认',
                pill: true,
                variant: _sortMode == GradesSortMode.original
                    ? GinkgoButtonVariant.tinted
                    : GinkgoButtonVariant.subtle,
                selected: _sortMode == GradesSortMode.original,
                onPressed: () =>
                    setState(() => _sortMode = GradesSortMode.original),
              ),
              const SizedBox(width: GinkgoSpacing.xs),
              GinkgoActionButton(
                key: const Key('grades-sort-score'),
                label: '按成绩',
                pill: true,
                variant: _sortMode == GradesSortMode.scoreDesc
                    ? GinkgoButtonVariant.tinted
                    : GinkgoButtonVariant.subtle,
                selected: _sortMode == GradesSortMode.scoreDesc,
                onPressed: () =>
                    setState(() => _sortMode = GradesSortMode.scoreDesc),
              ),
              const SizedBox(width: GinkgoSpacing.xs),
              GinkgoActionButton(
                key: const Key('grades-sort-credit'),
                label: '按学分',
                pill: true,
                variant: _sortMode == GradesSortMode.creditDesc
                    ? GinkgoButtonVariant.tinted
                    : GinkgoButtonVariant.subtle,
                selected: _sortMode == GradesSortMode.creditDesc,
                onPressed: () =>
                    setState(() => _sortMode = GradesSortMode.creditDesc),
              ),
            ],
          ),
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsDesktopTableHeader,
              child: Row(
                children: [
                  Expanded(child: Text('课程名称', style: headerStyle)),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeCodeColWidth,
                    child: Text('课程代码', style: headerStyle),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeTypeColWidth,
                    child: Text('类别', style: headerStyle),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeCreditColWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text('学分', style: headerStyle),
                    ),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeScoreColWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text('成绩', style: headerStyle),
                    ),
                  ),
                ],
              ),
            ),
            for (final course in rows)
              _GradesDesktopRow(
                key: Key('grade-course-${course.id}'),
                course: course,
                creditText: _creditLabel(course.credit),
                selected: activeSelected?.id == course.id,
                onTap: () => setState(() {
                  _selectedCourse =
                      activeSelected?.id == course.id ? null : course;
                }),
              ),
          ],
        ),
        if (activeSelected != null)
          AppleSection(
            key: const Key('grades-desktop-detail'),
            header: Row(
              children: [
                const Expanded(child: Text('课程成绩')),
                AppleToolbarButton(
                  key: const Key('grades-detail-close'),
                  label: '关闭详情',
                  onPressed: () => setState(() => _selectedCourse = null),
                  child: const Icon(CupertinoIcons.xmark),
                ),
              ],
            ),
            children: [
              AcademicFactRow(label: '课程名称', value: activeSelected.name),
              AcademicFactRow(
                label: '成绩',
                value: activeSelected.scoreType == null
                    ? activeSelected.score
                    : '${activeSelected.score} (${activeSelected.scoreType})',
              ),
              AcademicFactRow(
                label: '学分',
                value: activeSelected.credit == null
                    ? '学校未提供'
                    : _creditLabel(activeSelected.credit),
              ),
              AcademicFactRow(
                label: '课程类别',
                value: activeSelected.courseType ?? '学校未提供',
              ),
              AcademicFactRow(
                label: '计分方式',
                value: activeSelected.scoreType ?? '学校未提供',
              ),
              AcademicFactRow(
                label: '课程代码',
                value: activeSelected.code ?? '学校未提供',
              ),
              AcademicFactRow(label: '学期', value: widget.termName),
            ],
          ),
      ],
    );
  }
}

class _GradesDesktopRow extends StatefulWidget {
  const _GradesDesktopRow({
    super.key,
    required this.course,
    required this.creditText,
    required this.selected,
    required this.onTap,
  });

  final GradeCourse course;
  final String creditText;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_GradesDesktopRow> createState() => _GradesDesktopRowState();
}

class _GradesDesktopRowState extends State<_GradesDesktopRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoTheme.of(context).primaryColor;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final background = widget.selected
        ? accent.withValues(alpha: 0.10)
        : (_hovered
              ? CupertinoColors.tertiarySystemFill.resolveFrom(context)
              : CupertinoColors.systemBackground
                    .resolveFrom(context)
                    .withValues(alpha: 0));
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: widget.onTap,
        child: ColoredBox(
          color: background,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: GinkgoLayout.desktopTableRowMinHeight,
            ),
            child: Padding(
              padding: GinkgoSpacing.edgeInsetsDesktopTableRow,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.course.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.desktopBody.copyWith(
                        fontWeight: FontWeight.w500,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeCodeColWidth,
                    child: Text(
                      widget.course.code ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.desktopSubtitle.copyWith(
                        color: secondary,
                        fontFeatures: GinkgoTypography.tabularDigits,
                      ),
                    ),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeTypeColWidth,
                    child: Text(
                      widget.course.courseType ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GinkgoTypography.desktopSubtitle.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeCreditColWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        widget.creditText,
                        style: GinkgoTypography.desktopBody.copyWith(
                          color: secondary,
                          fontFeatures: GinkgoTypography.tabularDigits,
                        ),
                      ),
                    ),
                  ),
                  _FixedColumn(
                    width: GinkgoLayout.desktopGradeScoreColWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        widget.course.score,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.desktopBody.copyWith(
                          fontWeight: FontWeight.w700,
                          color: GinkgoColors.resourceBlue.resolveFrom(context),
                          fontFeatures: GinkgoTypography.tabularDigits,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FixedColumn extends StatelessWidget {
  const _FixedColumn({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints.tightFor(width: width),
    child: child,
  );
}
