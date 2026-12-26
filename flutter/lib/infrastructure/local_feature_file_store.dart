import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';
import 'package:ginkgo_mirror/infrastructure/support_directory.dart';

/// File-backed [LocalFeatureStore] using atomic temp-file replacement and
/// serialized per-key queues under `<applicationSupport>/ginkgo_local/`.
class LocalFeatureFileStore implements LocalFeatureStore {
  LocalFeatureFileStore({this.storageRoot});

  static final LocalFeatureFileStore shared = LocalFeatureFileStore();

  final String? storageRoot;
  static final _queues = KeyedSerialTaskQueue();
  static final _reads = <String, Future<String?>>{};
  static final _unsafeNamespace = RegExp(r'[^a-zA-Z0-9_-]');

  @visibleForTesting
  static int get activeQueueCount => _queues.activeKeyCount;

  Future<void> _mutate(String key, Future<void> Function() action) {
    // Break the read group when the mutation is enqueued, even if it has to
    // wait behind earlier work. Keep the original per-file commit order.
    _reads.remove(key);
    return _queues.run(key, action);
  }

  String _safeNamespace(String namespace) {
    final cleaned = namespace.replaceAll(_unsafeNamespace, '_');
    if (cleaned.isEmpty) {
      throw ArgumentError.value(namespace, 'namespace', 'invalid namespace');
    }
    return cleaned;
  }

  Future<File> _resolveFile(String account, String namespace) async {
    final root = storageRoot != null
        ? Directory(storageRoot!)
        : await resolveSupportDirectory();
    final dir = Directory('${root.path}${Platform.pathSeparator}ginkgo_local');
    // Only the atomic writer needs to create the parent directory.
    final digest = sha1.convert(utf8.encode(account)).toString();
    final name = '${_safeNamespace(namespace)}-$digest.json';
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  // Distinct roots and accounts must stay distinct even if a path contains
  // the old "::" delimiter. The namespace follows the on-disk normalization.
  String _queueKey(String account, String namespace) =>
      jsonEncode([storageRoot, _safeNamespace(namespace), account]);

  @override
  Future<String?> read(String account, String namespace) {
    if (account.trim().isEmpty) return Future<String?>.value(null);
    final key = _queueKey(account, namespace);
    final pending = _reads[key];
    if (pending != null) return pending;
    late final Future<String?> result;
    result = _queues
        .run<String?>(key, () async {
          final file = await _resolveFile(account, namespace);
          final stat = await file.stat();
          if (stat.type != FileSystemEntityType.file) return null;
          return file.readAsString();
        })
        .whenComplete(() {
          // A later read may already be waiting behind a write or deletion.
          if (identical(_reads[key], result)) _reads.remove(key);
        });
    return _reads[key] = result;
  }

  @override
  Future<void> write(String account, String namespace, String content) {
    if (account.trim().isEmpty) return Future<void>.value();
    return _mutate(_queueKey(account, namespace), () async {
      final file = await _resolveFile(account, namespace);
      await writeFileAtomically(file, content);
    });
  }

  /// Queue both deletions independently, behind any in-progress writes.
  Future<void> clearGradeIndicators(String account) async {
    await Future.wait([
      delete(account, kGradeBaselineNamespace),
      delete(account, kGradeNoticeNamespace),
    ]);
  }

  @override
  Future<void> delete(String account, String namespace) {
    if (account.trim().isEmpty) return Future<void>.value();
    return _mutate(_queueKey(account, namespace), () async {
      final file = await _resolveFile(account, namespace);
      if (await file.exists()) {
        await file.delete();
      }
    });
  }
}
