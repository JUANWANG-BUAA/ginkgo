import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';

/// Only for bytes already owned by a completed drive download. The caller
/// hands ownership to the print queue and must not mutate the buffer again.
final class InMemoryUpload extends XFile {
  InMemoryUpload(String name, super.bytes)
    : super.fromData(path: name, name: name);
}

/// Snapshot only the local metadata needed to check a later user confirmation.
/// In-memory handoffs may have no filesystem timestamp.
Future<DateTime?> uploadModificationTime(XFile file) async {
  // A cloud-drive handoff uses a display name, never a local path.
  if (file.path.isEmpty || file.path == file.name) return null;
  try {
    return await file.lastModified();
  } catch (_) {
    return null;
  }
}

/// Keeps a single, fixed-size output buffer for the existing byte-based FFI.
/// Reject both truncation and growth, even if the provider reports stale sizes.
Future<Uint8List> readConfirmedUpload(
  XFile file, {
  required int size,
  required int limit,
  DateTime? modified,
  required bool Function() isCurrent,
}) async {
  if (size <= 0 || size > limit) throw const FormatException('文件大小无效');
  Future<void> verify() async {
    if (await file.length() != size ||
        (modified != null && await file.lastModified() != modified)) {
      throw const FormatException('文件已变化，请重新选择');
    }
    if (!isCurrent()) throw StateError('选择已失效');
  }

  await verify();
  // XFile.openRead on a memory file creates a full-size sublist. The
  // trusted handoff already has bounded, complete bytes; avoid two copies.
  if (file is InMemoryUpload) {
    final bytes = await file.readAsBytes();
    if (bytes.length != size || !isCurrent()) {
      throw const FormatException('文件已失效');
    }
    return bytes;
  }
  final bytes = Uint8List(size);
  var offset = 0;
  await for (final chunk in file.openRead()) {
    if (!isCurrent()) throw StateError('选择已失效');
    if (chunk.length > size - offset) {
      throw const FormatException('文件已增大，请重新选择');
    }
    bytes.setRange(offset, offset + chunk.length, chunk);
    offset += chunk.length;
  }
  if (offset != size) throw const FormatException('文件不完整，请重新选择');
  await verify();
  return bytes;
}
