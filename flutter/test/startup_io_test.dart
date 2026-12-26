@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/infrastructure/display_preferences_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/infrastructure/task_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('ginkgo-support-');
  });
  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await root.delete(recursive: true);
  });

  test(
    'startup stores share only an overlapping platform directory request',
    () async {
      final pending = Completer<String>();
      var calls = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getApplicationSupportDirectory');
        calls++;
        return pending.future;
      });
      final prefs = DisplayPreferencesFileStore();
      final hint = OfflineCacheStore().readSessionHint();
      final first = prefs.read();
      await Future<void>.delayed(Duration.zero);
      pending.complete(root.path);
      expect(await first, isNull);
      expect(await hint, isNull);
      expect(calls, 1);
      await prefs.read();
      expect(calls, 2);
    },
  );

  test('transient support path failure does not poison later reads or injected stores', () async {
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (_) async {
      if (++calls == 1) throw PlatformException(code: 'busy');
      return root.path;
    });
    final prefs = DisplayPreferencesFileStore();
    final custom = DisplayPreferencesFileStore(
      supportDirectory: () async => root,
    );
    final failed = expectLater(prefs.read(), throwsA(isA<PlatformException>()));
    final task = expectLater(
      localTasksStorageRoot(),
      throwsA(isA<PlatformException>()),
    );
    expect(await custom.read(), isNull);
    await Future.wait([failed, task]);
    expect(calls, 1);
    expect(await localTasksStorageRoot(), '${root.path}/tasks');
    expect(calls, 2);
  });

  test('empty feature reads and deletes leave no directory behind', () async {
    final store = LocalFeatureFileStore(storageRoot: root.path);
    expect(await store.read('sy2501001', 'settings'), isNull);
    await store.delete('sy2501001', 'settings');
    expect(await root.list().isEmpty, isTrue);
    await store.write('sy2501001', 'settings', 'ok');
    expect(await store.read('sy2501001', 'settings'), 'ok');
  });
}
