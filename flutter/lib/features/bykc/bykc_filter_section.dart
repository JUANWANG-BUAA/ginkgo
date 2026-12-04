import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Compact single-row horizontal BYKC catalog filter chip bar with active state
/// highlighting and one-tap reset, keeping course cards immediately visible
/// above the fold.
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
    final normalizedCampuses = <String>{
      for (final item in campuses)
        item == '全部' ? '全部' : normalizeBykcCampusLabel(item),
    }.toList(growable: false);
    final selectedCampus = filter.campus == '全部'
        ? '全部'
        : normalizeBykcCampusLabel(filter.campus);

    return Padding(
      padding: const EdgeInsets.only(top: GinkgoSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: GinkgoSpacing.edgeInsetsPage,
        child: Row(
          children: [
            _FilterChip<BykcStatusFilter>(
              key: const Key('bykc-filter-status'),
              title: '状态',
              displayLabel: filter.status == BykcStatusFilter.all
                  ? '状态'
                  : filter.status.label,
              active: filter.status != BykcStatusFilter.all,
              value: filter.status,
              values: BykcStatusFilter.values,
              label: (v) => v.label,
              onSelected: (v) => onChanged(filter.copyWith(status: v)),
            ),
            const SizedBox(width: GinkgoSpacing.sm),
            _FilterChip<String>(
              key: const Key('bykc-filter-category'),
              title: '类别',
              displayLabel: filter.category == '全部' ? '类别' : filter.category,
              active: filter.category != '全部',
              value: filter.category,
              values: categories,
              label: (v) => v,
              useWheel: categories.length > 8,
              onSelected: (v) => onChanged(filter.copyWith(category: v)),
            ),
            if (normalizedCampuses.length > 1) ...[
              const SizedBox(width: GinkgoSpacing.sm),
              _FilterChip<String>(
                key: const Key('bykc-filter-campus'),
                title: '校区',
                displayLabel: selectedCampus == '全部' ? '校区' : selectedCampus,
                active: selectedCampus != '全部',
                value: selectedCampus,
                values: normalizedCampuses,
                label: (v) => v,
                useWheel: normalizedCampuses.length > 8,
                onSelected: (v) => onChanged(filter.copyWith(campus: v)),
              ),
            ],
            const SizedBox(width: GinkgoSpacing.sm),
            _FilterChip<BykcSignFilter>(
              key: const Key('bykc-filter-sign'),
              title: '签到',
              displayLabel: filter.signMode == BykcSignFilter.all
                  ? '签到'
                  : filter.signMode.label,
              active: filter.signMode != BykcSignFilter.all,
              value: filter.signMode,
              values: BykcSignFilter.values,
              label: (v) => v.label,
              onSelected: (v) => onChanged(filter.copyWith(signMode: v)),
            ),
            if (!filter.isDefault) ...[
              const SizedBox(width: GinkgoSpacing.sm),
              GinkgoActionButton(
                key: const Key('bykc-filter-reset'),
                label: '重置',
                icon: CupertinoIcons.arrow_counterclockwise,
                pill: true,
                compact: true,
                variant: GinkgoButtonVariant.subtle,
                onPressed: onReset,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip<T> extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.title,
    required this.displayLabel,
    required this.active,
    required this.value,
    required this.values,
    required this.label,
    required this.onSelected,
    this.useWheel = false,
  });

  final String title;
  final String displayLabel;
  final bool active;
  final T value;
  final List<T> values;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final bool useWheel;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final accent = CupertinoTheme.of(context).primaryColor;
    final surface = active
        ? accent.withValues(alpha: dark ? 0.24 : 0.14)
        : CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final border = active
        ? accent.withValues(alpha: dark ? 0.55 : 0.4)
        : CupertinoColors.separator
              .resolveFrom(context)
              .withValues(alpha: dark ? 0.5 : 0.35);
    final textColor = active
        ? accent
        : CupertinoColors.label.resolveFrom(context);

    return Semantics(
      button: true,
      label: '$title：$displayLabel',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
        onPressed: () async {
          final picked = useWheel
              ? await chooseWheel<T>(
                  context,
                  title,
                  values,
                  label,
                  selected: value,
                )
              : await choose<T>(
                  context,
                  title,
                  values,
                  label,
                  selected: value,
                );
          if (picked != null && context.mounted) {
            onSelected(picked);
          }
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(GinkgoRadii.pill),
            border: Border.all(color: border, width: GinkgoSpacing.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GinkgoSpacing.md,
              vertical: GinkgoSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayLabel,
                  style: GinkgoTypography.footnote.copyWith(
                    color: textColor,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                const SizedBox(width: GinkgoSpacing.xs),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: GinkgoSpacing.md,
                  color: active
                      ? accent
                      : CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
