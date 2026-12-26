@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';

const _account = 'sy2501001';
const _today = TodayResponse(
  date: '2026-12-22',
  courses: [TodayCourse(name: '合成课程')],
  fetchedAt: '2026-12-22T01:00:00Z',
);
const _tomorrow = TodayResponse(date: '2026-12-23', courses: []);
const _work = HomeworkResponse(termName: '合成学期', termCode: 'A', items: []);
ScheduleResponse _week(String term, int week) => ScheduleResponse(
  termId: term,
  weekNumber: week,
  terms: const [],
  weeks: const [],
  courses: [
    ScheduleCourse(
      id: 'c',
      name: '合成课程',
      day: 1,
      startSection: 1,
      endSection: 2,
    ),
  ],
  exams: const [],
);

final class _Unavailable extends IOOverrides {
  @override
  File createFile(String path) {
    if (path.contains('acct-') && path.endsWith('.json')) {
      return _UnreadableFile(super.createFile(path));
    }
    return super.createFile(path);
  }
}

final class _UnreadableFile extends Fake implements File {
  _UnreadableFile(this.file);
  final File file;
  @override
  Future<bool> exists() => file.exists();
  @override
  Future<String> readAsString({Encoding encoding = utf8}) async =>
      throw const FileSystemException(
        'synthetic unavailable',
        '',
        OSError('EIO', 5),
      );
}

void main() {
  late Directory dir;
  OfflineCacheStore open() =>
      OfflineCacheStore(supportDirectory: () async => dir);
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('offline-snapshot-');
    final first = open();
    await Future.wait([
      first.saveToday(_account, _today),
      first.saveSchedule(_account, _week('A', 5)),
      first.saveHomework(_account, _work),
    ]);
  });
  tearDown(() => dir.delete(recursive: true));

  test('switching accounts releases the old decoded root without deleting the file', () async {
    final cache = open();
    expect((await cache.readToday(_account))?.date, _today.date);
    await cache.saveToday('sy2501002', _tomorrow);
    final other = open();
    expect((await other.readToday(_account))?.date, _today.date);
    await other.saveToday(_account, _tomorrow);
    expect((await cache.readToday(_account))?.date, _tomorrow.date);
    expect((await cache.readSchedule(_account))?.weekNumber, 5);
    expect(await cache.readSchedule('sy2501002'), isNull);
  });

  test(
    'transient read failure cannot erase another section on the next save',
    () async {
      final cache = open();
      await IOOverrides.runWithIOOverrides(() async {
        expect(await cache.readToday(_account), isNull);
      }, _Unavailable());
      await cache.saveToday(_account, _tomorrow);
      final fresh = open();
      expect((await fresh.readToday(_account))?.date, _tomorrow.date);
      expect((await fresh.readSchedule(_account))?.weekNumber, 5);
      expect((await fresh.readHomework(_account))?.termCode, 'A');
    },
  );

  test(
    'unreadable snapshots are preserved until repaired or explicitly cleared',
    () async {
      final file = dir.listSync(recursive: true).whereType<File>().single;
      final backup = await file.readAsString();
      const interrupted = '{"v":1,"scheduleWeeks":';
      await file.writeAsString(interrupted);
      final cache = open();
      expect(await cache.readToday(_account), isNull);
      await cache.saveToday(_account, _tomorrow);
      expect(await file.readAsString(), interrupted);
      await file.writeAsString(backup);
      expect((await cache.readToday(_account))?.date, _today.date);
      await cache.clearAccount(_account);
      await cache.saveToday(_account, _tomorrow);
      expect((await open().readToday(_account))?.date, _tomorrow.date);
    },
  );

  test(
    'interleaved reads share only immutable projections within one batch',
    () async {
      final cache = open();
      final results = await Future.wait([
        for (var i = 0; i < 8; i++) ...[
          cache.readToday(_account),
          cache.readSchedule(_account),
          cache.readHomework(_account),
        ],
      ]);
      final today = results[0]! as TodayResponse;
      final schedule = results[1]! as ScheduleResponse;
      final homework = results[2]! as HomeworkResponse;
      for (var i = 0; i < results.length; i += 3) {
        expect(results[i], same(today));
        expect(results[i + 1], same(schedule));
        expect(results[i + 2], same(homework));
      }
      expect(today.courses.clear, throwsUnsupportedError);
      expect(schedule.courses.clear, throwsUnsupportedError);
      expect(schedule.exams.clear, throwsUnsupportedError);
      expect(schedule.terms.clear, throwsUnsupportedError);
      expect(schedule.weeks.clear, throwsUnsupportedError);
      expect(homework.items.clear, throwsUnsupportedError);
      expect(await cache.readSchedule(_account), isNot(same(schedule)));
    },
  );

  test(
    'account, term, week and attached failure cannot alias concurrent results',
    () async {
      final cache = open();
      await cache.saveSchedule(
        _account,
        _week('B', 5),
        requestedTermId: 'B',
        requestedWeek: 5,
      );
      await cache.saveSchedule(
        _account,
        _week('A', 6),
        requestedTermId: 'A',
        requestedWeek: 6,
      );
      final results = await Future.wait([
        cache.readSchedule(_account),
        cache.readSchedule(_account, termId: 'B', week: 5),
        cache.readSchedule(_account, termId: 'A', week: 6),
        cache.readSchedule(
          _account,
          attachFailure: FailureCode.networkUnreachable,
        ),
        cache.readSchedule('sy2501002'),
      ]);
      expect(results.map((v) => v?.termId), ['A', 'B', 'A', 'A', null]);
      expect(results.map((v) => v?.weekNumber), [5, 5, 6, 5, null]);
      expect(results.map((v) => v?.failure), [
        null,
        null,
        null,
        FailureCode.networkUnreachable,
        null,
      ]);
      final fresh = cache.readToday(_account);
      final stale = cache.readToday(
        _account,
        attachFailure: FailureCode.serviceUnavailable,
      );
      expect((await fresh)?.failure, isNull);
      expect((await stale)?.failure, FailureCode.serviceUnavailable);
      expect((await stale)?.fetchedAt, _today.fetchedAt);
    },
  );

  test(
    'pending save, memory release and account clear split reads in order',
    () async {
      final cache = open();
      final before = cache.readToday(_account);
      final save = cache.saveToday(_account, _tomorrow);
      final after = cache.readToday(_account);
      final release = cache.releaseCachedData();
      final reloaded = cache.readToday(_account);
      final clear = cache.clearAccount(_account);
      final deleted = cache.readToday(_account);
      await Future.wait([save, release, clear]);
      expect((await before)?.date, _today.date);
      expect((await after)?.date, _tomorrow.date);
      expect((await reloaded)?.date, _tomorrow.date);
      expect(await reloaded, isNot(same(await after)));
      expect(await deleted, isNull);
    },
  );
}
