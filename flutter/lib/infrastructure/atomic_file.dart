import 'dart:io';

int _atomicWriteNonce = 0;

/// Returns whether [error] represents a missing file or parent directory on
/// POSIX (`ENOENT` = 2) or Windows (`ERROR_FILE_NOT_FOUND` = 2,
/// `ERROR_PATH_NOT_FOUND` = 3).
bool isFileNotFoundError(FileSystemException error) {
  final code = error.osError?.errorCode;
  if (code == 2) return true;
  return Platform.isWindows && code == 3;
}

/// Atomically writes [content] to [target] using a unique same-directory temp
/// file, handling Windows' inability to rename over an existing file via a
/// rollback-safe `.bak` swap. Never leaves temp files behind on failure.
Future<void> writeFileAtomically(File target, String content) async {
  await target.parent.create(recursive: true);
  final seq = ++_atomicWriteNonce;
  final tmp = File(
    '${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}.$seq',
  );
  try {
    await tmp.writeAsString(content, flush: true);
    if (Platform.isWindows) {
      final backup = File('${target.path}.bak.$seq');
      final hadOriginal = await target.exists();
      if (hadOriginal) {
        if (await backup.exists()) await backup.delete();
        await target.rename(backup.path);
      }
      try {
        await tmp.rename(target.path);
      } catch (_) {
        if (hadOriginal && await backup.exists() && !await target.exists()) {
          await backup.rename(target.path);
        }
        rethrow;
      }
      if (await backup.exists()) {
        try {
          await backup.delete();
        } catch (_) {
          // Target replacement already succeeded; stale backup cleanup is best-effort.
        }
      }
    } else {
      await tmp.rename(target.path);
    }
  } catch (_) {
    if (await tmp.exists()) {
      try {
        await tmp.delete();
      } catch (_) {
        // Preserve original write/rename failure.
      }
    }
    rethrow;
  }
}
