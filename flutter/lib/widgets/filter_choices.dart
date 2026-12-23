import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

/// A compact single choice for short Chinese labels. Keep all sources visible,
/// including the last one on small phones, without shrinking the hit areas.
class FilterChoices<T> extends StatelessWidget {
  const FilterChoices({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.itemKey,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Key Function(T) itemKey;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final style = GinkgoTypography.subheadline;
    final unit = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    final accent = CupertinoTheme.of(context).primaryColor;
    final widths = [
      for (final item in values)
        math.max(
          GinkgoSpacing.touchTarget,
          unit * label(item).runes.length + GinkgoSpacing.sm,
        ),
    ];
    final total = widths.fold<double>(0, (sum, width) => sum + width);
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final fit = total <= available;
        final columns = (available / widths.reduce(math.max)).floor().clamp(
          1,
          3,
        );
        return Wrap(
          children: [
            for (final (index, item) in values.indexed)
              SizedBox(
                width: fit
                    ? widths[index] + (available - total) / values.length
                    : available / columns,
                child: Semantics(
                  selected: item == selected,
                  child: CupertinoButton(
                    key: itemKey(item),
                    minimumSize: const Size.square(GinkgoSpacing.touchTarget),
                    padding: EdgeInsets.zero,
                    onPressed: () => onChanged(item),
                    child: Container(
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        vertical: GinkgoSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: item == selected
                            ? accent.withValues(alpha: 0.13)
                            : null,
                        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                      ),
                      child: Text(
                        label(item),
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          color: item == selected
                              ? accent
                              : CupertinoColors.secondaryLabel.resolveFrom(
                                  context,
                                ),
                          fontWeight: item == selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
