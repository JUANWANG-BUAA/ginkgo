import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../application/bhpan.dart' show bhpanMaxDownloadBytesForPlatform;
import '../application/file_actions.dart';
import '../application/homework_files.dart';

Future<XFile?> pickHomeworkFile() => openFile();

Future<List<XFile>> pickMultipleFiles() => openFiles();

Future<List<XFile>> pickCloudPrintFiles() {
  final isDesktop =
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;
  if (!isDesktop) return openFiles();
  return openFiles(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: '云打印支持的文档与图片',
        extensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'txt',
          'jpg',
          'jpeg',
          'png',
          'heic',
        ],
      ),
    ],
  );
}

Future<FileSaveResult> saveAndOpenSchoolFile(
  HomeworkFileDownload file, {
  required bool Function() isCurrent,
  bool openAfterSave = false,
}) => const SchoolFileSaveService().save(
  file,
  isCurrent: isCurrent,
  openAfterSave: openAfterSave,
);

Future<FileSaveResult> saveBhpanFile(
  HomeworkFileDownload file, {
  required bool Function() isCurrent,
  bool openAfterSave = false,
}) => SchoolFileSaveService(
  maxBytes: bhpanMaxDownloadBytesForPlatform(defaultTargetPlatform),
).save(file, isCurrent: isCurrent, openAfterSave: openAfterSave);

/// Selection and byte commit are separate so a dismissed page/account never
/// writes bytes to a late picker result. The commit is the authorization point:
/// a completed/in-flight authorized write cannot be recalled by navigation.
class SchoolFileSaveService {
  const SchoolFileSaveService({this.maxBytes = 20 * 1024 * 1024})
    : _select = _selectDestination;
  @visibleForTesting
  const SchoolFileSaveService.forTesting(
    SchoolFileDestinationPicker select, {
    this.maxBytes = 20 * 1024 * 1024,
  }) : _select = select;

  final int maxBytes;
  final SchoolFileDestinationPicker _select;
  Future<FileSaveResult> save(
    HomeworkFileDownload file, {
    required bool Function() isCurrent,
    bool openAfterSave = false,
  }) async {
    if (!isCurrent()) return const FileSaveResult.stale();
    if (file.bytes.length > maxBytes) {
      throw ArgumentError('文件超过本机保存大小限制');
    }
    final name = safeSchoolFileName(file.name);
    // Keep a snapshot while the picker is awaiting user input.
    final bytes = Uint8List.fromList(file.bytes);
    final target = await _select(name);
    if (target == null) {
      return isCurrent()
          ? const FileSaveResult.cancelled()
          : const FileSaveResult.stale();
    }
    if (!isCurrent()) {
      await target.discard();
      return const FileSaveResult.stale();
    }
    try {
      // No await between the guard and starting this one-use commit.
      await target.commit(bytes);
    } catch (_) {
      await target.discard();
      rethrow;
    }
    if (!isCurrent()) {
      await target.discard();
      return const FileSaveResult.stale();
    }
    final result = FileSaveResult.saved(
      opener: target.open == null
          ? null
          : () async {
              if (!isCurrent()) return FileOpenStatus.stale;
              try {
                return await target.open!();
              } catch (_) {
                return FileOpenStatus.unavailable;
              }
            },
    );
    if (openAfterSave && result.canOpen) await result.open();
    return result;
  }
}

@visibleForTesting
typedef SchoolFileDestinationPicker = Future<SchoolFileDestination?> Function(
  String suggestedName,
);

/// Opaque local selection capability. Production never accepts a caller URI.
@visibleForTesting
class SchoolFileDestination {
  const SchoolFileDestination({
    required this.commit,
    required this.discard,
    this.open,
  });
  final Future<void> Function(Uint8List bytes) commit;
  final Future<void> Function() discard;
  final Future<FileOpenStatus> Function()? open;
}

String safeSchoolFileName(String raw) {
  var name = raw.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]'), '_').trim();
  name = name.replaceAll(RegExp(r'[. ]+$'), '');
  if (name.isEmpty || name == '.' || name == '..') name = '下载文件';
  if (RegExp(
    r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)',
    caseSensitive: false,
  ).hasMatch(name)) {
    name = '_$name';
  }
  if (name.length > 200) name = name.substring(0, 200);
  return name;
}

const _files = MethodChannel('cn.edu.buaa.ginkgo/homework-files');
Future<SchoolFileDestination?> _selectDestination(String name) async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    final token = await _files.invokeMethod<String>('select', {'name': name});
    if (token == null) return null;
    return SchoolFileDestination(
      commit: (bytes) =>
          _files.invokeMethod<void>('commit', {'token': token, 'bytes': bytes}),
      discard: () => _files.invokeMethod<void>('discard', {'token': token}),
      open: () async {
        final status = await _files.invokeMethod<String>('open', {
          'token': token,
        });
        return switch (status) {
          'opened' => FileOpenStatus.opened,
          'unsupported' => FileOpenStatus.unsupported,
          _ => FileOpenStatus.unavailable,
        };
      },
    );
  }
  final destination = await getSaveLocation(suggestedName: name);
  if (destination == null) return null;
  return SchoolFileDestination(
    commit: (bytes) =>
        XFile.fromData(bytes, name: name).saveTo(destination.path),
    discard: () async {},
    // Desktop opens via the plugin's native URL API (ShellExecute / NSWorkspace),
    // never shell command strings.
    open:
        defaultTargetPlatform != TargetPlatform.windows &&
            defaultTargetPlatform != TargetPlatform.macOS
        ? null
        : () async {
            final uri = Uri.file(
              destination.path,
              windows: defaultTargetPlatform == TargetPlatform.windows,
            );
            final opened = await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            return opened ? FileOpenStatus.opened : FileOpenStatus.unavailable;
          },
  );
}
