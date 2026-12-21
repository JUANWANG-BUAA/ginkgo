import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// The catalogue search field: one magnifier row with a submit button. The
/// button is disabled while a read is in flight, so a second search never
/// overlaps the first.
class LibrarySearchField extends StatelessWidget {
  const LibrarySearchField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onSubmit,
    required this.busy,
    this.boxKey,
    this.searchKey,
    this.submitKey,
    this.submitLabel = '检索',
    this.onScan,
    this.scanKey,
  });

  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSubmit;
  final bool busy;
  final Key? boxKey;
  final Key? searchKey;
  final Key? submitKey;
  final String submitLabel;
  final VoidCallback? onScan;
  final Key? scanKey;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Container(
      key: boxKey,
      decoration: BoxDecoration(
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        borderRadius: BorderRadius.circular(GinkgoRadii.compact),
      ),
      padding: const EdgeInsets.only(
        left: GinkgoSpacing.md,
        right: GinkgoSpacing.opticalIconInset,
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.search, size: 17, color: secondary),
          const SizedBox(width: GinkgoSpacing.small),
          Expanded(
            child: CupertinoTextField(
              key: searchKey,
              controller: controller,
              placeholder: placeholder,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSubmit(),
              decoration: null,
              padding: const EdgeInsets.symmetric(vertical: GinkgoSpacing.md),
              style: GinkgoTypography.body.copyWith(
                color: CupertinoColors.label.resolveFrom(context),
              ),
              placeholderStyle: GinkgoTypography.body.copyWith(
                color: secondary,
              ),
            ),
          ),
          if (onScan != null)
            GinkgoIconButton(
              buttonKey: scanKey,
              icon: CupertinoIcons.barcode_viewfinder,
              label: '扫描图书 ISBN 条码',
              variant: GinkgoIconButtonVariant.ghost,
              iconSize: GinkgoIconTokens.glyphLg,
              onPressed: busy ? null : onScan,
            ),
          GinkgoActionButton(
            buttonKey: submitKey,
            label: submitLabel,
            variant: GinkgoButtonVariant.tinted,
            busy: busy,
            busySize: GinkgoButtonRecipes.spinnerSizeProminent,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

/// A free-text filter over a list that is already on screen. It filters
/// locally and never asks the school for another page.
class LibraryFilterField extends StatelessWidget {
  const LibraryFilterField({
    super.key,
    required this.placeholder,
    required this.onChanged,
    this.filterKey,
  });

  final String placeholder;
  final ValueChanged<String> onChanged;
  final Key? filterKey;

  @override
  Widget build(BuildContext context) => CupertinoSearchTextField(
    key: filterKey,
    placeholder: placeholder,
    onChanged: onChanged,
  );
}

/// The sort selector of the public catalogue: one segmented control plus a
/// direction toggle. Changing either restarts the read at the first page.
class LibrarySortControl extends StatelessWidget {
  const LibrarySortControl({
    super.key,
    required this.sort,
    required this.descending,
    required this.busy,
    required this.onSortChanged,
    required this.onDirectionToggled,
    this.rowKey,
    this.sortKey,
    this.directionKey,
    this.options = const {'relevance': '相关度', 'pub_year': '出版年', 'title': '题名'},
  });

  final String sort;
  final bool descending;
  final bool busy;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onDirectionToggled;
  final Key? rowKey;
  final Key? sortKey;
  final Key? directionKey;
  final Map<String, String> options;

  @override
  Widget build(BuildContext context) => Row(
    key: rowKey,
    children: [
      Expanded(
        child: GinkgoSegmentedControl<String>(
          key: sortKey,
          title: '排序方式',
          groupValue: sort,
          values: options.keys.toList(growable: false),
          label: (value) => options[value] ?? value,
          enabled: !busy,
          allowPickerFallback: false,
          onChanged: (value) {
            if (busy || value == sort) return;
            onSortChanged(value);
          },
        ),
      ),
      const SizedBox(width: GinkgoSpacing.sm),
      Semantics(
        container: true,
        label: descending ? '当前降序，切换为升序' : '当前升序，切换为降序',
        button: true,
        enabled: !busy,
        onTap: busy ? null : onDirectionToggled,
        excludeSemantics: true,
        child: CupertinoButton(
          key: directionKey,
          padding: EdgeInsets.zero,
          pressedOpacity: 1.0,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: busy ? null : onDirectionToggled,
          child: DecoratedBox(
            decoration: GinkgoButtonRecipes.resolveIconButton(
              context,
              variant: GinkgoIconButtonVariant.tonal,
              circular: false,
              enabled: !busy,
              hovered: false,
              pressed: false,
              focused: false,
            ).decoration,
            child: SizedBox(
              width: GinkgoButtonRecipes.iconPlateSize,
              height: GinkgoButtonRecipes.iconPlateSize,
              child: Center(
                child: GinkgoRotateChevron(
                  rotated: descending,
                  icon: CupertinoIcons.arrow_up,
                  rotatedTurns: 0.5,
                  size: GinkgoIconTokens.glyphMd,
                  color: busy
                      ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                      : CupertinoTheme.of(context).primaryColor,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The pager of a school-paged list. The current page is always stated in
/// text, so the position is readable without counting the arrows.
class LibraryPager extends StatelessWidget {
  const LibraryPager({
    super.key,
    required this.page,
    required this.hasMore,
    required this.busy,
    required this.onPrevious,
    required this.onNext,
    this.previousKey,
    this.nextKey,
    this.labelKey,
  });

  final int page;
  final bool hasMore;
  final bool busy;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Key? previousKey;
  final Key? nextKey;
  final Key? labelKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: GinkgoSpacing.xs,
      vertical: GinkgoSpacing.opticalIconInset,
    ),
    // Wrap, not Row: large-type widths reflow the pager
    // onto two lines instead of overflowing.
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: GinkgoSpacing.xs,
      children: [
        GinkgoActionButton(
          buttonKey: previousKey,
          label: '上一页',
          icon: CupertinoIcons.chevron_left,
          variant: busy || page <= 1
              ? GinkgoButtonVariant.subtle
              : GinkgoButtonVariant.tinted,
          onPressed: busy || page <= 1 ? null : onPrevious,
        ),
        Semantics(
          header: true,
          child: Text(
            '当前第 $page 页',
            key: labelKey,
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ),
        GinkgoActionButton(
          buttonKey: nextKey,
          label: '下一页',
          icon: CupertinoIcons.chevron_right,
          iconAfterLabel: true,
          variant: busy || !hasMore
              ? GinkgoButtonVariant.subtle
              : GinkgoButtonVariant.tinted,
          onPressed: busy || !hasMore ? null : onNext,
        ),
      ],
    ),
  );
}

/// The plain previous / next controls of a list that the school pages. The
/// current position is stated by the caller; these buttons only move.
class LibraryPageButtons extends StatelessWidget {
  const LibraryPageButtons({
    super.key,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    this.previousKey,
    this.nextKey,
    this.spread = true,
  });

  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Key? previousKey;
  final Key? nextKey;

  /// Whether the two buttons sit at the two ends of the row or stay
  /// together at the start of it.
  final bool spread;

  @override
  Widget build(BuildContext context) {
    final previous = GinkgoActionButton(
      buttonKey: previousKey,
      label: '上一页',
      icon: CupertinoIcons.chevron_left,
      variant: canGoPrevious
          ? GinkgoButtonVariant.tinted
          : GinkgoButtonVariant.subtle,
      onPressed: canGoPrevious ? onPrevious : null,
    );
    final next = GinkgoActionButton(
      buttonKey: nextKey,
      label: '下一页',
      icon: CupertinoIcons.chevron_right,
      iconAfterLabel: true,
      variant: canGoNext
          ? GinkgoButtonVariant.tinted
          : GinkgoButtonVariant.subtle,
      onPressed: canGoNext ? onNext : null,
    );
    if (!spread) {
      return Wrap(children: [previous, next]);
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [previous, next],
    );
  }
}
