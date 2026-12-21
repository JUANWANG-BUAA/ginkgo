import 'dart:typed_data';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan_seed.dart';

/// Stateful in-memory synthetic BUAA Cloud Drive tree for Demo mode and UI
/// simulation. Never touches real accounts, cookies, or disk storage.
class DemoBhpanStore {
  DemoBhpanStore({this.simulateTransferDelay = false}) {
    seedDemoBhpanTree(_nodes, _shares);
  }

  final bool simulateTransferDelay;
  static const int _kAllocatedBytes = 200 * 1024 * 1024 * 1024;
  static const int _kBaseUsedBytes = 42 * 1024 * 1024 * 1024 + 640 * 1024 * 1024;

  final Map<String, DemoBhpanNode> _nodes = {};
  final Map<String, DemoBhpanShareDef> _shares = {};
  int _extraUsedBytes = 0;
  int _seq = 100;

  String _pathOf(String? nodeId) {
    final segments = <String>[];
    var cursor = nodeId;
    final visited = <String>{};
    while (cursor != null && visited.add(cursor)) {
      final node = _nodes[cursor];
      if (node == null) break;
      segments.add(node.name);
      cursor = node.parentId;
    }
    return segments.reversed.join(' / ');
  }

  bool _isDescendant(String ancestorId, String candidateId) {
    var cursor = candidateId;
    final visited = <String>{};
    while (visited.add(cursor)) {
      if (cursor == ancestorId) return true;
      final parent = _nodes[cursor]?.parentId;
      if (parent == null) return false;
      cursor = parent;
    }
    return false;
  }

  bool _hasSiblingNamed(String parentId, String name, {String? excludingId}) =>
      _nodes.values.any(
        (n) =>
            n.parentId == parentId &&
            n.id != excludingId &&
            n.name.toLowerCase() == name.toLowerCase(),
      );

  String suggestUniqueName(String parentId, String baseName) {
    if (!_hasSiblingNamed(parentId, baseName)) return baseName;
    final dot = baseName.lastIndexOf('.');
    final hasExt = dot > 0 && dot + 1 < baseName.length;
    final stem = hasExt ? baseName.substring(0, dot) : baseName;
    final ext = hasExt ? baseName.substring(dot) : '';
    for (var i = 1; i < 100; i++) {
      final candidate = '$stem ($i)$ext';
      if (!_hasSiblingNamed(parentId, candidate)) return candidate;
    }
    return '${stem}_${++_seq}$ext';
  }

  BhpanQuota quota() => BhpanQuota(
    allocatedBytes: _kAllocatedBytes,
    usedBytes: _kBaseUsedBytes + _extraUsedBytes,
  );

  List<BhpanItem> roots(BhpanRootKind kind) => _nodes.values
      .where((n) => n.parentId == null && n.scope == kind.scope)
      .map((n) => n.toItem())
      .toList(growable: false);

  BhpanDirRead listDir(String folderId) {
    final parent = _nodes[folderId];
    if (parent == null || parent.kind != BhpanItemKind.folder) {
      return const BhpanDirRead(failure: FailureCode.businessRejected);
    }
    final parentPath = _pathOf(folderId);
    final items = _nodes.values
        .where((n) => n.parentId == folderId)
        .map((n) => n.toItem(parentPath: parentPath))
        .toList(growable: false);
    return BhpanDirRead(
      listing: BhpanDirListing(
        items: items,
        complete: true,
        totalHint: items.length,
      ),
    );
  }

  BhpanDirSizeRead statDir(String folderId) {
    final root = _nodes[folderId];
    if (root == null) {
      return const BhpanDirSizeRead(failure: FailureCode.businessRejected);
    }
    if (root.kind == BhpanItemKind.file) {
      return BhpanDirSizeRead(
        size: BhpanDirSize(
          folders: 0,
          files: 1,
          totalBytes: root.sizeBytes ?? 0,
        ),
      );
    }
    var folders = 0;
    var files = 0;
    var totalBytes = 0;
    final queue = <String>[folderId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      for (final child in _nodes.values.where((n) => n.parentId == current)) {
        if (child.kind == BhpanItemKind.folder) {
          folders++;
          queue.add(child.id);
        } else {
          files++;
          totalBytes += child.sizeBytes ?? 0;
        }
      }
    }
    return BhpanDirSizeRead(
      size: BhpanDirSize(
        folders: folders,
        files: files,
        totalBytes: totalBytes,
      ),
    );
  }

  BhpanSearchRead search(String query, {String? scopeFolderId}) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return const BhpanSearchRead(failure: FailureCode.invalidRequest);
    }
    final hits = <BhpanSearchHit>[];
    for (final node in _nodes.values) {
      if (node.parentId == null) continue;
      if (node.scope == BhpanScope.receivedShare ||
          node.scope == BhpanScope.recycle) {
        continue;
      }
      if (scopeFolderId != null && !_isDescendant(scopeFolderId, node.id)) {
        continue;
      }
      if (node.name.toLowerCase().contains(needle)) {
        final parentPath = _pathOf(node.parentId);
        hits.add(
          BhpanSearchHit(
            item: node.toItem(parentPath: parentPath),
            parentPath: parentPath,
            highlightName: node.name,
          ),
        );
      }
    }
    hits.sort((a, b) => a.item.name.compareTo(b.item.name));
    return BhpanSearchRead(
      result: BhpanSearchResult(hits: hits, total: hits.length, hasMore: false),
    );
  }

  BhpanShareOpenRead openShare({required String shareId, String? password}) {
    final def = _shares[shareId.toUpperCase()] ?? _shares[shareId];
    if (def == null) {
      return const BhpanShareOpenRead(
        failure: FailureCode.businessRejected,
        message: '未找到该分享链接（演示样例可试 DEMO01、DEMO02 提取码 buaa 或 DEMO03）',
      );
    }
    if (def.password != null) {
      final supplied = password?.trim() ?? '';
      if (supplied.isEmpty) {
        return const BhpanShareOpenRead(
          passwordRequired: true,
          message: '该分享需要提取码',
        );
      }
      if (supplied != def.password) {
        return const BhpanShareOpenRead(
          passwordRequired: true,
          failure: FailureCode.businessRejected,
          message: '提取码不正确，请核对后重试',
        );
      }
    }
    final rootNode = _nodes[def.rootId];
    if (rootNode == null) {
      return const BhpanShareOpenRead(failure: FailureCode.changedResponse);
    }
    return BhpanShareOpenRead(
      share: BhpanReceivedShare(
        shareId: def.shareId,
        title: def.title,
        root: rootNode.toItem(),
        passwordRequired: def.password != null,
        canDownload: def.canDownload,
        canSave: def.canSave,
        canUpload: def.canUpload,
        expiresAt: def.expiresAt,
      ),
    );
  }

  BhpanDownloadRead download(String itemId, {required BhpanScope scope}) {
    final node = _nodes[itemId];
    if (node == null || scope == BhpanScope.recycle) {
      return const BhpanDownloadRead(failure: FailureCode.businessRejected);
    }
    if (node.kind == BhpanItemKind.folder) {
      return BhpanDownloadRead(
        name: '${node.name}.zip',
        bytes: Uint8List.fromList(const [0x50, 0x4B, 0x05, 0x06]),
      );
    }
    return BhpanDownloadRead(
      name: node.name,
      bytes: node.bytes ?? demoBhpanSyntheticPdf,
    );
  }

  MutationResponse createDir(String parentId, String name) {
    final nameError = validateBhpanName(name);
    if (nameError != null) {
      return MutationResponse(state: 'notSubmitted', message: nameError);
    }
    final parent = _nodes[parentId];
    if (parent == null || parent.kind != BhpanItemKind.folder) {
      return const MutationResponse(state: 'rejected', message: '目标目录不存在');
    }
    if (_hasSiblingNamed(parentId, name)) {
      final suggested = suggestUniqueName(parentId, name);
      return MutationResponse(
        state: 'rejected',
        message: '同名条目已存在（建议改名为“$suggested”）',
      );
    }
    final id = '$parentId/dir-${++_seq}';
    _nodes[id] = DemoBhpanNode(
      id: id,
      parentId: parentId,
      name: name,
      kind: BhpanItemKind.folder,
      scope: parent.scope,
      modifiedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    return MutationResponse(state: 'accepted', message: '已新建文件夹“$name”');
  }

  MutationResponse renameItem(String itemId, String newName) {
    final nameError = validateBhpanName(newName);
    if (nameError != null) {
      return MutationResponse(state: 'notSubmitted', message: nameError);
    }
    final node = _nodes[itemId];
    final parentId = node?.parentId;
    if (node == null || parentId == null) {
      return const MutationResponse(state: 'rejected', message: '该条目不支持重命名');
    }
    if (_hasSiblingNamed(parentId, newName, excludingId: itemId)) {
      final suggested = suggestUniqueName(parentId, newName);
      return MutationResponse(
        state: 'rejected',
        message: '目标目录下已有同名条目（建议改名为“$suggested”）',
      );
    }
    node.name = newName;
    node.modifiedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return MutationResponse(state: 'accepted', message: '已重命名为“$newName”');
  }

  MutationResponse moveItem(String itemId, String destParentId) {
    final node = _nodes[itemId];
    final dest = _nodes[destParentId];
    if (node == null || dest == null || dest.kind != BhpanItemKind.folder) {
      return const MutationResponse(state: 'rejected', message: '源条目或目标目录无效');
    }
    if (itemId == destParentId || _isDescendant(itemId, destParentId)) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '不能将文件夹移动到自身或其子目录下',
      );
    }
    if (node.parentId == destParentId) {
      return const MutationResponse(state: 'notSubmitted', message: '文件已在该目录中');
    }
    if (_hasSiblingNamed(destParentId, node.name, excludingId: itemId)) {
      return const MutationResponse(
        state: 'rejected',
        message: '目标目录已存在同名条目，未覆盖原文件',
      );
    }
    node.parentId = destParentId;
    node.scope = dest.scope;
    node.modifiedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return MutationResponse(state: 'accepted', message: '已移动到“${dest.name}”');
  }

  MutationResponse copyItem(
    String itemId,
    String destParentId, {
    bool fromShare = false,
  }) {
    final source = _nodes[itemId];
    final dest = _nodes[destParentId];
    if (source == null || dest == null || dest.kind != BhpanItemKind.folder) {
      return const MutationResponse(state: 'rejected', message: '源条目或目标目录无效');
    }
    if (itemId == destParentId || _isDescendant(itemId, destParentId)) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '不能将文件夹复制到自身或其子目录下',
      );
    }
    final targetName = _hasSiblingNamed(destParentId, source.name)
        ? suggestUniqueName(destParentId, source.name)
        : source.name;
    _cloneSubtree(source, destParentId, targetName, dest.scope);
    final verb = fromShare ? '已另存到' : '已复制到';
    return MutationResponse(
      state: 'accepted',
      message: '$verb“${dest.name}”（$targetName）',
    );
  }

  void _cloneSubtree(
    DemoBhpanNode source,
    String newParentId,
    String newName,
    BhpanScope targetScope,
  ) {
    final newId = '$newParentId/copy-${++_seq}';
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _nodes[newId] = DemoBhpanNode(
      id: newId,
      parentId: newParentId,
      name: newName,
      kind: source.kind,
      scope: targetScope,
      sizeBytes: source.sizeBytes,
      modifiedAt: now,
      bytes: source.bytes,
    );
    if (source.kind == BhpanItemKind.file) {
      _extraUsedBytes += source.sizeBytes ?? 0;
      return;
    }
    final children = _nodes.values
        .where((n) => n.parentId == source.id)
        .toList(growable: false);
    for (final child in children) {
      _cloneSubtree(child, newId, child.name, targetScope);
    }
  }

  MutationResponse deleteItem(String itemId) {
    final node = _nodes[itemId];
    if (node == null || node.parentId == null) {
      return const MutationResponse(state: 'rejected', message: '该条目无法删除');
    }
    final toRemove = <String>[];
    final stack = <String>[itemId];
    while (stack.isNotEmpty) {
      final current = stack.removeLast();
      toRemove.add(current);
      for (final child in _nodes.values.where((n) => n.parentId == current)) {
        stack.add(child.id);
      }
    }
    var reclaimedBytes = 0;
    for (final id in toRemove) {
      final removed = _nodes.remove(id);
      final removedSize = removed?.sizeBytes;
      if (removedSize != null && removedSize > 0) {
        reclaimedBytes += removedSize;
      }
    }
    if (reclaimedBytes > 0) {
      _extraUsedBytes = (_extraUsedBytes - reclaimedBytes).clamp(
        0,
        _extraUsedBytes,
      );
    }
    return MutationResponse(
      state: 'accepted',
      message: '已将“${node.name}”移入回收站',
    );
  }

  Future<MutationResponse> uploadFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async {
    final nameError = validateBhpanName(name);
    if (nameError != null) {
      return MutationResponse(state: 'notSubmitted', message: nameError);
    }
    if (scope == BhpanScope.recycle) {
      return const MutationResponse(
        state: 'notSubmitted',
        message: '回收站不支持上传文件',
      );
    }
    final parent = _nodes[parentId];
    if (parent == null || parent.kind != BhpanItemKind.folder) {
      return const MutationResponse(state: 'rejected', message: '目标目录不存在');
    }
    if (_hasSiblingNamed(parentId, name)) {
      final suggested = suggestUniqueName(parentId, name);
      return MutationResponse(
        state: 'rejected',
        message: '当前目录已存在“$name”（建议改名为“$suggested”）',
      );
    }
    final fastMatch =
        scope == BhpanScope.personal &&
        (name.contains('秒传') ||
            _nodes.values.any(
              (n) =>
                  n.kind == BhpanItemKind.file &&
                  n.bytes != null &&
                  n.bytes!.length == bytes.length &&
                  bytes.isNotEmpty,
            ));
    final channel = selectBhpanUploadChannel(
      scope: scope,
      bytes: bytes.length,
      fastMatch: fastMatch,
    );
    if (scope == BhpanScope.personal) {
      onProgress?.call(BhpanTransferPhase.hashing, 0, bytes.length, channel);
      if (simulateTransferDelay) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      if (isCancelled?.call() ?? false) {
        return const MutationResponse(state: 'notSubmitted', message: '已取消上传');
      }
    }
    if (channel != BhpanUploadChannel.fastUpload) {
      onProgress?.call(
        BhpanTransferPhase.uploading,
        bytes.length ~/ 2,
        bytes.length,
        channel,
      );
      if (simulateTransferDelay) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
      if (isCancelled?.call() ?? false) {
        return const MutationResponse(state: 'notSubmitted', message: '已取消上传');
      }
    }
    onProgress?.call(
      BhpanTransferPhase.completed,
      bytes.length,
      bytes.length,
      channel,
    );
    final id = '$parentId/up-${++_seq}';
    _nodes[id] = DemoBhpanNode(
      id: id,
      parentId: parentId,
      name: name,
      kind: BhpanItemKind.file,
      scope: parent.scope,
      sizeBytes: bytes.length,
      modifiedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      bytes: bytes,
    );
    _extraUsedBytes += bytes.length;
    return MutationResponse(
      state: 'accepted',
      message: '已通过${channel.label}上传“$name”',
    );
  }
}

mixin DemoBhpan implements BhpanGateway {
  static final _stores = Expando<DemoBhpanStore>();
  DemoBhpanStore get _bhpanStore => _stores[this] ??= DemoBhpanStore();

  @override
  bool get isSyntheticDemo => true;
  @override
  bool get supportsUploadCancellation => true;
  @override
  String get shareHost => 'bhpan.buaa.edu.cn';
  @override
  Future<BhpanQuotaRead> loadBhpanQuota() async =>
      BhpanQuotaRead(quota: _bhpanStore.quota());
  @override
  Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind) async =>
      BhpanRootsRead(roots: _bhpanStore.roots(kind));
  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async => _bhpanStore.listDir(folderId);
  @override
  Future<BhpanDirSizeRead> statBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async => _bhpanStore.statDir(folderId);
  @override
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  }) async => _bhpanStore.search(query, scopeFolderId: scopeFolderId);
  @override
  Future<BhpanSuggestNameRead> suggestBhpanName(
    String parentId,
    String name,
  ) async => BhpanSuggestNameRead(
    suggestedName: _bhpanStore.suggestUniqueName(parentId, name),
  );
  @override
  Future<BhpanShareOpenRead> openBhpanShare({
    required String shareId,
    String? password,
  }) async => _bhpanStore.openShare(shareId: shareId, password: password);
  @override
  Future<BhpanDownloadRead> downloadBhpanFile(
    String itemId, {
    required BhpanScope scope,
  }) async => _bhpanStore.download(itemId, scope: scope);
  @override
  Future<MutationResponse> createBhpanDir({
    required String parentId,
    required String name,
  }) async => _bhpanStore.createDir(parentId, name);
  @override
  Future<MutationResponse> renameBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String newName,
  }) async => _bhpanStore.renameItem(itemId, newName);
  @override
  Future<MutationResponse> moveBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
  }) async => _bhpanStore.moveItem(itemId, destParentId);
  @override
  Future<MutationResponse> copyBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
    bool fromShare = false,
  }) async =>
      _bhpanStore.copyItem(itemId, destParentId, fromShare: fromShare);
  @override
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  }) async => _bhpanStore.deleteItem(itemId);
  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) => _bhpanStore.uploadFile(
    parentId: parentId,
    scope: scope,
    name: name,
    bytes: bytes,
    onProgress: onProgress,
    isCancelled: isCancelled,
  );
}
