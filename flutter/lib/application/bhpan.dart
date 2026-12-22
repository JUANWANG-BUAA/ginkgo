import 'dart:typed_data';

import 'package:flutter/foundation.dart' show TargetPlatform;

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';

/// Official portal link key registered in `student_services.rs`.
const String kBhpanOfficialServiceId = 'official-bhpan';

/// Single-request upload ceiling before switching to 20 MiB multipart parts.
const int kBhpanSingleUploadMaxBytes = 100 * 1024 * 1024;

/// Phase 1 Android in-memory SAF save limit (matches `HomeworkFileSaver.LIMIT`).
/// Desktop platforms (macOS/Windows) support up to [kBhpanSingleUploadMaxBytes].
const int kBhpanAndroidDownloadMaxBytes = 20 * 1024 * 1024;

/// Returns the Phase 1 maximum local download/save size for [platform].
int bhpanMaxDownloadBytesForPlatform(TargetPlatform platform) =>
    platform == TargetPlatform.android
    ? kBhpanAndroidDownloadMaxBytes
    : kBhpanSingleUploadMaxBytes;

/// Fixed multipart chunk size (20 MiB).
const int kBhpanMultipartChunkBytes = 20 * 1024 * 1024;

/// Maximum valid display name length.
const int kBhpanMaxNameChars = 255;

/// Maximum valid search keyword length.
const int kBhpanMaxSearchQueryChars = 128;

enum BhpanRootKind {
  personal('个人文档库'),
  shared('共享文档库'),
  department('部门文档库'),
  group('群组文档库');

  const BhpanRootKind(this.label);
  final String label;

  BhpanScope get scope => switch (this) {
    BhpanRootKind.personal => BhpanScope.personal,
    BhpanRootKind.shared => BhpanScope.shared,
    BhpanRootKind.department => BhpanScope.department,
    BhpanRootKind.group => BhpanScope.group,
  };
}

enum BhpanItemKind { folder, file }

enum BhpanScope {
  personal('个人文档库'),
  shared('共享文档库'),
  department('部门文档库'),
  group('群组文档库'),
  receivedShare('他人分享'),
  recycle('回收站');

  const BhpanScope(this.label);
  final String label;

  bool get isPersonalWritable => this == BhpanScope.personal;
  bool get isReadOnlyRecycle => this == BhpanScope.recycle;

  BhpanRootKind? get rootKind => switch (this) {
    BhpanScope.personal => BhpanRootKind.personal,
    BhpanScope.shared => BhpanRootKind.shared,
    BhpanScope.department => BhpanRootKind.department,
    BhpanScope.group => BhpanRootKind.group,
    BhpanScope.receivedShare || BhpanScope.recycle => null,
  };
}

enum BhpanSortField {
  name('名称'),
  modified('修改时间'),
  size('大小');

  const BhpanSortField(this.label);
  final String label;
}

List<BhpanItem> filterBhpanItems(List<BhpanItem> items, String filter) {
  final needle = filter.trim().toLowerCase();
  if (needle.isEmpty) return items;
  return items
      .where((item) => item.name.toLowerCase().contains(needle))
      .toList(growable: false);
}

/// Sorts BUAA Cloud Drive items with folders always preceding files.
List<BhpanItem> sortBhpanItems(
  List<BhpanItem> raw, {
  required BhpanSortField field,
  required bool ascending,
}) {
  final copy = List<BhpanItem>.of(raw);
  copy.sort((a, b) {
    if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
    final cmp = switch (field) {
      BhpanSortField.name => a.name.toLowerCase().compareTo(
        b.name.toLowerCase(),
      ),
      BhpanSortField.modified => (a.modifiedAt ?? 0).compareTo(
        b.modifiedAt ?? 0,
      ),
      BhpanSortField.size => (a.sizeBytes ?? -1).compareTo(b.sizeBytes ?? -1),
    };
    return ascending ? cmp : -cmp;
  });
  return List.unmodifiable(copy);
}

enum BhpanUploadChannel {
  fastUpload('秒传'),
  singleUpload('普通上传'),
  multipartUpload('分片上传');

  const BhpanUploadChannel(this.label);
  final String label;
}

enum BhpanTransferPhase {
  queued('排队中'),
  hashing('校验摘要'),
  uploading('正在上传'),
  downloading('正在下载'),
  completed('已完成'),
  cancelled('已取消'),
  failed('失败'),
  uncertain('结果待核实');

  const BhpanTransferPhase(this.label);
  final String label;

  bool get isTerminal => switch (this) {
    BhpanTransferPhase.completed ||
    BhpanTransferPhase.cancelled ||
    BhpanTransferPhase.failed ||
    BhpanTransferPhase.uncertain => true,
    _ => false,
  };
}

class BhpanQuota {
  const BhpanQuota({required this.allocatedBytes, required this.usedBytes});

  final int allocatedBytes;
  final int usedBytes;

  int get remainingBytes =>
      usedBytes >= allocatedBytes ? 0 : allocatedBytes - usedBytes;

  double get usageRatio {
    if (allocatedBytes <= 0) return 0;
    return (usedBytes / allocatedBytes).clamp(0.0, 1.0);
  }
}

class BhpanItem {
  const BhpanItem({
    required this.id,
    required this.name,
    required this.kind,
    this.sizeBytes,
    this.modifiedAt,
    required this.scope,
    this.parentPath,
    this.rev,
  });

  final String id;
  final String name;
  final BhpanItemKind kind;
  final int? sizeBytes;
  final int? modifiedAt;
  final BhpanScope scope;
  final String? parentPath;
  final String? rev;

  bool get isFolder => kind == BhpanItemKind.folder;

  /// Whether this file satisfies library cloud print extension and 32 MiB limits.
  bool get canSendToCloudPrint {
    if (isFolder) return false;
    final size = sizeBytes;
    if (size == null || size <= 0) return false;
    return validateCloudPrintCandidate(name, size).supported;
  }

  String get extensionLower {
    if (isFolder) return '';
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot + 1 >= name.length) return '';
    return name.substring(dot + 1).toLowerCase();
  }
}

class BhpanDirListing {
  const BhpanDirListing({
    this.items = const [],
    this.complete = true,
    this.totalHint,
  });

  final List<BhpanItem> items;
  final bool complete;
  final int? totalHint;
}

class BhpanDirSize {
  const BhpanDirSize({
    required this.folders,
    required this.files,
    required this.totalBytes,
  });

  final int folders;
  final int files;
  final int totalBytes;
}

class BhpanSearchHit {
  const BhpanSearchHit({
    required this.item,
    required this.parentPath,
    this.highlightName,
  });

  final BhpanItem item;
  final String parentPath;
  final String? highlightName;
}

class BhpanSearchResult {
  const BhpanSearchResult({
    this.hits = const [],
    this.total = 0,
    this.hasMore = false,
  });

  final List<BhpanSearchHit> hits;
  final int total;
  final bool hasMore;
}

class BhpanReceivedShare {
  const BhpanReceivedShare({
    required this.shareId,
    required this.title,
    required this.root,
    required this.passwordRequired,
    required this.canDownload,
    required this.canSave,
    required this.canUpload,
    this.expiresAt,
  });

  final String shareId;
  final String title;
  final BhpanItem root;
  final bool passwordRequired;
  final bool canDownload;
  final bool canSave;
  final bool canUpload;
  final String? expiresAt;
}

class BhpanParsedShareInput {
  const BhpanParsedShareInput({required this.shareId, this.extractedPassword});

  final String shareId;
  final String? extractedPassword;
}

class BhpanBreadcrumb {
  const BhpanBreadcrumb({
    required this.id,
    required this.name,
    required this.scope,
  });

  final String id;
  final String name;
  final BhpanScope scope;
}

class BhpanTransferTask {
  const BhpanTransferTask({
    required this.id,
    required this.name,
    required this.isUpload,
    required this.phase,
    required this.transferredBytes,
    required this.totalBytes,
    this.canCancel = true,
    this.channel,
    this.message,
  });

  final String id;
  final String name;
  final bool isUpload;
  final BhpanTransferPhase phase;
  final int transferredBytes;
  final int totalBytes;
  final bool canCancel;
  final BhpanUploadChannel? channel;
  final String? message;

  double get progress {
    if (totalBytes <= 0) return phase == BhpanTransferPhase.completed ? 1.0 : 0;
    return (transferredBytes / totalBytes).clamp(0.0, 1.0);
  }

  BhpanTransferTask copyWith({
    BhpanTransferPhase? phase,
    int? transferredBytes,
    int? totalBytes,
    bool? canCancel,
    BhpanUploadChannel? channel,
    String? message,
  }) => BhpanTransferTask(
    id: id,
    name: name,
    isUpload: isUpload,
    phase: phase ?? this.phase,
    transferredBytes: transferredBytes ?? this.transferredBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    canCancel: canCancel ?? this.canCancel,
    channel: channel ?? this.channel,
    message: message ?? this.message,
  );
}

class BhpanQuotaRead {
  const BhpanQuotaRead({this.quota, this.failure});
  final BhpanQuota? quota;
  final FailureCode? failure;
}

class BhpanRootsRead {
  const BhpanRootsRead({this.roots = const [], this.failure});
  final List<BhpanItem> roots;
  final FailureCode? failure;
}

class BhpanDirRead {
  const BhpanDirRead({this.listing, this.failure});
  final BhpanDirListing? listing;
  final FailureCode? failure;
}

class BhpanDirSizeRead {
  const BhpanDirSizeRead({this.size, this.failure});
  final BhpanDirSize? size;
  final FailureCode? failure;
}

class BhpanSearchRead {
  const BhpanSearchRead({this.result, this.failure});
  final BhpanSearchResult? result;
  final FailureCode? failure;
}

class BhpanSuggestNameRead {
  const BhpanSuggestNameRead({this.suggestedName, this.failure});
  final String? suggestedName;
  final FailureCode? failure;
}

class BhpanShareOpenRead {
  const BhpanShareOpenRead({
    this.share,
    this.passwordRequired = false,
    this.failure,
    this.message,
  });
  final BhpanReceivedShare? share;
  final bool passwordRequired;
  final FailureCode? failure;
  final String? message;
}

class BhpanDownloadRead {
  const BhpanDownloadRead({this.name, this.bytes, this.failure});
  final String? name;
  final Uint8List? bytes;
  final FailureCode? failure;
}

/// Validates a cloud drive file or folder name; returns `null` when valid.
String? validateBhpanName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '名称不能为空';
  if (trimmed != raw) return '名称首尾不能包含空格';
  if (trimmed == '.' || trimmed == '..') return '名称不能为“.”或“..”';
  if (trimmed.endsWith('.')) return '名称不能以“.”结尾';
  if (trimmed.runes.length > kBhpanMaxNameChars) {
    return '名称不能超过 $kBhpanMaxNameChars 个字符';
  }
  if (RegExp(r'[\x00-\x1f\x7f/\\:*?"<>|]').hasMatch(trimmed)) {
    return '名称不能包含 / \\ : * ? " < > | 或控制字符';
  }
  return null;
}

final RegExp _kShareIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// Parses a bare share ID, an HTTPS link on [allowedHost], or a full pasted
/// Chinese share message containing both the link and an extraction code.
BhpanParsedShareInput? parseBhpanShareInput(
  String raw, {
  required String allowedHost,
}) {
  final text = raw.trim();
  if (text.isEmpty || allowedHost.isEmpty) return null;

  if (!text.contains('://') &&
      !RegExp(r'\s').hasMatch(text) &&
      !text.contains('/')) {
    return _kShareIdPattern.hasMatch(text)
        ? BhpanParsedShareInput(shareId: text)
        : null;
  }

  if (text.contains('http://') && !text.contains('https://')) {
    return null;
  }
  final start = text.indexOf('https://');
  if (start < 0) return null;
  final tail = text.substring(start);
  final stopMatch = RegExp(
    r'[\s，。；！？）)\]】>"'
    "'"
    r']',
  ).firstMatch(tail);
  final candidate = stopMatch == null
      ? tail
      : tail.substring(0, stopMatch.start);

  final afterScheme = candidate.substring('https://'.length);
  final slash = afterScheme.indexOf('/');
  if (slash <= 0) return null;
  final authority = afterScheme.substring(0, slash);
  final pathRest = afterScheme.substring(slash + 1);
  if (authority.contains('@') ||
      authority.toLowerCase() != allowedHost.toLowerCase()) {
    return null;
  }
  if (pathRest.contains('?') || pathRest.contains('#')) return null;
  if (!pathRest.startsWith('link/')) return null;
  final id = pathRest.substring('link/'.length);
  if (!_kShareIdPattern.hasMatch(id)) return null;

  final password = _extractSharePassword(text);
  return BhpanParsedShareInput(shareId: id, extractedPassword: password);
}

String? _extractSharePassword(String text) {
  final match = RegExp(r'(?:提取码|访问码|密码)[\s:：=为]*([A-Za-z0-9_-]{1,32})')
      .firstMatch(text);
  return match?.group(1);
}

/// Chooses the AnyShare upload channel for [scope] and file size in [bytes].
BhpanUploadChannel selectBhpanUploadChannel({
  required BhpanScope scope,
  required int bytes,
  required bool fastMatch,
}) {
  if (fastMatch && scope == BhpanScope.personal) {
    return BhpanUploadChannel.fastUpload;
  }
  if (bytes <= kBhpanSingleUploadMaxBytes) {
    return BhpanUploadChannel.singleUpload;
  }
  return BhpanUploadChannel.multipartUpload;
}

String formatBhpanBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kib = bytes / 1024;
  if (kib < 1024) return '${kib.toStringAsFixed(kib >= 100 ? 0 : 1)} KiB';
  final mib = kib / 1024;
  if (mib < 1024) return '${mib.toStringAsFixed(mib >= 10 ? 1 : 2)} MiB';
  final gib = mib / 1024;
  return '${gib.toStringAsFixed(gib >= 100 ? 1 : 2)} GiB';
}

String formatBhpanTimestamp(int? epochSeconds) {
  if (epochSeconds == null || epochSeconds <= 0) return '时间未知';
  final dt = DateTime.fromMillisecondsSinceEpoch(
    epochSeconds * 1000,
    isUtc: true,
  ).add(const Duration(hours: 8));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}:${two(dt.minute)}';
}

String bhpanFailureMessage(FailureCode code) => switch (code) {
  FailureCode.sessionExpired ||
  FailureCode.moduleAuthRequired => '北航云盘登录已失效，请重新登录直连会话后重试。',
  FailureCode.accessPolicyDenied => '当前路线或权限限制访问北航云盘，请确认已使用直连模式。',
  FailureCode.changedResponse => '北航云盘返回结构发生变化，请稍后更新客户端或前往网页端核对。',
  FailureCode.businessRejected => '北航云盘拒绝了本次操作，请核对目标、权限或同名冲突。',
  FailureCode.networkUnreachable => '当前网络不可达北航云盘，请检查校园网或直连网络后重试。',
  _ => '北航云盘服务暂不可用，请稍后重试。',
};

typedef BhpanUploadProgressCallback = void Function(
  BhpanTransferPhase phase,
  int transferredBytes,
  int totalBytes,
  BhpanUploadChannel channel,
);

/// Application port for BUAA Cloud Drive (Phase 1 core workbench + search +
/// received share links + file mutations).
abstract interface class BhpanGateway {
  bool get isSyntheticDemo;
  bool get supportsUploadCancellation;
  String get shareHost;

  Future<BhpanQuotaRead> loadBhpanQuota();
  Future<BhpanRootsRead> loadBhpanRoots(BhpanRootKind kind);
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  });
  Future<BhpanDirSizeRead> statBhpanDir(
    String folderId, {
    required BhpanScope scope,
  });
  Future<BhpanSearchRead> searchBhpanFiles(
    String query, {
    String? scopeFolderId,
  });
  Future<BhpanSuggestNameRead> suggestBhpanName(String parentId, String name);
  Future<BhpanShareOpenRead> openBhpanShare({
    required String shareId,
    String? password,
  });
  Future<BhpanDownloadRead> downloadBhpanFile(
    String itemId, {
    required BhpanScope scope,
  });
  Future<MutationResponse> createBhpanDir({
    required String parentId,
    required String name,
  });
  Future<MutationResponse> renameBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String newName,
  });
  Future<MutationResponse> moveBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
  });
  Future<MutationResponse> copyBhpanItem({
    required String itemId,
    required BhpanItemKind kind,
    required String destParentId,
    bool fromShare = false,
  });
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  });
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  });
}

/// Optional native path for large uploads. Byte-only gateways remain supported.
abstract interface class BufferedBhpanGateway
    implements BhpanGateway, UploadBufferFactory {
  Future<MutationResponse> uploadBhpanFilePayload({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required UploadPayload payload,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  });
}
