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

/// A single-use buffer. Its storage remains on the native side of the bridge.
abstract interface class UploadSink {
  Future<void> append(int offset, Uint8List chunk);
  void dispose();
}

abstract interface class UploadBufferFactory {
  Future<UploadSink> startUpload(int size);
}

sealed class UploadPayload {
  const UploadPayload(this.length);
  final int length;
  void dispose();
}

final class MemoryPayload extends UploadPayload {
  MemoryPayload(this.bytes) : super(bytes.length);
  final Uint8List bytes;
  @override
  void dispose() {}
}

final class BufferedPayload extends UploadPayload {
  const BufferedPayload(super.length, this.sink);
  final UploadSink sink;
  @override
  void dispose() => sink.dispose();
}

/// Keep byte-only callers (including synthetic gateways) on the bounded reader.
Future<Uint8List> readConfirmedUpload(
  XFile file, {
  required int size,
  required int limit,
  DateTime? modified,
  required bool Function() isCurrent,
}) async {
  final result = await prepareUpload(
    file,
    size: size,
    limit: limit,
    modified: modified,
    isCurrent: isCurrent,
  );
  return (result as MemoryPayload).bytes;
}

/// Read one provider stream in order. Await each bridge transfer before reusing
/// scratch space. Verification runs before opening and after closing the stream.
Future<UploadPayload> prepareUpload(
  XFile file, {
  required int size,
  required int limit,
  DateTime? modified,
  required bool Function() isCurrent,
  UploadBufferFactory? factory,
}) async {
  if (size <= 0 || size > limit) throw const FormatException('文件大小无效');
  void checkCurrent() {
    if (!isCurrent()) throw StateError('选择已失效');
  }

  Future<void> verify() async {
    checkCurrent();
    if (await file.length() != size ||
        (modified != null && await file.lastModified() != modified)) {
      throw const FormatException('文件已变化，请重新选择');
    }
    checkCurrent();
  }

  await verify();
  const chunkSize = 256 * 1024;
  // A drive handoff already owns a complete buffer. Avoid openRead's sublist.
  final memory = file is InMemoryUpload ? await file.readAsBytes() : null;
  checkCurrent();
  if (memory != null && memory.length != size) {
    throw const FormatException('文件已失效');
  }
  final buffered = factory != null && size >= 1024 * 1024;
  if (memory != null && !buffered) return MemoryPayload(memory);

  final sink = buffered ? await factory.startUpload(size) : null;
  try {
    checkCurrent();
    if (memory != null && sink != null) {
      for (var start = 0; start < size; start += chunkSize) {
        final end = (start + chunkSize).clamp(0, size);
        await sink.append(start, Uint8List.sublistView(memory, start, end));
        checkCurrent();
      }
      await verify();
      return BufferedPayload(size, sink);
    }
    final block = Uint8List(sink == null ? size : chunkSize);
    var offset = 0;
    var filled = 0;
    await for (final chunk in file.openRead()) {
      checkCurrent();
      if (chunk.length > size - offset - filled) {
        throw const FormatException('文件已增大，请重新选择');
      }
      var start = 0;
      while (start < chunk.length) {
        final count = (chunk.length - start).clamp(0, block.length - filled);
        block.setRange(filled, filled + count, chunk, start);
        filled += count;
        start += count;
        if (sink != null && filled == block.length) {
          await sink.append(offset, block);
          checkCurrent();
          offset += filled;
          filled = 0;
        }
      }
    }
    if (offset + filled != size) throw const FormatException('文件不完整，请重新选择');
    if (sink != null && filled != 0) {
      checkCurrent();
      await sink.append(offset, Uint8List.sublistView(block, 0, filled));
    }
    await verify();
    return sink == null ? MemoryPayload(block) : BufferedPayload(size, sink);
  } catch (_) {
    sink?.dispose();
    rethrow;
  }
}

/// Shares a local payload budget across the foreground upload flows. Small
/// files can overlap up to 32 MiB. A larger, otherwise valid file runs alone.
/// Never queue a confirmed write for later execution in a different session.
final class UploadBufferLease {
  UploadBufferLease._(this._size);
  static const _sharedLimit = 32 * 1024 * 1024;
  static const busyMessage = '其他文件正在上传，请等待完成后再试';
  static int _reserved = 0;
  int _size;

  static UploadBufferLease? tryAcquire(int size) {
    if (size <= 0) throw ArgumentError.value(size, 'size');
    if (_reserved > 0 && _reserved + size > _sharedLimit) return null;
    _reserved += size;
    return UploadBufferLease._(size);
  }

  /// Release only when the gateway has finished using the buffer.
  void release() {
    _reserved -= _size;
    _size = 0;
  }
}
