@Tags(['unit'])
library;

import 'dart:typed_data';

import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/infrastructure/native_bhpan.dart';
import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';
import 'package:ginkgo_mirror/src/rust/api/live/bhpan.dart' as live;

void main() {
  test('NativeMirrorService exposes live BhpanGateway capability', () {
    const service = NativeMirrorService(expectedAccount: 'sy2501001');
    final caps = ServiceCapabilities.of(service);
    expect(caps.bhpan, isNotNull);
    expect(caps.bhpan!.isSyntheticDemo, isFalse);
    expect(caps.bhpan!.supportsUploadCancellation, isFalse);
    expect(
      bhpanMaxDownloadBytesForPlatform(TargetPlatform.android),
      kBhpanAndroidDownloadMaxBytes,
    );
    expect(
      bhpanMaxDownloadBytesForPlatform(TargetPlatform.macOS),
      kBhpanSingleUploadMaxBytes,
    );
  });

  test('NativeBhpan fails closed when expectedAccount is absent', () async {
    const service = NativeMirrorService();
    expect(
      (await service.loadBhpanQuota()).failure,
      FailureCode.sessionExpired,
    );
    expect(
      (await service.loadBhpanRoots(BhpanRootKind.personal)).failure,
      FailureCode.sessionExpired,
    );
    expect(
      (await service.listBhpanDir('gns://R', scope: BhpanScope.personal))
          .failure,
      FailureCode.sessionExpired,
    );
    expect(
      (await service.createBhpanDir(parentId: 'gns://R', name: 'doc')).state,
      'notSubmitted',
    );
    expect(
      (await service.renameBhpanItem(
        itemId: 'gns://R/F1',
        kind: BhpanItemKind.file,
        newName: 'b.pdf',
      )).state,
      'notSubmitted',
    );
    expect(
      (await service.deleteBhpanItem(
        'gns://R/D1',
        kind: BhpanItemKind.folder,
      )).state,
      'notSubmitted',
    );
    expect(
      (await service.uploadBhpanFile(
        parentId: 'gns://R',
        scope: BhpanScope.personal,
        name: 'a.pdf',
        bytes: Uint8List.fromList([1, 2, 3]),
      )).state,
      'notSubmitted',
    );
  });

  test('NativeBhpan DTO decoders preserve fields, permissions, and failures', () {
    final quota = decodeBhpanQuota(
      const live.BhpanQuotaResponse(
        quota: live.BhpanQuotaDto(allocatedBytes: 1000, usedBytes: 250),
      ),
    );
    expect(quota.failure, isNull);
    expect(quota.quota?.allocatedBytes, 1000);
    expect(quota.quota?.usedBytes, 250);

    final dir = decodeBhpanDir(
      const live.BhpanDirResponse(
        listing: live.BhpanDirListingDto(
          items: [
            live.BhpanItemDto(
              id: 'gns://R/F1',
              name: 'lecture.pdf',
              kind: live.BhpanItemKindDto.file,
              sizeBytes: 2048,
              modifiedAt: 1760500000,
              scope: live.BhpanScopeDto.personal,
              rev: 'REV1',
            ),
          ],
          complete: true,
          totalHint: 1,
        ),
      ),
    );
    expect(dir.listing?.complete, isTrue);
    expect(dir.listing?.items.single.name, 'lecture.pdf');
    expect(dir.listing?.items.single.sizeBytes, 2048);

    final search = decodeBhpanSearch(
      const live.BhpanSearchResponse(
        result: live.BhpanSearchResultDto(
          hits: [
            live.BhpanSearchHitDto(
              item: live.BhpanItemDto(
                id: 'gns://R/F2',
                name: 'notes.pdf',
                kind: live.BhpanItemKindDto.file,
                sizeBytes: 4096,
                scope: live.BhpanScopeDto.shared,
              ),
              parentPath: '共享文档/课件',
              highlightName: 'notes',
            ),
          ],
          total: 3,
          hasMore: true,
        ),
      ),
    );
    expect(search.result?.total, 3);
    expect(search.result?.hasMore, isTrue);
    expect(search.result?.hits.single.item.scope, BhpanScope.shared);

    final sharePrompt = decodeBhpanShareOpen(
      const live.BhpanShareOpenResponse(
        passwordRequired: true,
        failure: FailureCode.accessPolicyDenied,
        message: '该分享需要提取码，请输入提取码后重试',
      ),
    );
    expect(sharePrompt.share, isNull);
    expect(sharePrompt.passwordRequired, isTrue);
    expect(sharePrompt.message, contains('提取码'));

    final download = decodeBhpanDownload(
      live.BhpanDownloadResponse(
        name: 'slides.pdf',
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
      ),
    );
    expect(download.name, 'slides.pdf');
    expect(download.bytes, hasLength(4));

    final unnamedDownload = decodeBhpanDownload(
      live.BhpanDownloadResponse(
        name: '   ',
        bytes: Uint8List.fromList([1, 2]),
      ),
    );
    expect(unnamedDownload.name, isNull);
    expect(unnamedDownload.bytes, hasLength(2));
  });
}
