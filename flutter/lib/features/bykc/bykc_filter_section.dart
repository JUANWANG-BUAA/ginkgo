import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Compact multi-dimensional BYKC catalog filter section with reset action.
class BykcFilterSection extends StatelessWidget {
  const BykcFilterSection({
    super.key,
    required this.filter,
    required this.categories,
    required this.campuses,
    required this.onChanged,
    required this.onReset,
  });

  final BykcFilterState filter;
  final List<String> categories;
  final List<String> campuses;
  final ValueChanged<BykcFilterState> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return AppleSection(
      header: Text(
        filter.isDefault ? '筛选条件' : '筛选条件（已启 ${filter.activeFilterCount} 项）',
      ),
      children: [
        ApplePickerTile<BykcStatusFilter>(
          key: const Key('bykc-filter-status'),
          title: '状态',
          value: filter.status,
          values: BykcStatusFilter.values,
          label: (v) => v.label,
          onSelected: (v) => onChanged(filter.copyWith(status: v)),
        ),
        ApplePickerTile<String>(
          key: const Key('bykc-filter-category'),
          title: '类别',
          value: filter.category,
          values: categories,
          label: (v) => v,
          onSelected: (v) => onChanged(filter.copyWith(category: v)),
        ),
        if (campuses.length > 1)
          ApplePickerTile<String>(
            key: const Key('bykc-filter-campus'),
            title: '校区',
            value: filter.campus,
            values: campuses,
            label: (v) => v,
            onSelected: (v) => onChanged(filter.copyWith(campus: v)),
          ),
        ApplePickerTile<BykcSignFilter>(
          key: const Key('bykc-filter-sign'),
          title: '签到',
          value: filter.signMode,
          values: BykcSignFilter.values,
          label: (v) => v.label,
          onSelected: (v) => onChanged(filter.copyWith(signMode: v)),
        ),
        if (!filter.isDefault)
          AppleListTile(
            key: const Key('bykc-filter-reset'),
            onTap: onReset,
            title: Text(
              '重置全部筛选',
              style: AppleDesign.callout.copyWith(
                color: CupertinoTheme.of(context).primaryColor,
              ),
            ),
            trailing: Icon(
              CupertinoIcons.arrow_counterclockwise,
              color: CupertinoTheme.of(context).primaryColor,
            ),
          ),
      ],
    );
  }
}
