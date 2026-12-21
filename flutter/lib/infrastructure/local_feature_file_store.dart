import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';

import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';

/// File-backed [LocalFeatureStore] using atomic temp-file replacement and
/// serialized per-key queues under `<applicationSupport>/ginkgo_local/`.
class LocalFeatureFileStore implements LocalFeatureStore {
  LocalFeatureFileStore({this.storageRoot});

  static final LocalFeatureFileStore shared = LocalFeatureFileStore();

  final String? storageRoot;
  static final _queues = KeyedSerialTaskQueue();

  @visibleForTesting
  static int get activeQueueCount => _queues.activeKeyCount;

  Future<T> _serialize<T>(String queueKey, Future<T> Function() action) =>
      _queues.run(queueKey, action);

  String _safeNamespace(String namespace) {
    final cleaned = namespace.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    if (cleaned.isEmpty) {
      throw ArgumentError.value(namespace, 'namespace', 'invalid namespace');
    }
    return cleaned;
  }

  Future<File> _resolveFile(String account, String namespace) async {
    final root = storageRoot != null
        ? Directory(storageRoot!)
        : await getApplicationSupportDirectory();
    final dir = Directory('${root.path}${Platform.pathSeparator}ginkgo_local');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final digest = sha1.convert(utf8.encode(account)).toString();
    final name = '${_safeNamespace(namespace)}-$digest.json';
    return File('${dir.path}${Platform.pathSeparator}$name');
  }

  String _queueKey(String account, String namespace) =>
      '${storageRoot ?? "<support>"}::${_safeNamespace(namespace)}::$account';

  @override
  Future<String?> read(String account, String namespace) {
    if (account.trim().isEmpty) return Future<String?>.value(null);
    return _serialize(_queueKey(account, namespace), () async {
      final file = await _resolveFile(account, namespace);
      if (!await file.exists()) return null;
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) return null;
      return file.readAsString();
    });
  }

  @override
  Future<void> write(String account, String namespace, String content) {
    if (account.trim().isEmpty) return Future<void>.value();
    return _serialize(_queueKey(account, namespace), () async {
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
    return _serialize(_queueKey(account, namespace), () async {
      final file = await _resolveFile(account, namespace);
      if (await file.exists()) {
        await file.delete();
      }
    });
  }
}
