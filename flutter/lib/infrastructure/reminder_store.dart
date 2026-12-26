import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:ginkgo_mirror/application/reminder_store.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';
import 'package:ginkgo_mirror/infrastructure/support_directory.dart';

/// Stores the existing account-digest-named reminder document atomically.
class FileReminderStore implements ReminderStore {
  FileReminderStore(String account, {Future<Directory> Function()? directory})
    : accountDigest = sha256
          .convert(utf8.encode('$account:account'))
          .toString(),
      _directory = directory ?? resolveSupportDirectory;

  final String accountDigest;
  final Future<Directory> Function() _directory;
  static final _queues = KeyedSerialTaskQueue();

  Future<T> _ordered<T>(Future<T> Function() operation) =>
      _queues.run(accountDigest, operation);

  Future<File> _file() async => File(
    '${(await _directory()).path}${Platform.pathSeparator}reminders-$accountDigest.json',
  );

  @override
  Future<String?> read() => _ordered(() async {
    final file = await _file();
    return await file.exists() ? file.readAsString() : null;
  });

  @override
  Future<void> write(String data) => _ordered(() async {
    await writeFileAtomically(await _file(), data);
  });
}
