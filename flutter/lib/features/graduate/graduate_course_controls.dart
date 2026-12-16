import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Search, compact filter row and the result count of the course list.
class GraduateCourseControls extends StatelessWidget {
  const GraduateCourseControls({
    super.key,
    required this.search,
    this.category = '全部类别',
    this.categories = const ['全部类别'],
    this.filter = GraduateCourseFilter.all,
    required this.resultCount,
    required this.hasCourses,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onFilterChanged,
    required this.onClearFilters,
  });

  final TextEditingController search;
  final String category;
  final List<String> categories;
  final GraduateCourseFilter filter;
  final int resultCount;

  /// Whether the school report returned any course at all.
  final bool hasCourses;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<GraduateCourseFilter> onFilterChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final hasActiveFilter =
        category != '全部类别' ||
        filter != GraduateCourseFilter.all ||
        search.text.trim().isNotEmpty;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: GinkgoSpacing.pageInset,
            top: GinkgoSpacing.pageInset,
            right: GinkgoSpacing.pageInset,
          ),
          child: CupertinoSearchTextField(
            key: const Key('graduate-search'),
            controller: search,
            placeholder: '搜索培养方案课程',
            onChanged: onSearchChanged,
          ),
        ),
        AppleSection(
          compactHeader: true,
          children: [
            if (MediaQuery.textScalerOf(context).scale(1) > 1.4) ...[
              ApplePickerTile<String>(
                title: '课程类别',
                value: category,
                values: categories,
                useWheel: categories.length > 8,
                label: (value) => value,
                onSelected: onCategoryChanged,
              ),
              ApplePickerTile<GraduateCourseFilter>(
                title: '完成状态',
                value: filter,
                values: GraduateCourseFilter.values,
                label: (value) => value.label,
                onSelected: onFilterChanged,
              ),
            ] else
              Row(
                children: [
                  Expanded(
                    child: ApplePickerTile<String>(
                      title: '课程类别',
                      value: category,
                      values: categories,
                      useWheel: categories.length > 8,
                      label: (value) => value,
                      onSelected: onCategoryChanged,
                    ),
                  ),
                  Container(
                    width: GinkgoSpacing.hairline,
                    height: GinkgoSpacing.xxl,
                    color: GinkgoSurfaceTokens.dividerColor(context),
                  ),
                  Expanded(
                    child: ApplePickerTile<GraduateCourseFilter>(
                      title: '完成状态',
                      value: filter,
                      values: GraduateCourseFilter.values,
                      label: (value) => value.label,
                      onSelected: onFilterChanged,
                    ),
                  ),
                ],
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            GinkgoSpacing.xl,
            GinkgoSpacing.md,
            GinkgoSpacing.xl,
            GinkgoSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$resultCount 条课程记录',
                  style: GinkgoTypography.footnote.copyWith(color: secondary),
                ),
              ),
              if (hasActiveFilter)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(
                    GinkgoSpacing.touchTarget,
                    GinkgoSpacing.xl,
                  ),
                  onPressed: onClearFilters,
                  child: Text(
                    '重置筛选',
                    style: GinkgoTypography.footnote.copyWith(
                      fontWeight: FontWeight.w600,
                      color: CupertinoTheme.of(context).primaryColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (resultCount == 0)
          AppleSection(
            children: [
              AppleEmptyState(
                title: hasCourses ? '没有匹配的课程' : '暂无课程记录',
                description: hasCourses ? '调整类别、完成状态或搜索关键词。' : '学校报告未提供可展示的课程。',
                action: hasCourses ? '清除筛选' : null,
                onAction: onClearFilters,
              ),
            ],
          ),
      ],
    );
  }
}
