@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/delete_journal.dart';
import 'package:ginkgo_mirror/application/pending_deletes.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';
import 'package:ginkgo_mirror/infrastructure/demo_cloud_print.dart';
import 'package:ginkgo_mirror/infrastructure/file_delete_journal.dart';
import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';

const _owner = 'sy2501001';
const _id = 'gns://synthetic/private/lesson.pdf';
const _unknown = MutationResponse(state: 'uncertain', message: '合成超时');
const _accepted = MutationResponse(state: 'accepted', message: '已确认');
bool _active() => true;

class _Fake with DemoCloudPrint, DemoBhpan implements DeleteJournalSource {
  _Fake(this.root, this.account);
  final Directory root;
  final String account;
  int sends = 0;
  bool offline = false;
  @override
  FileDeleteJournal deleteJournal(DeleteModule module) => FileDeleteJournal(
    account: account,
    module: module,
    supportDirectory: () async => root,
  );
  @override
  Future<CloudPrintJobsRead> loadCloudPrintJobs() {
    if (offline) throw const SocketException('合成断网');
    return super.loadCloudPrintJobs();
  }

  @override
  Future<MutationResponse> deleteCloudPrintJob(String jobId) async {
    sends++;
    return _unknown;
  }

  @override
  Future<MutationResponse> deleteBhpanItem(
    String itemId, {
    required BhpanItemKind kind,
  }) async {
    sends++;
    return _unknown;
  }
}

void main() {
  late Directory dir;
  late FileDeleteJournal journal;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ginkgo-delete-test-');
    journal = _Fake(dir, _owner).deleteJournal(DeleteModule.bhpan);
  });
  tearDown(() async => dir.delete(recursive: true));

  test('正式账号服务为两种删除提供独立的保护目录', () {
    const live = NativeMirrorService(expectedAccount: _owner);
    final drive = live.deleteJournal(DeleteModule.bhpan)!;
    expect(drive.scope, journal.scope);
    expect(
      live.deleteJournal(DeleteModule.cloudPrint)!.scope,
      isNot(drive.scope),
    );
    expect(
      const NativeMirrorService().deleteJournal(DeleteModule.bhpan),
      isNull,
    );
  });

  test('写前已占位，进程重建后禁止再次提交，磁盘不含原始账号、路径或文件内容', () async {
    final first = PendingDeletes(journal);
    final arrived = Completer<void>();
    final finish = Completer<MutationResponse>();
    final request = first.submit(_id, () {
      arrived.complete();
      return finish.future;
    }, isCurrent: _active);
    await arrived.future;
    final markers = await dir
        .list(recursive: true)
        .where((e) => e is File)
        .toList();
    expect(markers, hasLength(1));
    expect(markers.single.path, isNot(contains(_owner)));
    expect(markers.single.path, isNot(contains('lesson')));
    expect(await (markers.single as File).length(), 0);
    final second = PendingDeletes(
      _Fake(dir, _owner).deleteJournal(DeleteModule.bhpan),
    );
    var sends = 0;
    final duplicate = await second.submit(_id, () async {
      sends++;
      return _accepted;
    }, isCurrent: _active);
    expect(duplicate.state, 'notSubmitted');
    expect(sends, 0);
    finish.complete(_unknown);
    await request;
    expect(await journal.recover(), {journal.keyFor(_id)});
  });

  test('进程恢复后的首次列表、旧响应和过期页面不能解锁，后续核实才可操作', () async {
    final key = journal.keyFor(_id);
    expect(await journal.reserve(key), isTrue);
    expect(await journal.reserve(key), isFalse);
    final next = PendingDeletes(journal);
    final old = next.revision;
    await next.confirmVisible([_id], startedAt: old, isCurrent: _active);
    expect(next.blocked(_id), isTrue);
    await next.confirmVisible([_id], startedAt: old, isCurrent: _active);
    await next.confirmVisible(
      [_id],
      startedAt: next.revision,
      isCurrent: () => false,
    );
    await next.confirmVisible([], startedAt: next.revision, isCurrent: _active);
    expect(await journal.recover(), {key});
    await next.confirmVisible(
      [_id],
      startedAt: next.revision,
      isCurrent: _active,
    );
    expect(next.blocked(_id), isFalse);
    expect(await journal.recover(), isEmpty);
  });

  test('云打印冷启动后断网、恢复、切换账号及重新绑定均不自动重发', () async {
    final a = _Fake(dir, _owner);
    final job = (await a.loadCloudPrintJobs()).jobs.first;
    final print = a.deleteJournal(DeleteModule.cloudPrint);
    await print.reserve(print.keyFor(job.id));
    final first = CloudPrintController(a);
    addTearDown(first.dispose);
    await first.loadJobs();
    expect(first.isDeleteUncertain(job.id), isTrue);
    a.offline = true;
    await first.loadJobs(force: true);
    expect(first.isDeleteUncertain(job.id), isTrue);
    final b = _Fake(dir, 'sy2501002');
    final other = CloudPrintController(b);
    addTearDown(other.dispose);
    await other.loadJobs();
    expect(other.isDeleteUncertain(job.id), isFalse);
    await other.deleteJob(job);
    expect(b.sends, 1);
    final rebound = _Fake(dir, _owner);
    final next = CloudPrintController(rebound);
    addTearDown(next.dispose);
    await next.deleteJob(job);
    expect(rebound.sends, 0);
    await next.loadJobs(force: true);
    expect(next.isDeleteUncertain(job.id), isFalse);
    expect(other.isDeleteUncertain(job.id), isTrue);
    expect(rebound.sends + a.sends, 0);
    await next.deleteJob(job);
    expect(rebound.sends, 1);
  });

  test('云盘恢复后必须核对同一目录条目；清理保护不能影响其他模块', () async {
    final a = _Fake(dir, _owner);
    const id = 'gns://demo-personal/guide';
    final print = a.deleteJournal(DeleteModule.cloudPrint);
    await print.reserve(print.keyFor(id));
    await journal.reserve(journal.keyFor(id));
    final drive = BhpanController(a);
    addTearDown(drive.dispose);
    await drive.initialize();
    final item = drive.visibleItems.firstWhere((i) => i.id == id);
    expect(drive.deleteBlocked(id), isTrue);
    expect((await drive.deleteItem(item)).state, 'notSubmitted');
    await drive.refreshCurrentDirectory();
    expect(drive.deleteBlocked(id), isFalse);
    expect(a.sends, 0);
    expect(await print.recover(), {print.keyFor(id)});
    expect(await journal.recover(), isEmpty);
  });

  test('磁盘不可写时不提交，修复后允许用户重新确认', () async {
    final obstruction = File('${dir.path}/pending-deletes-v1');
    await obstruction.writeAsString('保留');
    final guard = PendingDeletes(journal);
    var calls = 0;
    Future<MutationResponse> action() async {
      calls++;
      return _accepted;
    }

    expect(
      (await guard.submit(_id, action, isCurrent: _active)).state,
      'notSubmitted',
    );
    expect(calls, 0);
    expect(await obstruction.readAsString(), '保留');
    await obstruction.delete();
    expect(
      (await guard.submit(_id, action, isCurrent: _active)).state,
      'accepted',
    );
    expect(calls, 1);
    expect(await journal.recover(), isEmpty);
  });

  test('保存标记时页面关闭，已失效操作不提交也不残留记录', () async {
    final gate = Completer<Directory>();
    final guard = PendingDeletes(
      FileDeleteJournal(
        account: _owner,
        module: DeleteModule.bhpan,
        supportDirectory: () => gate.future,
      ),
    );
    var active = true;
    var calls = 0;
    final result = guard.submit(_id, () async {
      calls++;
      return _unknown;
    }, isCurrent: () => active);
    active = false;
    gate.complete(dir);
    expect((await result).state, 'notSubmitted');
    expect(calls, 0);
    expect(await journal.recover(), isEmpty);
  });

  test('明确拒绝可再次确认，抛出异常则保留到核实完成', () async {
    final guard = PendingDeletes(journal);
    for (final state in ['notSubmitted', 'rejected', 'accepted']) {
      final response = await guard.submit(
        _id,
        () async => MutationResponse(state: state, message: '测试'),
        isCurrent: _active,
      );
      expect(response.state, state);
      expect(await journal.recover(), isEmpty);
    }
    await expectLater(
      guard.submit(
        _id,
        () => throw TimeoutException('合成弱网'),
        isCurrent: _active,
      ),
      throwsA(isA<TimeoutException>()),
    );
    expect(await journal.recover(), {journal.keyFor(_id)});
  });
}
