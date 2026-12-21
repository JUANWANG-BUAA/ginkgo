@Tags(['widget'])
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';

import 'test_harness.dart';

class _Drive with DemoBhpan {
  // 让 UI 采用文件选择器路径。列表来自内存示例，写操作只记录参数。
  @override
  bool get isSyntheticDemo => false;
  @override
  bool get supportsUploadCancellation => false;
  final destinations = <String>[];
  final finishFirst = Completer<void>();
  final deletedIds = <String>[];
  int directoryReads = 0;
  Completer<BhpanDirRead>? readGate;

  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    destinations.add(parentId);
    if (destinations.length == 1) await finishFirst.future;
    return const MutationResponse(state: 'accepted', message: '合成上传已接收');
  }

  @override
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  }) async {
    deletedIds.add(itemId);
    return const MutationResponse(state: 'uncertain', message: '合成超时');
  }

  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) {
    directoryReads++;
    return readGate?.future ?? super.listBhpanDir(folderId, scope: scope);
  }
}

Future<_Drive> _openDrive(WidgetTester tester) async {
  final drive = _Drive();
  await pumpGinkgoPage(
    tester,
    home: BhpanPage(
      gateway: drive,
      platformActions: PlatformActions(
        multiFilesPicker: () async => [
          for (final name in ['one.pdf', 'two.pdf'])
            XFile.fromData(
              Uint8List.fromList([1, 2, 3]),
              path: name,
              name: name,
            ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  return drive;
}

Future<void> _tap(WidgetTester t, Finder f, {bool inProgress = false}) async {
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 80));
  await t.tap(f.first);
  if (inProgress) {
    await t.pump(const Duration(milliseconds: 450));
  } else {
    await t.pumpAndSettle();
  }
}

void main() {
  group('北航云盘', () {
    testWidgets('取消上传确认时没有文件提交', (t) async {
      final g = await _openDrive(t);
      await _tap(t, find.byKey(const Key('bhpan-upload-button')));
      await _tap(t, find.text('返回'));
      expect(find.text('确认上传'), findsNothing);
      expect(g.destinations, isEmpty);
    });

    test('旧列表、失败刷新与重开页面不能解除待核实状态', () async {
      final drive = _Drive();
      final controller = BhpanController(drive);
      await controller.initialize();
      final item = controller.visibleItems.firstWhere((e) => !e.isFolder);
      final snapshot = controller.listing!;
      drive.readGate = Completer<BhpanDirRead>();
      final old = controller.refreshCurrentDirectory();
      expect((await controller.deleteItem(item)).state, 'uncertain');
      drive.readGate!.complete(BhpanDirRead(listing: snapshot));
      await old;
      expect(controller.deleteBlocked(item.id), isTrue);
      controller.dispose();
      final next = BhpanController(drive);
      addTearDown(next.dispose);
      drive.readGate = Completer<BhpanDirRead>()
        ..complete(const BhpanDirRead(failure: FailureCode.serviceUnavailable));
      await next.initialize();
      expect((await next.deleteItem(item)).state, 'notSubmitted');
      drive.readGate = null;
      await next.refreshCurrentDirectory();
      expect(next.deleteBlocked(item.id), isFalse);
      expect(drive.deletedIds, [item.id]);
      await next.deleteItem(item);
      expect(drive.deletedIds, [item.id, item.id]);
    });

    testWidgets('一批文件上传期间切换目录，目标目录必须保持不变', (t) async {
      final g = await _openDrive(t);
      await _tap(t, find.byKey(const Key('bhpan-upload-button')));
      expect(g.destinations, isEmpty);
      expect(find.textContaining('目标目录：个人文档库'), findsOneWidget);
      await _tap(t, find.text('确认上传'), inProgress: true);
      expect(g.destinations, ['gns://demo-personal']);
      await _tap(t, find.text('课程资料'), inProgress: true);
      await t.pump(const Duration(milliseconds: 550));
      expect(find.text('空气动力学'), findsOneWidget);
      g.finishFirst.complete();
      await t.pumpAndSettle();
      expect(g.destinations, ['gns://demo-personal', 'gns://demo-personal']);
    });

    testWidgets('删除结果待核实时，同一条目在回查前不能再提交', (t) async {
      final g = await _openDrive(t);
      final initialReads = g.directoryReads;
      for (var i = 0; i < 2; i++) {
        final more = find.byKey(
          const ValueKey('bhpan-more-gns://demo-personal/guide'),
        );
        if (i == 1 &&
            (more.evaluate().isEmpty || g.directoryReads > initialReads)) {
          break;
        }
        await _tap(t, more);
        final action = find.byKey(const Key('bhpan-action-delete'));
        if (i == 1 && action.evaluate().isEmpty) break;
        await _tap(t, action);
        final confirm = find.descendant(
          of: find.byType(CupertinoAlertDialog),
          matching: find.text('移入回收站'),
        );
        if (i == 1 && confirm.evaluate().isEmpty) break;
        await _tap(t, confirm);
        if (i == 0) expect(g.deletedIds, hasLength(1));
      }
      expect(
        g.deletedIds,
        hasLength(1),
        reason: '操作后目录回查次数为 ${g.directoryReads - initialReads}',
      );
    });
  });
}
