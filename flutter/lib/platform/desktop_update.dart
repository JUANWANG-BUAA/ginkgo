import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';

/// The helper runs independently while the Flutter engine and its DLLs unload.
/// Never accept a path or command line from the release feed.
abstract final class DesktopUpdate {
  static const _channel = MethodChannel('cn.edu.buaa.ginkgo/update');
  static const _version = String.fromEnvironment('GINKGO_RELEASE_VERSION');

  static Future<Directory> root() => Platform.isWindows
      ? getApplicationSupportDirectory()
      : getTemporaryDirectory();
  static Future<String> install(UpdateArtifact asset) async {
    final mac = Platform.isMacOS;
    if (!mac && !Platform.isWindows) return 'unavailable';
    final bin = File(Platform.resolvedExecutable).parent;
    final app = mac ? bin.parent.parent : bin;
    final cache = await root();
    final folder = Directory('${cache.path}/updates');
    final package = File(
      '${folder.path}/${asset.sha256}.${asset.target.extension}',
    );
    final random = Random.secure();
    final nonce = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final args = [
      app.path,
      package.path,
      asset.sha256,
      asset.version,
      nonce,
      '$pid',
    ];
    if (mac) {
      final started = await _channel.invokeMethod<bool>('launchUpdater', [
        ...args,
        asset.signature,
      ]);
      if (started != true) return 'unavailable';
    } else {
      final helper = File('${bin.path}/ginkgo_updater.exe');
      if (!await helper.exists()) return 'unavailable';
      final copy = await helper.copy('${folder.path}/updater-$nonce.exe');
      await Process.start(
        copy.path,
        args,
        mode: ProcessStartMode.detached,
        workingDirectory: folder.path,
      );
    }
    // Stay open when staging or package verification fails.
    final signal = File('${folder.path}/ready-$nonce');
    for (var i = 0; i < 600; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!await signal.exists()) continue;
      final ready = await signal.readAsString();
      if (ready.isEmpty) continue;
      await signal.delete();
      if (ready != 'ok') return ready;
      exit(0);
    }
    return 'failed';
  }

  static Future<void> acknowledge() async {
    if (!Platform.isWindows && !Platform.isMacOS) return;
    final token = Platform.environment['GINKGO_UPDATE_TOKEN'];
    if (token == null ||
        !RegExp(r'^[0-9a-f]{32}$').hasMatch(token) ||
        _version.isEmpty) {
      return;
    }
    try {
      final cache = await root();
      await File('${cache.path}/updates/healthy-$token')
          .writeAsString(_version, flush: true);
    } on FileSystemException {
      // Lack of a receipt causes the installer to restore its backup.
    }
  }
}
