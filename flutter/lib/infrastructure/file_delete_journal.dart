import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:ginkgo_mirror/application/delete_journal.dart';

/// Each outstanding operation owns one empty, exclusively created file.
/// There is no index to truncate, replace or partially decode after a kill.
final class FileDeleteJournal implements DeleteJournal {
  FileDeleteJournal({
    required String account,
    required DeleteModule module,
    required this.supportDirectory,
  }) : scope = _digest([module.name, account.trim()]) {
    if (account.trim().isEmpty) throw ArgumentError('需要已绑定的账号');
  }

  static String _digest(List<String> fields) =>
      sha256.convert(utf8.encode(jsonEncode(fields))).toString();
  static final _valid = RegExp(r'^[0-9a-f]{64}$');
  final Future<Directory> Function() supportDirectory;
  @override
  final String scope;
  @override
  String keyFor(String id) => _digest([scope, id]);

  Future<Directory> _directory() async {
    final root = await supportDirectory();
    return Directory('${root.path}/pending-deletes-v1/$scope')
        .create(recursive: true);
  }

  Future<File> _marker(String key) async {
    if (!_valid.hasMatch(key)) throw const FormatException('无效的操作标识');
    return File('${(await _directory()).path}/$key.pending');
  }

  @override
  Future<Set<String>> recover() async {
    final keys = <String>{};
    await for (final entity in (await _directory()).list(followLinks: false)) {
      final name = entity.uri.pathSegments.last;
      if (!name.endsWith('.pending')) continue;
      final key = name.substring(0, name.length - '.pending'.length);
      if (entity is! File || !_valid.hasMatch(key)) {
        throw const FormatException('删除保护记录异常');
      }
      keys.add(key);
    }
    return keys;
  }

  @override
  Future<bool> reserve(String key) async {
    final marker = await _marker(key);
    try {
      await marker.create(exclusive: true);
      return true;
    } on FileSystemException {
      if (await marker.exists()) return false;
      rethrow;
    }
  }

  @override
  Future<void> release(String key) async {
    final marker = await _marker(key);
    try {
      await marker.delete();
    } on PathNotFoundException {
      // Another verified read has already removed it.
    }
  }
}
