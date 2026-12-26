// Run explicitly with flutter test benchmark/offline_snapshot_reads_test.dart.
// Preload the file so the timings isolate lookup and projection work.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';

void main() {
  test('synthetic local projections', () async {
    const account = 'sy2501001';
    final dir = await Directory.systemTemp.createTemp('synthetic_cache_');
    addTearDown(() => dir.delete(recursive: true));
    final store = OfflineCacheStore(supportDirectory: () async => dir);
    final today = TodayResponse(
      date: '2026-12-22',
      courses: [
        for (int i = 0; i < 5; i++) TodayCourse(name: '合成课程$i', place: '教学楼$i'),
      ],
    );
    final schedule = ScheduleResponse(
      terms: const [ScheduleTerm(id: 'A', name: '合成学期', selected: true)],
      weeks: const [],
      termId: 'A',
      weekNumber: 5,
      courses: [
        for (int i = 0; i < 36; i++)
          ScheduleCourse(
            id: 'c$i',
            name: '合成课程$i',
            day: i % 7 + 1,
            startSection: 1,
            endSection: 2,
          ),
      ],
      exams: [
        for (int i = 0; i < 6; i++)
          ScheduleExam(id: 'e$i', courseName: '合成考试$i'),
      ],
    );
    final work = HomeworkResponse(
      termName: '合成学期',
      termCode: 'A',
      items: [
        for (int i = 0; i < 128; i++)
          HomeworkItem(
            id: 'w$i',
            courseName: '合成课程$i',
            title: '合成作业$i',
            status: HomeworkStatus.pending,
          ),
      ],
    );
    await Future.wait([
      store.saveSchedule(account, schedule),
      store.saveHomework(account, work),
      store.saveToday(account, today),
    ]);
    await store.releaseCachedData();
    expect((await store.readHomework(account))?.items.length, 128);
    Future<List<Object?>> burst(int count) => Future.wait([
      for (int i = 0; i < count; i++) ...[
        store.readToday(account),
        store.readSchedule(account),
        store.readHomework(account),
      ],
    ]);
    for (final count in [1, 2, 8]) {
      final probes = await burst(count);
      expect(probes.whereType<TodayResponse>().length, count);
      expect(probes.whereType<ScheduleResponse>().length, count);
      expect(probes.whereType<HomeworkResponse>().length, count);
      final instances = (Set<Object?>.identity()..addAll(probes)).length;
      for (int n = 0; n < 60; n++) {
        await burst(count);
      }
      final samples = <int>[];
      for (int n = 0; n < 500; n++) {
        final timer = Stopwatch()..start();
        final batch = await burst(count);
        timer.stop();
        samples.add(timer.elapsedMicroseconds);
        if (batch.length != count * 3) throw StateError('wrong result');
      }
      samples.sort();
      stdout.writeln(
        'BENCH burst_$count us median=${samples[249]} p95=${samples[474]} instances=$instances',
      );
    }
  });
}
