@Tags(['widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';

import 'test_harness.dart';

class LargeDirectory with DemoBhpan {
  int requests = 0;
  List<BhpanItem> items = List.generate(
    600,
    (i) => BhpanItem(
      id: 'synthetic-$i',
      name: '课件-${i.toString().padLeft(3, '0')}.pdf',
      kind: BhpanItemKind.file,
      sizeBytes: i + 1,
      scope: BhpanScope.personal,
    ),
  );
  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async {
    requests++;
    return BhpanDirRead(listing: BhpanDirListing(items: items));
  }

  @override
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  }) async => BhpanSearchRead(
    result: BhpanSearchResult(
      hits: [
        for (final item in items) BhpanSearchHit(item: item, parentPath: '课程'),
      ],
      total: items.length,
    ),
  );
}

void main() {
  test(
    'reuse same directory projection until sort, filter or source changes',
    () async {
      final gateway = LargeDirectory();
      final controller = BhpanController(gateway);
      addTearDown(controller.dispose);
      await controller.initialize();
      final first = controller.visibleItems;
      expect(first, hasLength(600));
      await controller.loadQuota();
      expect(controller.visibleItems, same(first));
      controller.setSort(BhpanSortField.name);
      expect(controller.visibleItems.first.id, 'synthetic-599');
      controller.setLocalFilter(' 课件-003 ');
      expect(controller.visibleItems.single.id, 'synthetic-3');
      gateway.items = const [];
      await controller.refreshCurrentDirectory();
      expect(controller.visibleItems, isEmpty);
    },
  );
  testWidgets(
    'a large directory mounts only nearby rows and can reach the last item',
    (tester) async {
      final gateway = LargeDirectory();
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(gateway: gateway, isDemo: true),
      );
      await tester.pumpAndSettle();
      final tiles = find.byType(BhpanItemTile);
      expect(tiles.evaluate().length, lessThan(30));
      final view = tester.widget<CustomScrollView>(
        find.byKey(const Key('bhpan-scroll')),
      );
      final scroll = view.controller!;
      scroll.jumpTo(850);
      await tester.pumpAndSettle();
      expect(tiles.evaluate().length, inExclusiveRange(0, 30));
      final last = find.byKey(const Key('bhpan-item-synthetic-599'));
      for (var i = 0; i < 5 && last.evaluate().isEmpty; i++) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
      expect(last, findsOneWidget);
      expect(tiles.evaluate().length, lessThan(30));
      expect(gateway.requests, 1);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.text('全盘搜索'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bhpan-search-sample-复习')));
      await tester.pumpAndSettle();
      final query = find.byKey(const Key('bhpan-search-input'));
      tester.widget<CupertinoSearchTextField>(query).controller!.text =
          '未提交的检索词';
      scroll.jumpTo(3000);
      await tester.pumpAndSettle();
      expect(tiles.evaluate().length, inExclusiveRange(0, 30));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoSearchTextField>(query).controller!.text,
        '未提交的检索词',
      );
      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      final sample = find.byKey(const Key('bhpan-share-sample-demo01'));
      await tester.ensureVisible(sample);
      await tester.pumpAndSettle();
      await tester.tap(sample);
      await tester.pumpAndSettle();
      final link = find.byKey(const Key('bhpan-share-link-input'));
      tester.widget<CupertinoTextField>(link).controller!.text = '另一个分享链接';
      scroll.jumpTo(3000);
      await tester.pumpAndSettle();
      expect(tiles.evaluate().length, inExclusiveRange(0, 30));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(link).controller!.text,
        '另一个分享链接',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
