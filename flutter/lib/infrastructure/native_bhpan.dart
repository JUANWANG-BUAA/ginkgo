import 'dart:typed_data';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';
import 'package:ginkgo_mirror/infrastructure/native_upload_buffer.dart';
import 'package:ginkgo_mirror/src/rust/api/live/upload_buffer.dart' as staging;
import 'package:ginkgo_mirror/src/rust/api/live/bhpan.dart' as live;

live.BhpanRootKindDto _encodeRootKind(BhpanRootKind kind) => switch (kind) {
  BhpanRootKind.personal => live.BhpanRootKindDto.personal,
  BhpanRootKind.shared => live.BhpanRootKindDto.shared,
  BhpanRootKind.department => live.BhpanRootKindDto.department,
  BhpanRootKind.group => live.BhpanRootKindDto.group,
};

live.BhpanItemKindDto _encodeKind(BhpanItemKind kind) => switch (kind) {
  BhpanItemKind.folder => live.BhpanItemKindDto.folder,
  BhpanItemKind.file => live.BhpanItemKindDto.file,
};

live.BhpanScopeDto _encodeScope(BhpanScope scope) => switch (scope) {
  BhpanScope.personal => live.BhpanScopeDto.personal,
  BhpanScope.shared => live.BhpanScopeDto.shared,
  BhpanScope.department => live.BhpanScopeDto.department,
  BhpanScope.group => live.BhpanScopeDto.group,
  BhpanScope.receivedShare => live.BhpanScopeDto.receivedShare,
  BhpanScope.recycle => live.BhpanScopeDto.recycle,
};

BhpanScope _decodeScope(live.BhpanScopeDto scope) => switch (scope) {
  live.BhpanScopeDto.personal => BhpanScope.personal,
  live.BhpanScopeDto.shared => BhpanScope.shared,
  live.BhpanScopeDto.department => BhpanScope.department,
  live.BhpanScopeDto.group => BhpanScope.group,
  live.BhpanScopeDto.receivedShare => BhpanScope.receivedShare,
  live.BhpanScopeDto.recycle => BhpanScope.recycle,
};

BhpanItem _decodeItem(live.BhpanItemDto dto) => BhpanItem(
  id: dto.id,
  name: dto.name,
  kind: switch (dto.kind) {
    live.BhpanItemKindDto.folder => BhpanItemKind.folder,
    live.BhpanItemKindDto.file => BhpanItemKind.file,
  },
  scope: _decodeScope(dto.scope),
  sizeBytes: dto.sizeBytes,
  modifiedAt: dto.modifiedAt,
  parentPath: dto.parentPath,
  rev: dto.rev,
);

BhpanQuotaRead decodeBhpanQuota(live.BhpanQuotaResponse response) =>
    BhpanQuotaRead(
      quota: response.quota == null
          ? null
          : BhpanQuota(
              allocatedBytes: response.quota!.allocatedBytes,
              usedBytes: response.quota!.usedBytes,
            ),
      failure: response.failure,
    );

BhpanRootsRead decodeBhpanRoots(live.BhpanRootsResponse response) =>
    BhpanRootsRead(
      roots: List.unmodifiable(response.roots.map(_decodeItem)),
      failure: response.failure,
    );

BhpanDirRead decodeBhpanDir(live.BhpanDirResponse response) => BhpanDirRead(
  listing: response.listing == null
      ? null
      : BhpanDirListing(
          items: List.unmodifiable(response.listing!.items.map(_decodeItem)),
          complete: response.listing!.complete,
          totalHint: response.listing!.totalHint,
        ),
  failure: response.failure,
);

BhpanDirSizeRead decodeBhpanDirSize(live.BhpanDirSizeResponse response) =>
    BhpanDirSizeRead(
      size: response.size == null
          ? null
          : BhpanDirSize(
              folders: response.size!.folders,
              files: response.size!.files,
              totalBytes: response.size!.totalBytes,
            ),
      failure: response.failure,
    );

BhpanSearchRead decodeBhpanSearch(live.BhpanSearchResponse response) =>
    BhpanSearchRead(
      result: response.result == null
          ? null
          : BhpanSearchResult(
              hits: List.unmodifiable(
                response.result!.hits.map(
                  (hit) => BhpanSearchHit(
                    item: _decodeItem(hit.item),
                    parentPath: hit.parentPath,
                    highlightName: hit.highlightName,
                  ),
                ),
              ),
              total: response.result!.total,
              hasMore: response.result!.hasMore,
            ),
      failure: response.failure,
    );

BhpanSuggestNameRead decodeBhpanSuggestName(
  live.BhpanSuggestNameResponse response,
) => BhpanSuggestNameRead(
  suggestedName: response.suggestedName,
  failure: response.failure,
);

BhpanShareOpenRead decodeBhpanShareOpen(live.BhpanShareOpenResponse response) =>
    BhpanShareOpenRead(
      share: response.share == null
          ? null
          : BhpanReceivedShare(
              shareId: response.share!.shareId,
              title: response.share!.title,
              root: _decodeItem(response.share!.root),
              passwordRequired: response.share!.passwordRequired,
              canDownload: response.share!.canDownload,
              canSave: response.share!.canSave,
              canUpload: response.share!.canUpload,
              expiresAt: response.share!.expiresAt,
            ),
      passwordRequired: response.passwordRequired,
      failure: response.failure,
      message: response.message,
    );

BhpanDownloadRead decodeBhpanDownload(live.BhpanDownloadResponse response) =>
    BhpanDownloadRead(
      name: (response.name?.trim().isNotEmpty ?? false)
          ? response.name!.trim()
          : null,
      bytes: response.bytes,
      failure: response.failure,
    );

mixin NativeBhpan implements BufferedBhpanGateway {
  String? get expectedAccount;
  String? studentServiceUrl(String id);

  @override
  bool get isSyntheticDemo => false;

  @override
  bool get supportsUploadCancellation => false;

  @override
  String get shareHost {
    try {
      final raw = studentServiceUrl(kBhpanOfficialServiceId);
      return raw == null ? '' : (Uri.tryParse(raw)?.host ?? '');
    } catch (_) {
      return '';
    }
  }

  @override
  Future<BhpanQuotaRead> loadBhpanQuota() async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanQuotaRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanQuota(
        await boundedNativeRead(
          () => live.loadBhpanQuota(expectedAccount: owner),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanRootsRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanRoots(
        await boundedNativeRead(
          () => live.loadBhpanRoots(
            expectedAccount: owner,
            kind: _encodeRootKind(kind),
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanDirRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanDir(
        await boundedNativeRead(
          () => live.listBhpanDir(
            expectedAccount: owner,
            folderId: folderId,
            scope: _encodeScope(scope),
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanDirSizeRead> statBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanDirSizeRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanDirSize(
        await boundedNativeRead(
          () => live.statBhpanDir(
            expectedAccount: owner,
            folderId: folderId,
            scope: _encodeScope(scope),
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanSearchRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanSearch(
        await boundedNativeRead(
          () => live.searchBhpanFiles(
            expectedAccount: owner,
            query: query,
            scopeFolderId: scopeFolderId,
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanSuggestNameRead> suggestBhpanName(
    String parentId,
    String name,
  ) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanSuggestNameRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanSuggestName(
        await boundedNativeRead(
          () => live.suggestBhpanName(
            expectedAccount: owner,
            parentId: parentId,
            name: name,
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<BhpanShareOpenRead> openBhpanShare({
    required String shareId,
    String? password,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanShareOpenRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanShareOpen(
        await boundedNativeRead(
          () => live.openBhpanShare(
            expectedAccount: owner,
            shareId: shareId,
            password: password,
          ),
        ),
      ),
      // Prompting for a share password is an expected user step, not an outage.
      failureOf: (r) => r.passwordRequired ? null : r.failure,
    );
  }

  @override
  Future<BhpanDownloadRead> downloadBhpanFile(
    String itemId, {
    required BhpanScope scope,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const BhpanDownloadRead(failure: FailureCode.sessionExpired);
    }
    return ServiceHealthTracker.shared.observe(
      ServiceEndpointId.bhpan,
      () async => decodeBhpanDownload(
        await boundedNativeRead(
          () => live.downloadBhpanFile(
            expectedAccount: owner,
            itemId: itemId,
            scope: _encodeScope(scope),
          ),
        ),
      ),
      failureOf: (r) => r.failure,
    );
  }

  @override
  Future<MutationResponse> createBhpanDir({
    required String parentId,
    required String name,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再新建文件夹',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.createBhpanDir(
          expectedAccount: owner,
          parentId: parentId,
          name: name,
        ),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '新建文件夹结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
  }

  @override
  Future<MutationResponse> renameBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String newName,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再重命名',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.renameBhpanItem(
          expectedAccount: owner,
          itemId: itemId,
          kind: _encodeKind(kind),
          newName: newName,
        ),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '重命名结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
  }

  @override
  Future<MutationResponse> moveBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再移动条目',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.moveBhpanItem(
          expectedAccount: owner,
          itemId: itemId,
          kind: _encodeKind(kind),
          destParentId: destParentId,
        ),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '移动结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
  }

  @override
  Future<MutationResponse> copyBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
    bool fromShare = false,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再复制或另存',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.copyBhpanItem(
          expectedAccount: owner,
          itemId: itemId,
          kind: _encodeKind(kind),
          destParentId: destParentId,
          fromShare: fromShare,
        ),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '复制/另存结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
  }

  @override
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再移入回收站',
      );
    }
    try {
      return await boundedNativeWrite(
        () => live.deleteBhpanItem(
          expectedAccount: owner,
          itemId: itemId,
          kind: _encodeKind(kind),
        ),
      );
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '移入回收站结果待核实，请刷新目录核对，切勿重复提交',
      );
    }
  }

  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) => uploadBhpanFilePayload(
    parentId: parentId,
    scope: scope,
    name: name,
    payload: MemoryPayload(bytes),
    onProgress: onProgress,
    isCancelled: isCancelled,
  );

  @override
  Future<MutationResponse> uploadBhpanFilePayload({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required UploadPayload payload,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '请先登录学校账号后再上传文件',
      );
    }
    if (isCancelled?.call() ?? false) {
      return const MutationResponse(state: 'notSubmitted', message: '已取消上传');
    }
    final channel = selectBhpanUploadChannel(
      scope: scope,
      bytes: payload.length,
      fastMatch: false,
    );
    onProgress?.call(BhpanTransferPhase.uploading, 0, payload.length, channel);
    try {
      final response = await boundedNativeWrite(
        () => switch (payload) {
          MemoryPayload(:final bytes) => live.uploadBhpanFile(
            expectedAccount: owner,
            parentId: parentId,
            scope: _encodeScope(scope),
            name: name,
            bytes: bytes,
          ),
          BufferedPayload(:final sink) => staging.uploadBufferToBhpan(
            expectedAccount: owner,
            parentId: parentId,
            scope: _encodeScope(scope),
            name: name,
            buffer: (sink as NativeUploadSink).buffer,
          ),
        },
      );
      if (response.state == 'accepted') {
        onProgress?.call(
          BhpanTransferPhase.completed,
          payload.length,
          payload.length,
          channel,
        );
      }
      return response;
    } catch (_) {
      return const MutationResponse(
        state: 'uncertain',
        message: '上传结果待核实，请刷新目录核对，切勿重复上传',
      );
    }
  }
}
