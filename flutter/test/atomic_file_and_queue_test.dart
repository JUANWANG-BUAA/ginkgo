import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/native_learning.dart';
import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/src/rust/api/live/learning.dart' as live;

class _TestSafeNotifier extends SafeChangeNotifier {
  int value = 0;

  void bump() {
    value++;
    notifyListeners();
  }
}

void main() {
  group('SafeChangeNotifier', () {
    test('tracks disposal and ignores late notifyListeners without throwing', () {
      final notifier = _TestSafeNotifier();
      var notifications = 0;
      notifier.addListener(() => notifications++);

      expect(notifier.isDisposed, isFalse);
      notifier.bump();
      expect(notifications, 1);

      notifier.dispose();
      expect(notifier.isDisposed, isTrue);
      expect(notifier.bump, returnsNormally);
      expect(notifications, 1);
    });
  });

  group('SerialTaskQueue & KeyedSerialTaskQueue', () {
    test('SerialTaskQueue orders work and isolates errors without poisoning', () async {
      final queue = SerialTaskQueue();
      final events = <String>[];
      final gate = Completer<void>();

      final first = queue.run(() async {
        events.add('start-1');
        await gate.future;
        events.add('end-1');
        return 1;
      });
      final second = queue.run<int>(() async {
        events.add('fail-2');
        throw StateError('boom');
      });
      final third = queue.run(() async {
        events.add('run-3');
        return 3;
      });

      await Future<void>.delayed(Duration.zero);
      expect(events, ['start-1']);

      gate.complete();
      expect(await first, 1);
      await expectLater(second, throwsA(isA<StateError>()));
      expect(await third, 3);
      expect(events, ['start-1', 'end-1', 'fail-2', 'run-3']);
    });

    test('KeyedSerialTaskQueue runs distinct keys concurrently and evicts drained keys', () async {
      final queue = KeyedSerialTaskQueue();
      final gateA = Completer<void>();
      final events = <String>[];

      final a1 = queue.run('acct-a', () async {
        events.add('a1-start');
        await gateA.future;
        events.add('a1-end');
      });
      final a2 = queue.run('acct-a', () async {
        events.add('a2');
        throw StateError('isolated');
      });
      final b1 = queue.run('acct-b', () async {
        events.add('b1');
      });

      await b1;
      expect(events, contains('b1'));
      expect(events, isNot(contains('a2')));
      expect(queue.activeKeyCount, 1);

      gateA.complete();
      await a1;
      await expectLater(a2, throwsA(isA<StateError>()));
      expect(queue.activeKeyCount, 0);
    });
  });

  group('writeFileAtomically & LocalFeatureFileStore', () {
    test('replaces file atomically without leaving temporary files behind', () async {
      final dir = await Directory.systemTemp.createTemp('ginkgo_atomic_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final target = File(
        '${dir.path}${Platform.pathSeparator}nested${Platform.pathSeparator}state.json',
      );
      await writeFileAtomically(target, '{"v":1}');
      expect(await target.readAsString(), '{"v":1}');

      await writeFileAtomically(target, '{"v":2}');
      expect(await target.readAsString(), '{"v":2}');

      final siblings = await target.parent.list().toList();
      expect(siblings.map((e) => e.path), [target.path]);
    });

    test('isFileNotFoundError recognizes POSIX ENOENT and Windows path errors', () {
      expect(
        isFileNotFoundError(
          const FileSystemException('missing', '/tmp/none', OSError('ENOENT', 2)),
        ),
        isTrue,
      );
      expect(
        isFileNotFoundError(
          const FileSystemException('denied', '/tmp/none', OSError('EACCES', 13)),
        ),
        isFalse,
      );
    });

    test('LocalFeatureFileStore evicts per-key queue entries after completion', () async {
      final dir = await Directory.systemTemp.createTemp('ginkgo_lfs_evict_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final store = LocalFeatureFileStore(storageRoot: dir.path);
      await store.write('sy2501001', 'ns_a', '{"ok":true}');
      expect(await store.read('sy2501001', 'ns_a'), '{"ok":true}');
      await store.delete('sy2501001', 'ns_a');
      expect(LocalFeatureFileStore.activeQueueCount, 0);
    });
  });

  group('OfflineCacheStore serialization & recovery', () {
    test('serializes reads behind clearAccount so cleared snapshots never resurrect', () async {
      final dir = await Directory.systemTemp.createTemp('ginkgo_offline_ser_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final store = OfflineCacheStore(supportDirectory: () async => dir);
      await store.saveToday(
        'sy2501001',
        const TodayResponse(
          date: '2026-10-20',
          courses: [TodayCourse(name: '数值分析')],
          fetchedAt: '2026-10-20T08:00:00+08:00',
        ),
      );
      expect((await store.readToday('sy2501001'))?.date, '2026-10-20');

      final clearFuture = store.clearAccount('sy2501001');
      final readAfterClear = store.readToday('sy2501001');
      await clearFuture;
      expect(await readAfterClear, isNull);
    });

    test('recovers after a transient supportDirectory failure', () async {
      final dir = await Directory.systemTemp.createTemp('ginkgo_offline_rec_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      var calls = 0;
      final store = OfflineCacheStore(
        supportDirectory: () async {
          calls++;
          if (calls == 1) throw const FileSystemException('transient');
          return dir;
        },
      );

      expect(await store.readSessionHint(), isNull);
      await store.saveSessionHint(
        const OfflineSessionHint(account: 'sy2501001', name: '李文'),
      );
      expect((await store.readSessionHint())?.account, 'sy2501001');
    });
  });

  group('formatCnyMinor', () {
    test('formats positive, negative, zero, null, masked, and compact amounts', () {
      expect(formatCnyMinor(12345), '¥ 123.45');
      expect(formatCnyMinor(-50), '-¥ 0.50');
      expect(formatCnyMinor(0), '¥ 0.00');
      expect(formatCnyMinor(null), '--');
      expect(formatCnyMinor(null, empty: ''), '');
      expect(formatCnyMinor(12345, visible: false), '¥ ••••');
      expect(formatCnyMinor(12345, spaced: false), '¥123.45');
      expect(formatCnyMinor(-705, spaced: false), '-¥7.05');
      expect(formatCnyMinor(12345, visible: false, spaced: false), '¥••••');
      expect(formatCnyMinor(123456, spaced: false, grouped: true), '¥1,234.56');
      expect(formatCnyCompact(320000), '¥3,200.00');
      expect(formatCnyCompact(320000, visible: false), '¥••••');
    });
  });

  group('NativeLearning defensive guards', () {
    test('unbound NativeMirrorService returns sessionExpired instead of throwing null check', () async {
      const unbound = NativeMirrorService();
      final courses = await unbound.learningCourses();
      expect(courses.failure, FailureCode.sessionExpired);
      expect(courses.stale, isTrue);
      expect(courses.data, isEmpty);

      final columns = await unbound.learningColumns('c-1');
      expect(columns.failure, FailureCode.sessionExpired);
      expect(columns.data, isEmpty);

      await expectLater(
        unbound.courseAnnouncementDetail('c-1', 'a-1'),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        unbound.learningCapabilities('c-1'),
        throwsA(isA<StateError>()),
      );
    });

    test('decode helpers throw StateError when native response lacks data', () {
      expect(
        () => decodeAnnouncementDetail(
          const live.CourseAnnouncementDetailResponse(
            failure: FailureCode.moduleAuthRequired,
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => decodeLearningCapabilities(
          const live.LearningCapabilitiesResponse(
            failure: FailureCode.serviceUnavailable,
          ),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('ServiceCapabilities memoization & equality', () {
    test('resolve returns identical instance for same service and compares equal by value', () {
      final service = NativeMirrorService(expectedAccount: 'sy2501001');
      final first = ServiceCapabilities.resolve(service);
      final second = ServiceCapabilities.resolve(service);
      expect(identical(first, second), isTrue);
      expect(ServiceCapabilities.of(service), equals(first));
    });
  });
}
