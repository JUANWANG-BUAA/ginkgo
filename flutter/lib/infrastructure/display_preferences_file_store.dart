import 'dart:convert';
import 'dart:io';

import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';
import 'package:ginkgo_mirror/infrastructure/support_directory.dart';

/// Persists the app-wide display and session-flow preferences.
///
/// The file format is versioned and contains no credentials or school data.
class DisplayPreferencesFileStore {
  DisplayPreferencesFileStore({Future<Directory> Function()? supportDirectory})
    : _supportDirectory = supportDirectory ?? resolveSupportDirectory;

  final Future<Directory> Function() _supportDirectory;

  Future<File> _file() async {
    final directory = await _supportDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}display-preferences-v1.json',
    );
  }

  Future<void> write(Map<String, Object> value) async {
    await writeFileAtomically(await _file(), jsonEncode(value));
  }

  Future<Map<String, Object?>?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;

    final value = jsonDecode(await file.readAsString());
    if (value is Map<String, dynamic>) return Map<String, Object?>.from(value);
    throw const FormatException('Display preferences must be a JSON object');
  }
}
