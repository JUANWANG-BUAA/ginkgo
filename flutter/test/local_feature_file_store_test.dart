import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';

void main() {
  test('LocalFeatureFileStore isolates accounts, serializes writes, and deletes cleanly', () async {
    final tmp = await Directory.systemTemp.createTemp('ginkgo_feature_store_');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final store = LocalFeatureFileStore(storageRoot: tmp.path);
    expect(await store.read('sy2501001', 'bykc_filters_v1'), isNull);

    // Concurrent writes to the same account+namespace serialize cleanly.
    await Future.wait([
      store.write('sy2501001', 'bykc_filters_v1', '{"seq":1}'),
      store.write('sy2501001', 'bykc_filters_v1', '{"seq":2}'),
      store.write('sy2501001', 'bykc_filters_v1', '{"seq":3}'),
    ]);
    await store.write('sy2501002', 'bykc_filters_v1', '{"seq":99}');

    expect(await store.read('sy2501001', 'bykc_filters_v1'), '{"seq":3}');
    expect(await store.read('sy2501002', 'bykc_filters_v1'), '{"seq":99}');

    await store.delete('sy2501001', 'bykc_filters_v1');
    expect(await store.read('sy2501001', 'bykc_filters_v1'), isNull);
    expect(await store.read('sy2501002', 'bykc_filters_v1'), '{"seq":99}');

    // Ensure no leftover temporary files remain.
    final localDir = Directory('${tmp.path}${Platform.pathSeparator}ginkgo_local');
    final files = await localDir.list().toList();
    expect(files.where((f) => f.path.contains('.tmp.')), isEmpty);
  });
}
