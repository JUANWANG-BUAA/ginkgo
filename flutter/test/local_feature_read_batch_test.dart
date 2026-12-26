@Tags(['unit'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';

final class _Disk extends IOOverrides {
  int reads = 0;
  int probes = 0;
  bool fail = false;

  @override
  File createFile(String path) {
    final file = super.createFile(path);
    return path.endsWith('.json') && path.contains('ginkgo_local')
        ? _ObservedFile(file, this)
        : file;
  }
}

final class _ObservedFile extends Fake implements File {
  _ObservedFile(this.file, this.disk);
  final File file;
  final _Disk disk;

  @override
  Future<bool> exists() {
    disk.probes++;
    return file.exists();
  }

  @override
  Future<FileStat> stat() {
    disk.probes++;
    return file.stat();
  }

  @override
  Future<String> readAsString({Encoding encoding = utf8}) {
    disk.reads++;
    if (disk.fail) throw const FileSystemException('synthetic read failure');
    return file.readAsString(encoding: encoding);
  }
}

void main() {
  const user = 'sy2501001';
  const key = 'custom_courses_v1';
  late Directory root;
  late LocalFeatureFileStore store;
  late LocalFeatureFileStore peer;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('feature-batch-');
    store = LocalFeatureFileStore(storageRoot: root.path);
    peer = LocalFeatureFileStore(storageRoot: root.path);
    await store.write(user, key, 'before');
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'same file shares only the overlapping read and its metadata probe',
    () async {
      final disk = _Disk();
      await IOOverrides.runWithIOOverrides(() async {
        final burst = await Future.wait([
          for (var i = 0; i < 8; i++) (i.isOdd ? store : peer).read(user, key),
        ]);
        expect(burst, everyElement('before'));
        expect((disk.reads, disk.probes), (1, 1));
        expect(await peer.read(user, key), 'before');
        expect((disk.reads, disk.probes), (2, 2));
      }, disk);
    },
  );

  test(
    'write and delete split overlapping reads across instances in order',
    () async {
      final before = [store.read(user, key), peer.read(user, key)];
      final write = peer.write(user, key, 'after');
      final after = [store.read(user, key), peer.read(user, key)];
      final clear = store.delete(user, key);
      final empty = [store.read(user, key), peer.read(user, key)];
      expect(await Future.wait(before), ['before', 'before']);
      await write;
      expect(await Future.wait(after), ['after', 'after']);
      await clear;
      expect(await Future.wait(empty), [null, null]);
      expect(LocalFeatureFileStore.activeQueueCount, 0);
    },
  );

  test('a failed shared read releases the slot for the next attempt', () async {
    final disk = _Disk()..fail = true;
    await IOOverrides.runWithIOOverrides(() async {
      await Future.wait([
        for (final source in [store, peer])
          expectLater(
            source.read(user, key),
            throwsA(isA<FileSystemException>()),
          ),
      ]);
      expect(disk.reads, 1);
      disk.fail = false;
      expect(await peer.read(user, key), 'before');
      expect(disk.reads, 2);
    }, disk);
    expect(LocalFeatureFileStore.activeQueueCount, 0);
  });

  test(
    'identical names in other accounts and roots cannot join a read',
    () async {
      final separate = LocalFeatureFileStore(
        storageRoot: '${root.path}${Platform.pathSeparator}other',
      );
      await separate.write(user, key, 'other root');
      await peer.write('sy2501002', key, 'other account');
      await peer.write(user, 'another', 'other key');
      expect(
        await Future.wait([
          store.read(user, key),
          separate.read(user, key),
          peer.read('sy2501002', key),
          peer.read(user, 'another'),
          store.read('', key),
        ]),
        ['before', 'other root', 'other account', 'other key', null],
      );
    },
  );
}
