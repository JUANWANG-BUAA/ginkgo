// Run explicitly with flutter test benchmark/local_feature_io_test.dart.
// No pass/fail time budget. Validate the snapshots inside each timed batch.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';

void main() {
  test('local feature store real filesystem, synthetic', () async {
    const user = 'sy2501001';
    final dir = await Directory.systemTemp.createTemp('synthetic_store_');
    addTearDown(() => dir.delete(recursive: true));
    final store = LocalFeatureFileStore(storageRoot: dir.path);
    final other = LocalFeatureFileStore(storageRoot: dir.path);
    final raw = jsonEncode({'v': 'a' * 4088});
    expect(utf8.encode(raw).length, 4096);
    for (int i = 0; i < 4; ++i) {
      await store.write(user, 'data_$i', raw);
    }
    Future<void> read(String key) async {
      final result = await store.read(user, key);
      if (key == 'absent' ? result != null : result != raw) {
        throw StateError('bad read');
      }
    }

    Future<void> burst(int count) async {
      final result = await Future.wait([
        for (int i = 0; i < count; i++)
          (i.isOdd ? other : store).read(user, 'data_0'),
      ]);
      if (result.any((v) => v != raw)) {
        throw StateError('bad burst');
      }
    }

    Future<void> distinct() async {
      await Future.wait([for (int i = 0; i < 4; i++) read('data_$i')]);
    }

    int cycle = 0;
    String previous = raw;
    Future<void> barrier() async {
      final next = jsonEncode({'v': 'b' * 4080 + '-${cycle++}'});
      final reads0 = [for (var i = 0; i < 4; i++) store.read(user, 'data_0')];
      final write = other.write(user, 'data_0', next);
      final reads1 = [for (var i = 0; i < 4; i++) store.read(user, 'data_0')];
      final results0 = await Future.wait(reads0);
      await write;
      final results1 = await Future.wait(reads1);
      if (results0.any((v) => v != previous) ||
          results1.any((v) => v != next)) {
        throw StateError('barrier');
      }
      previous = next;
    }

    Future<void> measure(String label, Future<void> Function() run) async {
      for (int n = 0; n < 30; n++) {
        await run();
      }
      final samples = <int>[];
      for (int n = 0; n < 160; n++) {
        final timer = Stopwatch()..start();
        await run();
        timer.stop();
        samples.add(timer.elapsedMicroseconds);
      }
      samples.sort();
      stdout.writeln(
        'BENCH $label us median=${samples[79]} p95=${samples[151]} mean=${(samples.reduce((x, y) => x + y) / 160).round()}',
      );
    }

    await measure('one', () => read('data_0'));
    await measure('miss', () => read('absent'));
    await measure('same_2', () => burst(2));
    await measure('same_8', () => burst(8));
    await measure('different_4', distinct);
    await measure('four_write_four', barrier);
  });
}
