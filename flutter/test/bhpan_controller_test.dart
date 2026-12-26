@Tags(['unit'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';

class _DemoBhpanGateway with DemoBhpan {}

/// Controllable fake gateway for deterministic async-race, cancellation, and
/// uncertain-outcome invariants.
class _ScriptedBhpanGateway implements BhpanGateway {
  _ScriptedBhpanGateway({this.canCancelUploads = true});

  final bool canCancelUploads;

  @override
  bool get isSyntheticDemo => false;

  @override
  bool get supportsUploadCancellation => canCancelUploads;

  @override
  String get shareHost => 'bhpan.buaa.edu.cn';

  int dirListCalls = 0;
  int searchCalls = 0;
  int uploadCalls = 0;
  int createDirCalls = 0;

  final Map<String, Completer<BhpanDirRead>> dirCompleters = {};
  final Map<String, Completer<BhpanSearchRead>> searchCompleters = {};
  Future<MutationResponse> Function({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  })?
  onUpload;

  @override
  Future<BhpanQuotaRead> loadBhpanQuota() async => const BhpanQuotaRead(
    quota: BhpanQuota(allocatedBytes: 1000, usedBytes: 250),
  );

  @override
  Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind) async =>
      BhpanRootsRead(
        roots: [
          BhpanItem(
            id: 'root-${kind.name}',
            name: kind.label,
            kind: BhpanItemKind.folder,
            scope: kind.scope,
          ),
        ],
      );

  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) {
    dirListCalls++;
    final pending = dirCompleters[folderId];
    if (pending != null) return pending.future;
    return Future.value(
      const BhpanDirRead(
        listing: BhpanDirListing(items: [], complete: true, totalHint: 0),
      ),
    );
  }

  @override
  Future<BhpanDirSizeRead> statBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async => const BhpanDirSizeRead(
    size: BhpanDirSize(folders: 1, files: 2, totalBytes: 4096),
  );

  @override
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  }) {
    searchCalls++;
    final pending = searchCompleters[query];
    if (pending != null) return pending.future;
    return Future.value(
      const BhpanSearchRead(
        result: BhpanSearchResult(hits: [], total: 0, hasMore: false),
      ),
    );
  }

  @override
  Future<BhpanSuggestNameRead> suggestBhpanName(
    String parentId,
    String name,
  ) async => BhpanSuggestNameRead(suggestedName: '$name (1)');

  @override
  Future<BhpanShareOpenRead> openBhpanShare({
    required String shareId,
    String? password,
  }) async => const BhpanShareOpenRead(failure: FailureCode.businessRejected);

  @override
  Future<BhpanDownloadRead> downloadBhpanFile(
    String itemId, {
    required BhpanScope scope,
  }) async => BhpanDownloadRead(
    name: 'sample.pdf',
    bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
  );

  @override
  Future<MutationResponse> createBhpanDir({
    required String parentId,
    required String name,
  }) async {
    createDirCalls++;
    return const MutationResponse(state: 'accepted', message: 'ok');
  }

  @override
  Future<MutationResponse> renameBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String newName,
  }) async => const MutationResponse(state: 'accepted', message: 'ok');

  @override
  Future<MutationResponse> moveBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
  }) async => const MutationResponse(state: 'accepted', message: 'ok');

  @override
  Future<MutationResponse> copyBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
    bool fromShare = false,
  }) async => const MutationResponse(state: 'accepted', message: 'ok');

  @override
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  }) async => const MutationResponse(state: 'accepted', message: 'ok');

  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) {
    uploadCalls++;
    if (onUpload != null) {
      return onUpload!(
        parentId: parentId,
        scope: scope,
        name: name,
        bytes: bytes,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
    return Future.value(
      const MutationResponse(state: 'accepted', message: 'ok'),
    );
  }
}

void main() {
  group('Domain validation, share-link parsing, and formatting (BVA/EP)', () {
    test('validateBhpanName enforces length, trim, dot, and forbidden chars', () {
      expect(validateBhpanName('空气动力学_第3章.pdf'), isNull);
      expect(validateBhpanName('a' * kBhpanMaxNameChars), isNull);
      expect(validateBhpanName('a' * (kBhpanMaxNameChars + 1)), isNotNull);

      for (final invalid in [
        '',
        '   ',
        ' lead.pdf',
        'trail.pdf ',
        '.',
        '..',
        'trailing.',
        'a/b',
        'a\\b',
        'a:b',
        'a*b',
        'a?b',
        'a"b',
        'a<b',
        'a>b',
        'a|b',
        'line\nbreak',
      ]) {
        expect(validateBhpanName(invalid), isNotNull, reason: invalid);
      }
    });

    test('parseBhpanShareInput parses bare ID, HTTPS URL, and full Chinese text', () {
      const host = 'cloud.example.edu';

      final bare = parseBhpanShareInput('DEMO_01-x', allowedHost: host);
      expect(bare?.shareId, 'DEMO_01-x');
      expect(bare?.extractedPassword, isNull);

      final direct = parseBhpanShareInput(
        'https://cloud.example.edu/link/AA88BB',
        allowedHost: host,
      );
      expect(direct?.shareId, 'AA88BB');
      expect(direct?.extractedPassword, isNull);

      final pasted = parseBhpanShareInput(
        '老师分享了《2026复习包》，链接：https://cloud.example.edu/link/DEMO02 提取码：buaa26 复制打开',
        allowedHost: host,
      );
      expect(pasted?.shareId, 'DEMO02');
      expect(pasted?.extractedPassword, 'buaa26');

      for (final malicious in [
        '',
        'http://cloud.example.edu/link/DEMO01',
        'https://evil.example.com/link/DEMO01',
        'https://cloud.example.edu.evil.com/link/DEMO01',
        'https://user:pass@cloud.example.edu/link/DEMO01',
        'https://cloud.example.edu/link/DEMO01?x=1',
        'https://cloud.example.edu/link/DEMO01#frag',
        'https://cloud.example.edu/link/../etc',
        'https://cloud.example.edu/other/DEMO01',
      ]) {
        expect(
          parseBhpanShareInput(malicious, allowedHost: host),
          isNull,
          reason: malicious,
        );
      }
    });

    test('selectBhpanUploadChannel restricts fast upload to Personal and splits >100 MiB', () {
      expect(
        selectBhpanUploadChannel(
          scope: BhpanScope.personal,
          bytes: 1024,
          fastMatch: true,
        ),
        BhpanUploadChannel.fastUpload,
      );
      expect(
        selectBhpanUploadChannel(
          scope: BhpanScope.shared,
          bytes: 1024,
          fastMatch: true,
        ),
        BhpanUploadChannel.singleUpload,
      );
      expect(
        selectBhpanUploadChannel(
          scope: BhpanScope.receivedShare,
          bytes: 1024,
          fastMatch: true,
        ),
        BhpanUploadChannel.singleUpload,
      );
      expect(
        selectBhpanUploadChannel(
          scope: BhpanScope.personal,
          bytes: kBhpanSingleUploadMaxBytes,
          fastMatch: false,
        ),
        BhpanUploadChannel.singleUpload,
      );
      expect(
        selectBhpanUploadChannel(
          scope: BhpanScope.personal,
          bytes: kBhpanSingleUploadMaxBytes + 1,
          fastMatch: false,
        ),
        BhpanUploadChannel.multipartUpload,
      );
    });

    test('BhpanQuota saturates remaining and clamps ratio safely', () {
      const zero = BhpanQuota(allocatedBytes: 0, usedBytes: 100);
      expect(zero.remainingBytes, 0);
      expect(zero.usageRatio, 0.0);

      const over = BhpanQuota(allocatedBytes: 100, usedBytes: 240);
      expect(over.remainingBytes, 0);
      expect(over.usageRatio, 1.0);

      expect(formatBhpanBytes(512), '512 B');
      expect(formatBhpanBytes(2048), '2.0 KiB');
      expect(formatBhpanBytes(10 * 1024 * 1024), '10.0 MiB');
      expect(formatBhpanBytes(200 * 1024 * 1024 * 1024), '200.0 GiB');
    });
  });

  group('Stateful synthetic DemoBhpan + BhpanController workflows', () {
    test('navigates libraries, folders, breadcrumbs, sorting, and local filtering', () async {
      final controller = BhpanController(_DemoBhpanGateway());
      addTearDown(controller.dispose);

      await controller.initialize();
      expect(controller.quota?.allocatedBytes, 200 * 1024 * 1024 * 1024);
      expect(controller.canWriteCurrentFolder, isTrue);
      expect(controller.breadcrumbs, hasLength(1));

      // Folders always sort before files regardless of sort field.
      final initial = controller.visibleItems;
      expect(initial.first.isFolder, isTrue);
      expect(initial.any((i) => i.name == '课程资料'), isTrue);

      // Drill down two levels and jump back via breadcrumb.
      final courses = initial.firstWhere((i) => i.name == '课程资料');
      await controller.enterFolder(courses);
      expect(controller.breadcrumbs, hasLength(2));
      final aero = controller.visibleItems.firstWhere((i) => i.name == '空气动力学');
      await controller.enterFolder(aero);
      expect(controller.breadcrumbs, hasLength(3));
      expect(
        controller.visibleItems.any((i) => i.name == '第3章_机翼升力理论.pdf'),
        isTrue,
      );

      // Local filter narrows visible items without touching gateway.
      controller.setLocalFilter('模板');
      expect(controller.visibleItems.map((i) => i.name), ['风洞实验报告模板.docx']);
      controller.setLocalFilter('');

      // Sort by size descending puts larger file first.
      controller.setSort(BhpanSortField.size);
      expect(controller.visibleItems.first.name, '第3章_机翼升力理论.pdf');

      // Navigate up and back to root.
      await controller.navigateUp();
      expect(controller.breadcrumbs, hasLength(2));
      await controller.navigateToBreadcrumb(0);
      expect(controller.breadcrumbs, hasLength(1));

      // Switching to Shared library disables personal write buttons.
      await controller.selectRootKind(BhpanRootKind.shared);
      expect(controller.canWriteCurrentFolder, isFalse);
      expect(
        controller.visibleItems.any((i) => i.name == '实验室安全准入规范.pdf'),
        isTrue,
      );
    });

    test('executes full-disk search and current-folder scoped search', () async {
      final controller = BhpanController(_DemoBhpanGateway());
      addTearDown(controller.dispose);
      await controller.initialize();

      await controller.runSearch('pdf');
      expect(controller.searchResult, isNotNull);
      expect(controller.searchResult!.total, greaterThanOrEqualTo(5));

      // Enter 科研与论文 and enable scoped search.
      final research = controller.visibleItems.firstWhere(
        (i) => i.name == '科研与论文',
      );
      await controller.enterFolder(research);
      controller.setSearchInCurrentFolder(true);
      await controller.runSearch('pdf');
      expect(controller.searchResult!.hits.map((h) => h.item.name), [
        '开题报告_合成终稿.pdf',
      ]);

      // Clearing search resets state.
      await controller.runSearch('   ');
      expect(controller.searchResult, isNull);
    });

    test('creates, renames, moves, copies, deletes, and uploads with conflict checks', () async {
      final controller = BhpanController(_DemoBhpanGateway());
      addTearDown(controller.dispose);
      await controller.initialize();
      final usedBefore = controller.quota!.usedBytes;

      // Create new folder, then confirm duplicate creation is rejected with suggestion.
      final created = await controller.createFolder('毕业论文备份');
      expect(created.state, 'accepted');
      expect(controller.visibleItems.any((i) => i.name == '毕业论文备份'), isTrue);

      final duplicate = await controller.createFolder('毕业论文备份');
      expect(duplicate.state, 'rejected');
      expect(duplicate.message, contains('毕业论文备份 (1)'));

      // Rename folder.
      final createdFolder = controller.visibleItems.firstWhere(
        (i) => i.name == '毕业论文备份',
      );
      final renamed = await controller.renameItem(createdFolder, '论文归档');
      expect(renamed.state, 'accepted');
      expect(controller.visibleItems.any((i) => i.name == '论文归档'), isTrue);

      // Upload new file (fast upload hit vs normal upload) updates quota.
      final fastUpload = await controller.uploadFile(
        name: '秒传测试.pdf',
        bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nfast')),
      );
      expect(fastUpload.state, 'accepted');
      expect(fastUpload.message, contains('秒传'));
      expect(controller.activeTransfer?.channel, BhpanUploadChannel.fastUpload);

      final normalBytes = Uint8List.fromList(List.filled(4096, 65));
      final normalUpload = await controller.uploadFile(
        name: '全新实验记录.pdf',
        bytes: normalBytes,
      );
      expect(normalUpload.state, 'accepted');
      expect(normalUpload.message, contains('普通上传'));
      expect(controller.quota!.usedBytes, greaterThan(usedBefore));

      // Move uploaded file into 论文归档, then copy back, then delete.
      final uploadedFile = controller.visibleItems.firstWhere(
        (i) => i.name == '全新实验记录.pdf',
      );
      final targetFolder = controller.visibleItems.firstWhere(
        (i) => i.name == '论文归档',
      );
      final moved = await controller.moveItem(uploadedFile, targetFolder.id);
      expect(moved.state, 'accepted');
      expect(
        controller.visibleItems.any((i) => i.name == '全新实验记录.pdf'),
        isFalse,
      );

      final copied = await controller.copyItem(
        uploadedFile,
        controller.currentFolder!.id,
      );
      expect(copied.state, 'accepted');
      expect(
        controller.visibleItems.any((i) => i.name == '全新实验记录.pdf'),
        isTrue,
      );

      final deleted = await controller.deleteItem(targetFolder);
      expect(deleted.state, 'accepted');
      expect(controller.visibleItems.any((i) => i.name == '论文归档'), isFalse);
    });

    test('opens passwordless, password-gated, and single-file shares and saves to personal', () async {
      final controller = BhpanController(_DemoBhpanGateway());
      addTearDown(controller.dispose);
      await controller.initialize();

      // Password-gated DEMO02 without password requests extraction code.
      await controller.openShareInput('DEMO02');
      expect(controller.activeShare, isNull);
      expect(controller.sharePasswordRequired, isTrue);

      // Wrong password rejected cleanly.
      await controller.openShareInput('DEMO02', password: 'wrong');
      expect(controller.activeShare, isNull);
      expect(controller.shareError, contains('提取码不正确'));

      // Full pasted Chinese message automatically extracts password `buaa`.
      await controller.openShareInput(
        '链接：https://bhpan.buaa.edu.cn/link/DEMO02 提取码：buaa',
      );
      expect(controller.activeShare?.shareId, 'DEMO02');
      expect(controller.activeShare?.canUpload, isTrue);
      expect(
        controller.visibleShareItems.any((i) => i.name == '作业提交规范说明.pdf'),
        isTrue,
      );

      // Upload into share folder uses singleUpload (never personal fast upload).
      final shareUpload = await controller.uploadFile(
        name: '秒传名称但分享目录禁秒传.pdf',
        bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nshare')),
        targetFolderId: controller.activeShare!.root.id,
        targetScope: BhpanScope.receivedShare,
      );
      expect(shareUpload.state, 'accepted');
      expect(shareUpload.message, contains('普通上传'));

      // Save received share root into personal root.
      final personalRootId = controller.breadcrumbs.first.id;
      final saved = await controller.copyItem(
        controller.activeShare!.root,
        personalRootId,
        fromShare: true,
      );
      expect(saved.state, 'accepted');
      expect(saved.message, contains('已另存到'));

      // Close share clears isolated share state without touching personal breadcrumbs.
      controller.closeActiveShare();
      expect(controller.activeShare, isNull);
      expect(controller.breadcrumbs, hasLength(1));
    });
  });

  group('Async race, cancellation, and uncertain-write safety invariants', () {
    test('stale directory and search responses never overwrite newer requests', () async {
      final fake = _ScriptedBhpanGateway();
      final slowPersonal = Completer<BhpanDirRead>();
      final fastShared = Completer<BhpanDirRead>();
      fake.dirCompleters['root-personal'] = slowPersonal;
      fake.dirCompleters['root-shared'] = fastShared;

      final controller = BhpanController(fake);
      addTearDown(controller.dispose);

      final first = controller.selectRootKind(BhpanRootKind.personal);
      final second = controller.selectRootKind(BhpanRootKind.shared);

      fastShared.complete(
        const BhpanDirRead(
          listing: BhpanDirListing(
            items: [
              BhpanItem(
                id: 'new-file',
                name: '共享新文件.pdf',
                kind: BhpanItemKind.file,
                sizeBytes: 100,
                scope: BhpanScope.shared,
              ),
            ],
            complete: true,
          ),
        ),
      );
      await second;
      expect(controller.visibleItems.map((i) => i.name), ['共享新文件.pdf']);

      // Late completion of first request must be discarded.
      slowPersonal.complete(
        const BhpanDirRead(
          listing: BhpanDirListing(
            items: [
              BhpanItem(
                id: 'stale-file',
                name: '过时文件.pdf',
                kind: BhpanItemKind.file,
                sizeBytes: 100,
                scope: BhpanScope.personal,
              ),
            ],
            complete: true,
          ),
        ),
      );
      await first;
      expect(controller.visibleItems.map((i) => i.name), ['共享新文件.pdf']);

      // Same race protection for search.
      final slowSearch = Completer<BhpanSearchRead>();
      final fastSearch = Completer<BhpanSearchRead>();
      fake.searchCompleters['old'] = slowSearch;
      fake.searchCompleters['new'] = fastSearch;

      final s1 = controller.runSearch('old');
      final s2 = controller.runSearch('new');
      fastSearch.complete(
        const BhpanSearchRead(
          result: BhpanSearchResult(hits: [], total: 0, hasMore: false),
        ),
      );
      await s2;
      slowSearch.complete(
        const BhpanSearchRead(
          result: BhpanSearchResult(
            hits: [
              BhpanSearchHit(
                item: BhpanItem(
                  id: 'stale',
                  name: '过时搜索结果.pdf',
                  kind: BhpanItemKind.file,
                  sizeBytes: 10,
                  scope: BhpanScope.personal,
                ),
                parentPath: '个人文档库',
              ),
            ],
            total: 1,
            hasMore: false,
          ),
        ),
      );
      await s1;
      expect(controller.searchResult?.total, 0);
    });

    test('in-flight upload cancellation stops transfer and uncertain never auto-retries', () async {
      final fake = _ScriptedBhpanGateway();
      final gate = Completer<void>();
      var sawCancel = false;
      fake.onUpload =
          ({
            required parentId,
            required scope,
            required name,
            required bytes,
            onProgress,
            isCancelled,
          }) async {
            onProgress?.call(
              BhpanTransferPhase.uploading,
              50,
              bytes.length,
              BhpanUploadChannel.singleUpload,
            );
            await gate.future;
            sawCancel = isCancelled?.call() ?? false;
            if (sawCancel) {
              return const MutationResponse(
                state: 'notSubmitted',
                message: '已取消',
              );
            }
            return const MutationResponse(
              state: 'uncertain',
              message: '结果待核实',
            );
          };

      final controller = BhpanController(fake);
      addTearDown(controller.dispose);
      await controller.initialize();

      // Invalid name short-circuits with 0 gateway calls.
      final bad = await controller.uploadFile(
        name: 'bad/name.pdf',
        bytes: Uint8List(10),
      );
      expect(bad.state, 'notSubmitted');
      expect(fake.uploadCalls, 0);

      // Start upload, cancel mid-flight.
      final running = controller.uploadFile(
        name: 'cancel-me.pdf',
        bytes: Uint8List(100),
      );
      expect(controller.hasRunningTransfer, isTrue);
      controller.cancelActiveTransfer();
      gate.complete();
      await running;
      expect(sawCancel, isTrue);
      expect(controller.activeTransfer?.phase, BhpanTransferPhase.cancelled);

      // Uncertain upload executes exactly once (no auto-retry).
      final prevCalls = fake.uploadCalls;
      fake.onUpload =
          ({
            required parentId,
            required scope,
            required name,
            required bytes,
            onProgress,
            isCancelled,
          }) async => const MutationResponse(
            state: 'uncertain',
            message: '网络中断，结果待核实',
          );
      final uncertain = await controller.uploadFile(
        name: 'uncertain.pdf',
        bytes: Uint8List(64),
      );
      expect(uncertain.state, 'uncertain');
      expect(controller.activeTransfer?.phase, BhpanTransferPhase.uncertain);
      expect(fake.uploadCalls, prevCalls + 1);
    });

    test(
      'cancelling tx-1 and immediately starting tx-2 preserves tx-1 cancellation and isolates tx-2 state',
      () async {
        final fake = _ScriptedBhpanGateway();
        final gate1 = Completer<void>();
        final gate2 = Completer<void>();
        var tx1SawCancel = false;
        var tx2SawCancel = false;
        fake.onUpload =
            ({
              required parentId,
              required scope,
              required name,
              required bytes,
              onProgress,
              isCancelled,
            }) async {
              if (name == 'first.pdf') {
                await gate1.future;
                tx1SawCancel = isCancelled?.call() ?? false;
                return const MutationResponse(
                  state: 'uncertain',
                  message: '旧任务迟到完成',
                );
              }
              await gate2.future;
              tx2SawCancel = isCancelled?.call() ?? false;
              return const MutationResponse(
                state: 'accepted',
                message: '新任务上传完成',
              );
            };

        final controller = BhpanController(fake);
        addTearDown(controller.dispose);
        await controller.initialize();

        final tx1 = controller.uploadFile(
          name: 'first.pdf',
          bytes: Uint8List(32),
        );
        controller.cancelActiveTransfer();

        // Start tx-2 immediately while tx-1's gateway future is still pending.
        final tx2 = controller.uploadFile(
          name: 'second.pdf',
          bytes: Uint8List(64),
        );
        gate2.complete();
        await tx2;
        expect(tx2SawCancel, isFalse);
        expect(controller.activeTransfer?.name, 'second.pdf');
        expect(controller.activeTransfer?.phase, BhpanTransferPhase.completed);
        expect(controller.mutationNotice?.message, '新任务上传完成');

        // Now resolve stale tx-1; its own cancel token must still be true and
        // it must not overwrite tx-2's active transfer or mutation notice.
        gate1.complete();
        expect((await tx1).state, 'uncertain');
        expect(tx1SawCancel, isTrue);
        expect(controller.activeTransfer?.name, 'second.pdf');
        expect(controller.activeTransfer?.phase, BhpanTransferPhase.completed);
        expect(controller.mutationNotice?.message, '新任务上传完成');
      },
    );

    test(
      'readBhpanLocalUpload bounds >100 MiB files upfront and catches read errors without throwing',
      () async {
        final oversized = _OversizedXFile('huge.tar.gz', kBhpanSingleUploadMaxBytes + 1);
        final overResult = await readBhpanLocalUpload(oversized);
        expect(overResult.bytes, isNull);
        expect(overResult.error, contains('100 MiB'));
        expect(oversized.readCalled, isFalse);

        final broken = _FailingXFile('locked.pdf');
        final brokenResult = await readBhpanLocalUpload(broken);
        expect(brokenResult.bytes, isNull);
        expect(brokenResult.error, contains('无法读取本地文件'));
      },
    );

    test(
      'refreshing open password-protected share preserves session and failed new share clears old listing',
      () async {
        final controller = BhpanController(_DemoBhpanGateway());
        addTearDown(controller.dispose);
        await controller.initialize();

        await controller.openShareById('DEMO02', password: 'buaa');
        expect(controller.activeShare?.shareId, 'DEMO02');
        expect(controller.shareError, isNull);

        await controller.refreshActiveShareFolder();
        expect(controller.activeShare?.shareId, 'DEMO02');
        expect(controller.shareError, isNull);
        expect(controller.sharePasswordRequired, isFalse);

        // Failing to open a different share ID clears stale DEMO02 listing.
        await controller.openShareById('NOPE99');
        expect(controller.activeShare, isNull);
        expect(controller.shareListing, isNull);
        expect(controller.shareError, isNotNull);
      },
    );

    test(
      'non-cancellable live upload ignores cancel requests and preserves true accepted outcome',
      () async {
        final fake = _ScriptedBhpanGateway(canCancelUploads: false);
        final gate = Completer<void>();
        fake.onUpload =
            ({
              required parentId,
              required scope,
              required name,
              required bytes,
              onProgress,
              isCancelled,
            }) async {
              expect(isCancelled, isNull);
              await gate.future;
              return const MutationResponse(
                state: 'accepted',
                message: '已上传“report.pdf”',
              );
            };

        final controller = BhpanController(fake);
        addTearDown(controller.dispose);
        await controller.initialize();

        final inFlight = controller.uploadFile(
          name: 'report.pdf',
          bytes: Uint8List(64),
        );
        expect(controller.activeTransfer?.canCancel, isFalse);
        expect(controller.hasRunningTransfer, isTrue);

        // Attempting to cancel an unstoppable in-flight native upload must not
        // flip it to cancelled or unlock a second overlapping upload.
        controller.cancelActiveTransfer();
        expect(controller.hasRunningTransfer, isTrue);
        expect(
          controller.activeTransfer?.phase,
          isNot(BhpanTransferPhase.cancelled),
        );

        gate.complete();
        final response = await inFlight;
        expect(response.state, 'accepted');
        expect(controller.activeTransfer?.phase, BhpanTransferPhase.completed);
        expect(controller.mutationNotice?.state, 'accepted');
      },
    );
  });
}

class _OversizedXFile extends XFile {
  _OversizedXFile(super.path, this._size);

  final int _size;
  bool readCalled = false;

  @override
  Future<int> length() async => _size;

  @override
  Future<Uint8List> readAsBytes() async {
    readCalled = true;
    return Uint8List(0);
  }
}

class _FailingXFile extends XFile {
  _FailingXFile(super.path);

  @override
  Future<int> length() async => 128;

  @override
  Future<Uint8List> readAsBytes() async =>
      throw StateError('permission denied');
}
