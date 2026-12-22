import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';

/// Short lists stay inside the existing animated card. Long results share
/// the page viewport so there is no nested scroll gesture or eager Column.
class BhpanResultRows {
  const BhpanResultRows._(this.length, this._row);
  static const empty = BhpanResultRows._(0, null);
  final int length;
  final Widget Function(int index)? _row;

  factory BhpanResultRows.from(
    BhpanController controller,
    ValueChanged<BhpanItem> onMore,
  ) {
    final tab = controller.tab;
    if (tab == BhpanViewTab.search) {
      final hits = controller.searchResult?.hits;
      if (hits == null ||
          controller.searching ||
          controller.searchFailure != null) {
        return empty;
      }
      return BhpanResultRows._(hits.length, (index) {
        final hit = hits[index];
        final item = hit.item;
        return BhpanItemTile(
          item: item,
          subtitleOverride:
              '${hit.parentPath} · '
              '${item.isFolder ? '文件夹' : (item.sizeBytes != null ? formatBhpanBytes(item.sizeBytes!) : '大小未知')}'
              '${item.canSendToCloudPrint ? ' · 可直印' : ''}',
          onTap: item.isFolder
              ? () => controller.openFolderFromSearch(item)
              : () => onMore(item),
          onMore: () => onMore(item),
        );
      });
    }
    final share = tab == BhpanViewTab.share;
    if (share && controller.activeShare == null) return empty;
    final items = share
        ? controller.visibleShareItems
        : controller.visibleItems;
    final open = share ? controller.enterShareFolder : controller.enterFolder;
    return BhpanResultRows._(items.length, (index) {
      final item = items[index];
      return BhpanItemTile(
        item: item,
        onTap: item.isFolder ? () => open(item) : () => onMore(item),
        onMore: () => onMore(item),
      );
    });
  }

  bool get useSliver => length > 8;

  Iterable<Widget> get inline sync* {
    if (!useSliver) {
      for (var i = 0; i < length; i++) {
        yield _row!(i);
      }
    }
  }

  Widget sliver(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppleDesign.pageInset),
    sliver: DecoratedSliver(
      decoration: GinkgoSurfaceTokens.cardDecoration(
        context,
        elevated: !AppleDesign.desktop(context),
      ),
      sliver: SliverList.separated(
        itemCount: length,
        itemBuilder: (_, index) => _row!(index),
        separatorBuilder: (context, _) => Padding(
          padding: GinkgoSpacing.edgeInsetsPage,
          child: Container(
            height: GinkgoSpacing.hairline,
            color: GinkgoSurfaceTokens.dividerColor(context),
          ),
        ),
      ),
    ),
  );
}
