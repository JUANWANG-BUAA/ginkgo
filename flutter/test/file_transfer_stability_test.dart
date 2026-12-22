@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/infrastructure/demo_cloud_print.dart';

class _File extends XFile {
  _File(super.path);
  int reads = 0;
  int declared = 3;
  int actual = 3;
  bool denied = false;
  DateTime modified = DateTime.utc(2026);
  final started = Completer<void>();
  Completer<void>? release;
  @override
  Future<int> length() async => declared;
  @override
  Future<DateTime> lastModified() async => modified;
  @override
  Future<Uint8List> readAsBytes() async {
    reads++;
    return Uint8List(actual);
  }

  @override
  Stream<Uint8List> openRead([int? start, int? end]) async* {
    reads++;
    if (!started.isCompleted) started.complete();
    if (release != null) await release!.future;
    if (denied) throw StateError('file unavailable');
    yield Uint8List(actual);
  }
}

class _Print with DemoCloudPrint {
  Completer<CloudPrintJobsRead>? pendingJobs;
  int deleteCount = 0;
  @override
  Future<CloudPrintJobsRead> loadCloudPrintJobs() =>
      pendingJobs?.future ?? super.loadCloudPrintJobs();
  @override
  Future<MutationResponse> deleteCloudPrintJob(String jobId) async {
    deleteCount++;
    throw TimeoutException('合成超时');
  }

  final sent = <String>[];
  final first = Completer<void>();
  Completer<void>? release;
  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) async {
    sent.add(name);
    if (!first.isCompleted) first.complete();
    if (release != null) await release!.future;
    return const MutationResponse(state: 'accepted', message: 'ok');
  }
}

void main() {
  test('大文件独占缓冲额度，冲突时不读文件、不延后自动发送', () async {
    final large = UploadBufferLease.tryAcquire(100 * 1024 * 1024)!;
    addTearDown(large.release);
    final printer = _Print();
    final controller = CloudPrintController(printer);
    addTearDown(controller.dispose);
    final file = _File('report.pdf');
    await controller.addPickedFiles([file]);
    await controller.submitSelectedUploads();
    expect(controller.uploadRecords.single.state, 'notSubmitted');
    expect(controller.selectedFiles, hasLength(1));
    expect(file.reads, 0);
    large.release();
    await Future<void>.delayed(Duration.zero);
    expect(printer.sent, isEmpty);
    await controller.submitSelectedUploads();
    expect(printer.sent, ['report.pdf']);
  });

  test('打印接口返回前持续持有额度，失败和正常完成都能释放', () async {
    final printer = _Print()..release = Completer<void>();
    final controller = CloudPrintController(printer);
    addTearDown(controller.dispose);
    final file = _File('report.pdf');
    await controller.addPickedFiles([file]);
    final request = controller.submitSelectedUploads();
    await printer.first.future;
    expect(UploadBufferLease.tryAcquire(kCloudPrintMaxBytes), isNull);
    final small = UploadBufferLease.tryAcquire(1024)!;
    small.release();
    small.release();
    printer.release!.complete();
    await request;
    final broken = _File('broken.pdf')..denied = true;
    await controller.addPickedFiles([broken]);
    await controller.submitSelectedUploads();
    expect(controller.uploadRecords.single.state, 'notSubmitted');
    UploadBufferLease.tryAcquire(kCloudPrintMaxBytes)!.release();
  });

  test('云打印删除超时，旧队列不能解除重开页面后的保护', () async {
    final gateway = _Print();
    final snapshot = await gateway.loadCloudPrintJobs();
    final first = CloudPrintController(gateway);
    final job = snapshot.jobs.first;
    gateway.pendingJobs = Completer<CloudPrintJobsRead>();
    final old = first.loadJobs();
    await first.deleteJob(job);
    gateway.pendingJobs!.complete(snapshot);
    await old;
    expect(first.isDeleteUncertain(job.id), isTrue);
    first.dispose();
    final next = CloudPrintController(gateway);
    addTearDown(next.dispose);
    await next.deleteJob(job);
    expect(gateway.deleteCount, 1);
    gateway.pendingJobs = null;
    await next.loadJobs();
    expect(next.isDeleteUncertain(job.id), isFalse);
    expect(gateway.deleteCount, 1);
  });
  test('本地多块文件的字节顺序完整，确认后删除文件则停止读取', () async {
    final temp = await Directory.systemTemp.createTemp('ginkgo-upload-');
    addTearDown(() async => temp.delete(recursive: true));
    final file = File('${temp.path}${Platform.pathSeparator}synthetic.pdf');
    final data = Uint8List.fromList(
      List.generate(256 * 1024 + 3, (i) => i % 251),
    );
    await file.writeAsBytes(data);
    final picked = XFile(file.path);
    final metadata = await inspectBhpanUpload(picked);
    final result = await readBhpanLocalUpload(picked, selection: metadata);
    expect(result.bytes, orderedEquals(data));
    await file.delete();
    final missing = await readBhpanLocalUpload(picked, selection: metadata);
    expect(missing.bytes, isNull);
    expect(missing.error, isNotEmpty);
  });
  test('选文件只读取元数据，首个文件提交完成前不加载下一个文件', () async {
    final gateway = _Print()..release = Completer<void>();
    final c = CloudPrintController(gateway);
    addTearDown(c.dispose);
    final files = [_File('a.pdf'), _File('b.pdf')];
    await c.addPickedFiles(files);
    expect(files.map((f) => f.reads), [0, 0]);
    final sending = c.submitSelectedUploads();
    await gateway.first.future.timeout(const Duration(seconds: 2));
    expect(files.map((f) => f.reads), [1, 0]);
    gateway.release!.complete();
    await sending;
    expect(gateway.sent, ['a.pdf', 'b.pdf']);
    expect(c.selectedFiles, isEmpty);
  });
  test('大小变化、权限撤销均属于未发出，其他文件可独立完成', () async {
    final gateway = _Print();
    final c = CloudPrintController(gateway);
    addTearDown(c.dispose);
    final changed = _File('a.pdf');
    final denied = _File('b.pdf');
    await c.addPickedFiles([changed, denied, _File('c.pdf')]);
    changed.declared = changed.actual = 4;
    denied.denied = true;
    await c.submitSelectedUploads();
    expect(gateway.sent, ['c.pdf']);
    expect(c.uploadRecords.map((r) => r.state), [
      'notSubmitted',
      'notSubmitted',
      'accepted',
    ]);
  });
  test('读文件途中关闭页面，禁止继续提交', () async {
    final gateway = _Print();
    final c = CloudPrintController(gateway);
    final file = _File('one.pdf')..release = Completer<void>();
    await c.addPickedFiles([file]);
    final sending = c.submitSelectedUploads();
    await file.started.future.timeout(const Duration(seconds: 2));
    c.dispose();
    file.release!.complete();
    await sending;
    expect(gateway.sent, isEmpty);
  });
  test('文件大小不变但修改时间变化时仍需重新选择', () async {
    final gateway = _Print();
    final c = CloudPrintController(gateway);
    addTearDown(c.dispose);
    final file = _File('folder${Platform.pathSeparator}one.pdf');
    await c.addPickedFiles([file]);
    file.modified = DateTime.utc(2026, 12);
    await c.submitSelectedUploads();
    expect(file.reads, 0);
    expect(gateway.sent, isEmpty);
    expect(c.uploadRecords.single.state, 'notSubmitted');
  });
  test('云盘文件排队期间变化，不再沿用批次确认', () async {
    final file = _File('folder${Platform.pathSeparator}second.pdf');
    final selection = await inspectBhpanUpload(file);
    file.declared = file.actual = 6;
    final result = await readBhpanLocalUpload(file, selection: selection);
    expect(file.reads, 0);
    expect(result.bytes, isNull);
    expect(result.error, isNotEmpty);
  });
  test('云盘文件在读取时增大应拒绝上传，不能传入截断内容', () async {
    final f = _File('changed.pdf')..actual = 4;
    final result = await readBhpanLocalUpload(f);
    expect(result.bytes, isNull);
    expect(result.error, isNotEmpty);
  });
}
