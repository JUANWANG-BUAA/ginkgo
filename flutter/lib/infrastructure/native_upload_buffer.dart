import 'dart:typed_data';

import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/src/rust/api/live/upload_buffer.dart' as bridge;

mixin NativeUploadBuffers implements UploadBufferFactory {
  String? get expectedAccount;

  @override
  Future<UploadSink> startUpload(int size) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) throw StateError('账号已变化');
    return NativeUploadSink(
      await bridge.startUploadBuffer(expectedAccount: owner, size: size),
    );
  }
}

final class NativeUploadSink implements UploadSink {
  NativeUploadSink(this.buffer);
  final bridge.UploadBuffer buffer;

  @override
  Future<void> append(int offset, Uint8List chunk) async {
    if (!await bridge.appendUploadChunk(
      buffer: buffer,
      offset: offset,
      chunk: chunk,
    )) {
      throw const FormatException('文件分块不完整');
    }
  }

  @override
  void dispose() => buffer.dispose();
}
