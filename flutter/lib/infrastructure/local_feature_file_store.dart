import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'package:ginkgo_mirror/application/local_feature_store.dart';

/// File-backed [LocalFeatureStore] using atomic temp-file replacement and
/// serialized per-key queues under `<applicationSupport>/ginkgo_local/`.
class LocalFeatureFileStore implements LocalFeatureStore {
  LocalFeatureFileStore({this.storageRoot});

  static final LocalFeatureFileStore shared = LocalFeatureFileStore();

  final String? storageRoot;
  static final Map<String, Future<void>> _queues = {};

  Future<T> _serialize<T>(String queueKey, Future<T> Function() action) {
    final previous = _queues[queueKey] ?? Future<void>.value();
    final completer = Completer<T>();
    final next = previous.catchError((Object _) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    _queues[queueKey] = next.whenComplete(() {
      if (identical(_queues[queueKey], next)) _queues.remove(queueKey);
    });
    return completer.future;
  }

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
      final tmp = File(
        '${file.path}.tmp.${DateTime.now().microsecondsSinceEpoch}',
      );
      try {
        await tmp.writeAsString(content, flush: true);
        if (Platform.isWindows) {
          final backup = File('${file.path}.bak');
          final hadOriginal = await file.exists();
          if (hadOriginal) {
            if (await backup.exists()) await backup.delete();
            await file.rename(backup.path);
          }
          try {
            await tmp.rename(file.path);
          } catch (_) {
            if (hadOriginal && await backup.exists() && !await file.exists()) {
              await backup.rename(file.path);
            }
            rethrow;
          }
          if (await backup.exists()) {
            await backup.delete();
          }
        } else {
          await tmp.rename(file.path);
        }
      } catch (_) {
        if (await tmp.exists()) {
          try {
            await tmp.delete();
          } catch (_) {}
        }
        rethrow;
      }
    });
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
