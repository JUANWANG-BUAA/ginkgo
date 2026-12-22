@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/infrastructure/demo_cloud_print.dart';
import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';
import 'package:ginkgo_mirror/src/rust/api/live/upload_buffer.dart' as bridge;
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

const _size = 1024 * 1024 + 37;

class _Provider extends XFile {
  _Provider() : super('synthetic${Platform.pathSeparator}a.pdf');
  DateTime modified = DateTime.utc(2026);
  int delta = 0;
  bool change = false;
  @override
  Future<int> length() async => _size;
  @override
  Future<DateTime> lastModified() async => modified;
  @override
  Future<Uint8List> readAsBytes() => throw StateError('unexpected full read');
  @override
  Stream<Uint8List> openRead([int? start, int? end]) async* {
    final bytes = Uint8List(_size + delta);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = i % 251;
    }
    yield Uint8List.sublistView(bytes, 0, 13);
    yield Uint8List.sublistView(bytes, 13);
    if (change) modified = DateTime.utc(2027);
  }
}

class _Sink implements UploadSink {
  final chunks = <int>[];
  final data = BytesBuilder();
  final started = Completer<void>();
  Completer<void>? wait;
  int disposed = 0;
  @override
  Future<void> append(int offset, Uint8List chunk) async {
    expect(offset, data.length);
    chunks.add(chunk.length);
    if (!started.isCompleted) started.complete();
    if (wait != null) await wait!.future;
    data.add(chunk);
  }

  @override
  void dispose() => disposed++;
}

class _Printer with DemoCloudPrint implements BufferedCloudPrintGateway {
  final sink = _Sink();
  int submissions = 0;
  int byteCalls = 0;
  @override
  Future<UploadSink> startUpload(int size) async {
    expect(size, _size);
    return sink;
  }

  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) async {
    byteCalls++;
    return const MutationResponse(state: 'accepted', message: 'ok');
  }

  @override
  Future<MutationResponse> uploadCloudPrintFilePayload({
    required String name,
    required UploadPayload payload,
    required CloudPrintOptions options,
  }) async {
    expect((payload as BufferedPayload).sink, same(sink));
    expect(sink.disposed, 0);
    submissions++;
    return const MutationResponse(state: 'accepted', message: 'ok');
  }
}

void main() {
  test('不同大小的来源分块按顺序合并，逐块等待接收，提交一次并释放', () async {
    final printer = _Printer();
    final sink = printer.sink..wait = Completer<void>();
    final controller = CloudPrintController(printer);
    addTearDown(controller.dispose);
    await controller.addPickedFiles([_Provider()]);
    final done = controller.submitSelectedUploads();
    await sink.started.future.timeout(const Duration(seconds: 3));
    expect(sink.chunks, [256 * 1024]);
    expect(printer.submissions, 0);
    sink.wait!.complete();
    await done;
    expect(sink.chunks, [256 * 1024, 256 * 1024, 256 * 1024, 256 * 1024, 37]);
    final result = sink.data.takeBytes();
    expect(result.length, _size);
    for (var i = 0; i < result.length; i++) {
      if (result[i] != i % 251) fail('unexpected byte at $i');
    }
    expect(printer.byteCalls, 0);
    expect(printer.submissions, 1);
    expect(sink.disposed, 1);
    expect(controller.uploadRecords.single.state, 'accepted');
  });

  test('文件增长、截断和时间戳变化会释放缓冲，不上传或自动回退', () async {
    for (final file in [
      _Provider()..delta = 1,
      _Provider()..delta = -1,
      _Provider()..change = true,
    ]) {
      final printer = _Printer();
      final controller = CloudPrintController(printer);
      addTearDown(controller.dispose);
      await controller.addPickedFiles([file]);
      await controller.submitSelectedUploads();
      expect(printer.submissions, 0);
      expect(printer.byteCalls, 0);
      expect(printer.sink.disposed, 1);
      expect(controller.uploadRecords.single.state, 'notSubmitted');
    }
  });

  test('页面关闭时不再读取或发送后续分块', () async {
    final printer = _Printer();
    final sink = printer.sink..wait = Completer<void>();
    final controller = CloudPrintController(printer);
    await controller.addPickedFiles([_Provider()]);
    final done = controller.submitSelectedUploads();
    await sink.started.future.timeout(const Duration(seconds: 3));
    controller.dispose();
    sink.wait!.complete();
    await done;
    expect(sink.chunks, hasLength(1));
    expect(sink.disposed, 1);
    expect(printer.byteCalls + printer.submissions, 0);
    UploadBufferLease.tryAcquire(_size * 64)!.release();
  });

  final library = Platform.environment['GINKGO_HOST_BRIDGE'];
  test('宿主桥接在完整接收后拒绝跨账号使用和非法目标，全程无需会话', () async {
    await RustLib.init(externalLibrary: ExternalLibrary.open(library!));
    const a = NativeMirrorService(expectedAccount: 'synthetic-a');
    const b = NativeMirrorService(expectedAccount: 'synthetic-b');
    for (final target in [a, b]) {
      final payload = await prepareUpload(
        _Provider(),
        size: _size,
        limit: _size,
        isCurrent: () => true,
        factory: a,
      );
      try {
        expect(payload, isA<BufferedPayload>());
        final result = await target.uploadBhpanFilePayload(
          parentId: '',
          scope: BhpanScope.recycle,
          name: 'sample.pdf',
          payload: payload,
        );
        expect(result.state, 'notSubmitted');
        expect(
          result.message,
          contains(identical(a, target) ? '目标目录无效' : '账号已变化'),
        );
      } finally {
        payload.dispose();
      }
    }
    final printFile = await prepareUpload(
      InMemoryUpload('local.pdf', Uint8List(_size)),
      size: _size,
      limit: _size,
      isCurrent: () => true,
      factory: a,
    );
    try {
      final result = await b.uploadCloudPrintFilePayload(
        name: 'local.pdf',
        payload: printFile,
        options: const CloudPrintOptions(),
      );
      expect(result.state, 'notSubmitted');
      expect(result.message, contains('账号已变化'));
    } finally {
      printFile.dispose();
    }
    final incomplete = await bridge.startUploadBuffer(
      expectedAccount: 'synthetic-a',
      size: 10,
    );
    try {
      final result = await bridge.uploadBufferToHomework(
        expectedAccount: 'synthetic-a',
        assignmentId: '',
        name: 'local.pdf',
        buffer: incomplete,
      );
      expect(result.data, isNull);
      expect(result.failure, FailureCode.invalidRequest);
    } finally {
      incomplete.dispose();
    }
  }, skip: library == null);
}
