import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:path_provider/path_provider.dart';

/// Local-only, account-bound preferences. A null selection means defaults;
/// an empty selection is an intentional choice. Unknown IDs are retained.
class WorkspaceShortcutPreferences extends SafeChangeNotifier {
  WorkspaceShortcutPreferences({
    required this.accountId,
    required this.demo,
    this.storageRoot,
    this.read,
    this.write,
  });

  static const defaultIds = ['checkin', 'schedule', 'homework', 'library'];
  static const maxItems = 4;
  final String? accountId;
  final bool demo;
  final String? storageRoot;

  /// Test seams; the widget uses the file backend, not school services.
  final Future<String?> Function()? read;
  final Future<void> Function(String)? write;
  List<String>? _ids;
  List<String>? get ids => _ids;
  bool ready = false;
  bool loading = false;
  bool saving = false;
  String? error;

  // Reserve ordering before any async path lookup. A -> B -> A can create a
  // second controller while the first A still writes; its restore must wait
  // for that write rather than reading stale data or being overwritten later.
  static final _storageQueues = KeyedSerialTaskQueue();

  Future<T> _orderedStorage<T>(Future<T> Function() operation) {
    final root = storageRoot == null
        ? '<application-support>'
        : Directory(storageRoot!).absolute.path;
    final key = '$root/${sha256.convert(utf8.encode(accountId!))}';
    return _storageQueues.run(key, operation);
  }

  bool get memoryOnly => demo || accountId == null || accountId!.trim().isEmpty;

  void _changed() => notifyListeners();

  static bool validIds(List<String> ids) =>
      ids.length <= maxItems &&
      ids.toSet().length == ids.length &&
      ids.every(
        (id) =>
            id.isNotEmpty &&
            id.length <= 128 &&
            id.trim() == id &&
            !id.runes.any((rune) => rune < 32 || rune == 127),
      );

  static List<String> decode(String source) {
    final value = jsonDecode(source);
    if (value is! Map<String, dynamic> ||
        value.length != 2 ||
        value['version'] is! int ||
        value['version'] != 1 ||
        value['ids'] is! List) {
      throw const FormatException('Invalid shortcut preferences');
    }
    final raw = value['ids'] as List;
    if (raw.any((id) => id is! String)) {
      throw const FormatException('Invalid shortcut IDs');
    }
    final ids = raw.cast<String>();
    if (!validIds(ids)) throw const FormatException('Invalid shortcut IDs');
    return List.unmodifiable(ids);
  }

  Future<File> _file() async {
    final root = storageRoot ?? (await getApplicationSupportDirectory()).path;
    final digest = sha256.convert(utf8.encode(accountId!));
    return File('$root${Platform.pathSeparator}workspace-shortcuts-$digest.json');
  }

  Future<String?> _read() async {
    final file = await _file();
    // A missing file (POSIX ENOENT=2, Windows ERROR_FILE_NOT_FOUND=2 or
    // ERROR_PATH_NOT_FOUND=3) is the only normal fallback. Other I/O or schema
    // errors leave editing locked until an explicit retry succeeds.
    try {
      return await file.readAsString();
    } on FileSystemException catch (error) {
      final code = error.osError?.errorCode;
      if (code == 2 || (Platform.isWindows && code == 3)) return null;
      rethrow;
    }
  }

  Future<void> _write(String source) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    // Unique same-filesystem staging prevents overlapping old/new instances
    // from sharing a temp file. Never delete the previous preference first.
    final staging = await file.parent.createTemp('.workspace-shortcuts-');
    try {
      final temporary = File(
        '${staging.path}${Platform.pathSeparator}value.json',
      );
      await temporary.writeAsString(source, flush: true);
      if (Platform.isWindows && await file.exists()) {
        // Keep the Windows backup outside staging so staging cleanup can never
        // delete the only backup if both replacement and rollback fail.
        final backup = File(
          '${file.path}.bak.${DateTime.now().microsecondsSinceEpoch}',
        );
        if (await backup.exists()) await backup.delete();
        await file.rename(backup.path);
        try {
          await temporary.rename(file.path);
        } catch (_) {
          if (await backup.exists() && !await file.exists()) {
            await backup.rename(file.path);
          }
          rethrow;
        }
        if (await backup.exists()) {
          try {
            await backup.delete();
          } catch (_) {
            // Replacement succeeded; stale backup cleanup is best-effort.
          }
        }
      } else {
        await temporary.rename(file.path);
      }
    } finally {
      try {
        await staging.delete(recursive: true);
      } catch (_) {
        debugPrint('Shortcut preference staging cleanup failed');
      }
    }
  }

  Future<void> restore() async {
    if (isDisposed || loading || saving || ready) return;
    loading = true;
    error = null;
    _changed();
    try {
      final source = memoryOnly ? null : await _orderedStorage(read ?? _read);
      final restored = source == null ? null : decode(source);
      if (isDisposed) return;
      _ids = restored;
      ready = true;
    } catch (_) {
      debugPrint('Shortcut preference read failed');
      if (!isDisposed) error = '无法读取常用服务偏好；为保护原设置，暂不能编辑。请重试。';
    } finally {
      loading = false;
      _changed();
    }
  }

  Future<bool> save(List<String> ids) async {
    if (isDisposed || !ready || loading || saving) return false;
    if (!validIds(ids)) throw ArgumentError.value(ids, 'ids');
    final snapshot = List<String>.unmodifiable(ids);
    saving = true;
    error = null;
    _changed();
    try {
      if (!memoryOnly) {
        await _orderedStorage(
          () => (write ?? _write)(jsonEncode({'version': 1, 'ids': snapshot})),
        );
      }
      if (isDisposed) return false;
      _ids = snapshot;
      return true;
    } catch (_) {
      debugPrint('Shortcut preference write failed');
      if (!isDisposed) error = '保存失败，原设置未更改。请重试保存。';
      return false;
    } finally {
      saving = false;
      _changed();
    }
  }
}
