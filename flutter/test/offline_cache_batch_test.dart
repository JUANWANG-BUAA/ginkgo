@Tags(['unit'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';

final class _Disk extends IOOverrides {
  int writes = 0;
  bool fail = false;

  @override
  File createFile(String path) {
    if (path.contains('acct-') && path.contains('.tmp.')) {
      writes++;
      if (fail) throw FileSystemException('synthetic failure');
    }
    return super.createFile(path);
  }
}

const _account = 'sy2501001';
const _today = TodayResponse(date: '2026-12-22', courses: []);
const _tomorrow = TodayResponse(date: '2026-12-23', courses: []);
const _schedule = ScheduleResponse(
  termId: '20261',
  weekNumber: 5,
  terms: [],
  weeks: [],
  courses: [],
  exams: [],
);
const _work = HomeworkResponse(termName: '合成', termCode: '20261', items: []);

void main() {
  late Directory root;
  late _Disk disk;
  late OfflineCacheStore cache;
  OfflineCacheStore open() =>
      OfflineCacheStore(supportDirectory: () async => root);
  setUp(() async {
    root = await Directory.systemTemp.createTemp('offline-batch-');
    disk = _Disk();
    cache = open();
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'memory pressure follows pending commits and leaves snapshots on disk',
    () async {
      final write = cache.saveToday(_account, _today);
      final release = cache.releaseCachedData();
      await Future.wait([write, release]);
      final other = open();
      expect((await other.readToday(_account))?.date, _today.date);
      await other.saveToday(_account, _tomorrow);
      expect((await cache.readToday(_account))?.date, _tomorrow.date);
      await cache.releaseCachedData();
      expect((await open().readToday(_account))?.date, _tomorrow.date);
    },
  );

  test(
    'consecutive daily saves commit once and identical saves stay clean',
    () async {
      await IOOverrides.runWithIOOverrides(() async {
        for (var i = 0; i < 2; i++) {
          await Future.wait([
            cache.saveToday(_account, _today),
            cache.saveHomework(_account, _work),
            cache.saveSchedule(_account, _schedule),
          ]);
          expect(disk.writes, 1);
          final fresh = open();
          expect((await fresh.readToday(_account))?.date, _today.date);
          expect(
            (await fresh.readHomework(_account))?.termCode,
            _work.termCode,
          );
          expect((await fresh.readSchedule(_account))?.weekNumber, 5);
          cache = fresh;
        }
      }, disk);
    },
  );

  test(
    'reads, clears and account changes split pending commits in order',
    () async {
      final first = cache.saveToday(_account, _today);
      final before = cache.readToday(_account);
      final next = cache.saveToday(_account, _tomorrow);
      final other = cache.saveToday('sy2501002', _today);
      final after = cache.readToday(_account);
      final clear = cache.clearAccount(_account);
      final last = cache.saveHomework(_account, _work);
      await Future.wait([first, next, other, clear, last]);
      expect((await before)?.date, _today.date);
      expect((await after)?.date, _tomorrow.date);
      expect(await open().readToday(_account), isNull);
      expect((await open().readHomework(_account))?.termCode, _work.termCode);
      expect((await open().readToday('sy2501002'))?.date, _today.date);
    },
  );

  test(
    'failed batch keeps previous memory and disk snapshots and can recover',
    () async {
      await cache.saveToday(_account, _today);
      disk.fail = true;
      await IOOverrides.runWithIOOverrides(() async {
        await Future.wait([
          cache.saveToday(_account, _tomorrow),
          cache.saveHomework(_account, _work),
        ]);
      }, disk);
      expect((await cache.readToday(_account))?.date, _today.date);
      expect(await open().readHomework(_account), isNull);
      await cache.saveToday(_account, _tomorrow);
      expect((await open().readToday(_account))?.date, _tomorrow.date);
    },
  );

  test(
    'one immutable homework projection per concurrent read and failure context',
    () async {
      await cache.saveHomework(_account, _work);
      final burst = await Future.wait(
        List.generate(32, (_) => cache.readHomework(_account)),
      );
      expect(burst.first, isNotNull);
      expect(burst.every((value) => identical(value, burst.first)), isTrue);
      expect(() => burst.first!.items.clear(), throwsUnsupportedError);
      final stale = cache.readHomework(
        _account,
        attachFailure: FailureCode.networkUnreachable,
      );
      final normal = cache.readHomework(_account);
      final clear = cache.clearAccount(null);
      final missing = cache.readHomework(_account);
      expect((await stale)?.failure, FailureCode.networkUnreachable);
      expect((await normal)?.failure, isNull);
      await clear;
      expect(await missing, isNull);
    },
  );
}
