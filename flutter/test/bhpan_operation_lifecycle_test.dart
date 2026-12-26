@Tags(['widget'])
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';

import 'test_harness.dart';

class _Drive with DemoBhpan {
  final searches = <(String, String?)>[];
  Completer<BhpanSearchRead>? pending;
  int downloads = 0;
  int writes = 0;
  Completer<MutationResponse>? pendingUpload;
  BhpanUploadProgressCallback? progress;

  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) {
    writes++;
    progress = onProgress;
    onProgress?.call(
      BhpanTransferPhase.completed,
      bytes.length,
      bytes.length,
      BhpanUploadChannel.singleUpload,
    );
    return pendingUpload!.future;
  }

  @override
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  }) {
    searches.add((query, scopeFolderId));
    return pending?.future ??
        super.searchBhpanFiles(query, scopeFolderId: scopeFolderId);
  }

  @override
  Future<BhpanDownloadRead> downloadBhpanFile(
    String itemId, {
    required BhpanScope scope,
  }) async {
    downloads++;
    return BhpanDownloadRead(name: 'sample.pdf', bytes: Uint8List(128));
  }

  @override
  Future<MutationResponse> createBhpanDir({
    required String parentId,
    required String name,
  }) async {
    writes++;
    return const MutationResponse(state: 'accepted', message: '已新建文件夹');
  }
}

Future<BhpanController> _drive(_Drive gateway) async {
  final controller = BhpanController(gateway);
  addTearDown(controller.dispose);
  await controller.initialize();
  return controller;
}

Future<void> _requestSave(
  WidgetTester t,
  BhpanController controller,
  HomeworkFileSave save,
) async {
  const anchor = Key('anchor');
  await pumpGinkgoPage(
    t,
    home: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => CupertinoPageScaffold(
        child: Column(
          children: [
            const SizedBox(key: anchor),
            if (controller.activeTransfer case final task?)
              BhpanTransferBanner(
                task: task,
                onCancel: controller.cancelActiveTransfer,
                onDismiss: controller.dismissCompletedTransfer,
              ),
          ],
        ),
      ),
    ),
  );
  final actions = BhpanPageActions(
    context: t.element(find.byKey(anchor)),
    currentController: () => controller,
    isCurrent: (value) =>
        identical(value, controller) && !controller.isDisposed,
    platformActions: PlatformActions(bhpanFileSave: save),
    isBlockedByWebVpn: false,
  );
  final file = controller.visibleItems.firstWhere((item) => !item.isFolder);
  unawaited(actions.openItemActions(file));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('bhpan-action-download')));
  await t.pumpAndSettle();
}

void main() {
  test('上传进度先达到完成时仍等待提交结果，禁止重叠传输', () async {
    final drive = _Drive();
    final controller = await _drive(drive);
    final gate = drive.pendingUpload = Completer<MutationResponse>();
    final pending = controller.uploadFile(name: 'one.pdf', bytes: Uint8List(1));
    expect(controller.hasRunningTransfer, isTrue);
    final overlapping = await controller.uploadFile(
      name: 'two.pdf',
      bytes: Uint8List(1),
    );
    expect(overlapping.state, 'notSubmitted');
    expect(drive.writes, 1);
    gate.complete(const MutationResponse(state: 'uncertain', message: '待核实'));
    expect((await pending).state, 'uncertain');
    expect(controller.activeTransfer?.phase, BhpanTransferPhase.uncertain);
    drive.progress!(
      BhpanTransferPhase.uploading,
      0,
      1,
      BhpanUploadChannel.singleUpload,
    );
    expect(controller.activeTransfer?.phase, BhpanTransferPhase.uncertain);
    expect(controller.hasRunningTransfer, isFalse);
  });

  testWidgets('同条件重叠搜索合并，超时允许重新发起且丢弃迟到响应', (t) async {
    final drive = _Drive();
    final controller = await _drive(drive);
    final gate = drive.pending = Completer<BhpanSearchRead>();
    final first = controller.runSearch('pdf');
    final next = controller.runSearch(' pdf ');
    await t.pump(const Duration(minutes: 3));
    expect(controller.searching, isFalse);
    expect(controller.searchFailure, FailureCode.serviceUnavailable);
    expect(drive.searches, hasLength(1));
    await Future.wait([first, next]);
    drive.pending = null;
    await controller.runSearch('pdf');
    final recovered = controller.searchResult!;
    gate.complete(const BhpanSearchRead(result: BhpanSearchResult()));
    await t.pump();
    expect(controller.searchResult, same(recovered));
    expect(drive.searches, hasLength(2));
  });

  testWidgets('部分命中有提示，同词刷新失败保留上次结果和重试入口', (t) async {
    final drive = _Drive();
    final result = (await drive.searchBhpanFiles('pdf')).result!;
    drive.pending = Completer<BhpanSearchRead>()
      ..complete(
        BhpanSearchRead(
          result: BhpanSearchResult(
            hits: [result.hits.first],
            total: 10,
            hasMore: true,
          ),
        ),
      );
    await pumpGinkgoPage(t, home: BhpanPage(gateway: drive));
    await t.pumpAndSettle();
    await t.tap(find.text('全盘搜索'));
    await t.pumpAndSettle();
    final sample = find.byKey(const Key('bhpan-search-sample-pdf'));
    await t.tap(sample);
    await t.pumpAndSettle();
    expect(find.textContaining('仅显示 1 项'), findsOneWidget);
    drive.pending = Completer<BhpanSearchRead>()
      ..complete(
        const BhpanSearchRead(failure: FailureCode.serviceUnavailable),
      );
    await t.tap(sample);
    await t.pumpAndSettle();
    expect(find.text('保留上次结果'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text(result.hits.first.item.name), findsOneWidget);
  });

  testWidgets('系统保存对话框仍打开时不提前宣布已完成或接收第二份文件', (t) async {
    final drive = _Drive();
    final controller = await _drive(drive);
    final gate = Completer<FileSaveResult>();
    await _requestSave(
      t,
      controller,
      (file, {required isCurrent, openAfterSave = false}) => gate.future,
    );
    final first = controller.activeTransfer;
    expect(first?.phase.isTerminal, isFalse);
    expect(first?.canCancel, isFalse);
    expect(find.text('正在保存'), findsOneWidget);
    expect(find.byKey(const Key('bhpan-transfer-dismiss')), findsNothing);
    final file = controller.visibleItems.firstWhere((item) => !item.isFolder);
    expect((await controller.downloadItem(file)).failure, isNotNull);
    expect(drive.downloads, 1);
    gate.complete(const FileSaveResult.cancelled());
    await t.pumpAndSettle();
    expect(controller.activeTransfer?.phase, BhpanTransferPhase.cancelled);
    expect(controller.hasRunningTransfer, isFalse);
    expect((await controller.downloadItem(file)).failure, isNull);
    expect(drive.downloads, 2);
  });

  testWidgets('上一份文件的打开结果不能覆盖下一次下载的状态', (t) async {
    final controller = await _drive(_Drive());
    final gate = Completer<FileOpenStatus>();
    await _requestSave(
      t,
      controller,
      (file, {required isCurrent, openAfterSave = false}) async =>
          FileSaveResult.saved(opener: () => gate.future),
    );
    expect(controller.activeTransfer?.message, contains('已保存'));
    await controller.downloadItem(controller.visibleItems.first);
    final next = controller.activeTransfer;
    gate.complete(FileOpenStatus.unsupported);
    await t.pumpAndSettle();
    expect(controller.activeTransfer, same(next));
  });

  testWidgets('系统打开失败时保留已保存的真实结果', (t) async {
    final controller = await _drive(_Drive());
    await _requestSave(
      t,
      controller,
      (file, {required isCurrent, openAfterSave = false}) async =>
          FileSaveResult.saved(
            opener: () async => throw StateError('viewer unavailable'),
          ),
    );
    expect(controller.activeTransfer?.phase, BhpanTransferPhase.completed);
    expect(controller.activeTransfer?.message, contains('文件管理器'));
  });

  test('目录内搜索在进入子目录时废弃旧查询，迟到响应不能写入', () async {
    final drive = _Drive();
    final controller = await _drive(drive);
    controller.setSearchInCurrentFolder(true);
    final root = controller.currentFolder!.id;
    final gate = drive.pending = Completer<BhpanSearchRead>();
    final old = controller.runSearch('pdf');
    await controller.enterFolder(
      controller.visibleItems.firstWhere((item) => item.isFolder),
    );
    gate.complete(const BhpanSearchRead(result: BhpanSearchResult(total: 5)));
    await old;
    expect(controller.searchResult, isNull);
    expect(controller.searchQuery, 'pdf');
    expect(controller.searching, isFalse);
    drive.pending = null;
    await controller.runSearch('pdf');
    expect(drive.searches, [
      ('pdf', root),
      ('pdf', controller.currentFolder!.id),
    ]);
    await controller.navigateUp();
    expect(controller.searchResult, isNull);
  });

  test('切换检索范围后清除旧结果，缺少目录时不退化为全盘搜索', () async {
    final drive = _Drive();
    final controller = BhpanController(drive);
    addTearDown(controller.dispose);
    controller.setSearchInCurrentFolder(true);
    await controller.runSearch('pdf');
    expect(drive.searches, isEmpty);
    expect(controller.searchFailure, isNotNull);
    await controller.initialize();
    controller.setSearchInCurrentFolder(false);
    await controller.runSearch('pdf');
    expect(controller.searchResult?.total, greaterThan(0));
    controller.setSearchInCurrentFolder(true);
    expect(controller.searchResult, isNull);
    expect(controller.searchFailure, isNull);
  });

  test('同查询失败保留快照，新词失败或认证失效不保留前一次结果', () async {
    final drive = _Drive();
    final controller = await _drive(drive);
    await controller.runSearch('pdf');
    final cached = controller.searchResult!;
    drive.pending = Completer<BhpanSearchRead>()
      ..complete(
        const BhpanSearchRead(failure: FailureCode.serviceUnavailable),
      );
    await controller.runSearch(' pdf ');
    expect(controller.searchResult, same(cached));
    await controller.runSearch('报告');
    expect(controller.searchResult, isNull);
    drive.pending = null;
    await controller.runSearch('pdf');
    drive.pending = Completer<BhpanSearchRead>()
      ..complete(const BhpanSearchRead(failure: FailureCode.sessionExpired));
    await controller.runSearch('pdf');
    expect(controller.searchResult, isNull);
  });

  test('搜索长度按 Unicode 字符计数，末尾不拆开代理项', () async {
    final drive = _Drive();
    final controller = await _drive(drive);
    final limit = '${'a' * (kBhpanMaxSearchQueryChars - 1)}📚';
    await controller.runSearch(' $limit文献 ');
    expect(drive.searches.single.$1, limit);
    expect(controller.searchQuery, limit);
  });

  test('已提交删除使全盘搜索中的旧条目失效，避免再次操作', () async {
    final drive = _Drive();
    final controller = await _drive(drive);
    await controller.runSearch('pdf');
    final hit = controller.searchResult!.hits.firstWhere(
      (hit) => hit.item.scope == BhpanScope.personal,
    );
    expect((await controller.deleteItem(hit.item)).state, 'accepted');
    expect(controller.searchResult, isNull);
    expect(controller.searchQuery, 'pdf');
    expect(drive.searches, hasLength(1));
  });

  test('页面已离开时不再向网关提交新操作', () async {
    final drive = _Drive();
    final controller = BhpanController(drive);
    await controller.initialize();
    final file = controller.visibleItems.firstWhere((item) => !item.isFolder);
    controller.dispose();
    expect((await controller.createFolder('late')).state, 'notSubmitted');
    expect((await controller.downloadItem(file)).failure, isNotNull);
    expect(drive.writes, 0);
    expect(drive.downloads, 0);
  });
}
