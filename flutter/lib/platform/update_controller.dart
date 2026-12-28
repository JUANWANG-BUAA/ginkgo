import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

import 'desktop_update.dart';

enum UpdateDownloadSource {
  automatic('自动选择（含国内镜像回退）'),
  github('GitHub 发布入口'),
  api('GitHub API 入口'),
  mirror('国内加速镜像（校验官方摘要）');

  const UpdateDownloadSource(this.label);
  final String label;
}

enum UpdateDownloadPhase { idle, downloading, paused, verifying, ready, failed }

typedef UpdateRoot = Future<Directory> Function();
typedef UpdateInstaller = Future<String> Function(UpdateArtifact asset);

Future<String> _digest(String path) async =>
    (await sha256.bind(File(path).openRead()).first).toString();

class UpdateController extends SafeChangeNotifier {
  UpdateController({
    UpdateRoot? root,
    HttpClient Function()? client,
    UpdateInstaller? installer,
    this.allowTestHttp = false,
  }) : _root = root ?? DesktopUpdate.root,
       _newClient = client ?? HttpClient.new,
       _installer = installer ?? _install;
  static final shared = UpdateController();
  final UpdateRoot _root;
  final HttpClient Function() _newClient;
  final UpdateInstaller _installer;
  @visibleForTesting
  final bool allowTestHttp;
  static const _channel = MethodChannel('cn.edu.buaa.ginkgo/update');
  static Future<String> _install(UpdateArtifact asset) async =>
      asset.target != UpdateTarget.android
      ? await DesktopUpdate.install(asset)
      : await _channel.invokeMethod<String>('install', {
              'sha256': asset.sha256,
              'version': asset.version,
            }) ??
            'failed';

  UpdateArtifact? asset;
  UpdateDownloadPhase phase = UpdateDownloadPhase.idle;
  UpdateDownloadSource source = UpdateDownloadSource.automatic;
  String? message;
  int received = 0;
  HttpClient? _activeClient;
  bool _pauseRequested = false;
  bool _running = false;
  bool installing = false;
  bool get busy => _running || installing;
  double get progress {
    final total = asset?.size ?? 0;
    if (total <= 0) return 0;
    return (received / total).clamp(0, 1);
  }

  @override
  void dispose() {
    _pauseRequested = true;
    _activeClient?.close(force: true);
    _activeClient = null;
    super.dispose();
  }

  void selectSource(UpdateDownloadSource value) {
    if (busy) return;
    source = value;
    notifyListeners();
  }

  String get sizeLabel =>
      '${(received / 1048576).toStringAsFixed(1)} / '
      '${((asset?.size ?? 0) / 1048576).toStringAsFixed(1)} MB';

  Future<Directory> _directory() async {
    final root = await _root();
    final dir = Directory('${root.path}${Platform.pathSeparator}updates');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  void pause() {
    if (phase != UpdateDownloadPhase.downloading) return;
    _pauseRequested = true;
    _activeClient?.close(force: true);
  }

  Future<void> download(UpdateArtifact next) async {
    if (isDisposed || busy) return;
    if (!next.isValid) {
      message = '更新信息不完整，请重新检查更新';
      phase = UpdateDownloadPhase.failed;
      notifyListeners();
      return;
    }
    _running = true;
    _pauseRequested = false;
    asset = next;
    received = 0;
    message = null;
    phase = UpdateDownloadPhase.downloading;
    notifyListeners();
    try {
      if (!await next.policy.verify(next)) {
        throw const FormatException('Invalid release signature');
      }
      if (isDisposed) return;
      final directory = await _directory();
      final completed = File(
        '${directory.path}/${next.sha256}.${next.target.extension}',
      );
      final part = File('${directory.path}/${next.sha256}.part');
      if (await FileSystemEntity.isLink(completed.path) ||
          await FileSystemEntity.isLink(part.path)) {
        throw const FormatException('Invalid cache path');
      }
      if (await completed.exists()) {
        phase = UpdateDownloadPhase.verifying;
        notifyListeners();
        if (await _verified(completed, next)) {
          received = next.size;
          phase = UpdateDownloadPhase.ready;
          return;
        }
        await completed.delete();
        phase = UpdateDownloadPhase.downloading;
      }
      if (await part.exists() && await part.length() > next.size) {
        await part.delete();
      }
      final mirrorUrl = 'https://gh-proxy.com/${next.url}';
      final urls = switch (source) {
        UpdateDownloadSource.automatic => [next.url, next.apiUrl, mirrorUrl],
        UpdateDownloadSource.github => [next.url],
        UpdateDownloadSource.api => [next.apiUrl],
        UpdateDownloadSource.mirror => [mirrorUrl],
      };
      var downloaded = false;
      for (var i = 0; i < urls.length; i++) {
        final url = urls[i];
        if (_pauseRequested) break;
        try {
          await _transfer(Uri.parse(url), part, next);
          downloaded = true;
          break;
        } catch (_) {
          if (_pauseRequested) break;
          message =
              source == UpdateDownloadSource.automatic && i < urls.length - 1
              ? (i == 0
                    ? '正在尝试另一个 GitHub 官方入口…'
                    : '官方直连超时，正在尝试国内镜像（仍核验 SHA-256）…')
              : null;
          notifyListeners();
        }
      }
      if (isDisposed) return;
      if (_pauseRequested) {
        received = await part.exists() ? await part.length() : 0;
        if (isDisposed) return;
        phase = UpdateDownloadPhase.paused;
        message = '已暂停，继续下载会保留已有进度';
        return;
      }
      if (!downloaded) throw const FormatException('Download unavailable');
      phase = UpdateDownloadPhase.verifying;
      notifyListeners();
      if (!await _verified(part, next)) {
        await part.delete();
        received = 0;
        throw const FormatException('Integrity failure');
      }
      if (isDisposed) return;
      await part.rename(completed.path);
      phase = UpdateDownloadPhase.ready;
      message = '安装包摘要与发布签名已校验';
    } catch (_) {
      if (!isDisposed) {
        phase = UpdateDownloadPhase.failed;
        message = '下载或校验未完成。可切换官方入口继续；请检查网络并重试。';
      }
    } finally {
      _activeClient?.close(force: true);
      _activeClient = null;
      _running = false;
      notifyListeners();
    }
  }

  Future<bool> _verified(File file, UpdateArtifact asset) async {
    if (await file.length() != asset.size) return false;
    final path = file.path;
    return await Isolate.run(() => _digest(path)) == asset.sha256;
  }

  bool _allowed(Uri uri) =>
      (uri.scheme == 'https' &&
          uri.userInfo.isEmpty &&
          !uri.hasPort &&
          const {
            'github.com',
            'api.github.com',
            'release-assets.githubusercontent.com',
            'gh-proxy.com',
          }.contains(uri.host)) ||
      (allowTestHttp && uri.scheme == 'http' && uri.host == '127.0.0.1');

  Future<void> _transfer(Uri uri, File part, UpdateArtifact next) async {
    final client = _newClient()
      ..connectionTimeout = const Duration(seconds: 10);
    _activeClient = client;
    try {
      await _transferWithClient(client, uri, part, next);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _transferWithClient(
    HttpClient client,
    Uri uri,
    File part,
    UpdateArtifact next,
  ) async {
    var offset = await part.exists() ? await part.length() : 0;
    received = offset;
    if (offset == next.size) return;
    HttpClientResponse? response;
    for (var hop = 0; hop < 6; hop++) {
      if (!_allowed(uri)) throw const FormatException('Untrusted redirect');
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 15));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      request.headers.set(
        HttpHeaders.acceptHeader,
        uri.host == 'api.github.com' || next.target != UpdateTarget.android
            ? 'application/octet-stream'
            : 'application/vnd.android.package-archive',
      );
      request.headers.set(
        HttpHeaders.userAgentHeader,
        next.target == UpdateTarget.android
            ? 'Ginkgo-Android-Updater'
            : 'Ginkgo-Desktop-Updater',
      );
      if (offset > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
      }
      response = await request.close().timeout(const Duration(seconds: 15));
      if ({301, 302, 303, 307, 308}.contains(response.statusCode)) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        if (location == null) throw const FormatException('Missing redirect');
        uri = uri.resolve(location);
        await response.drain<void>().timeout(const Duration(seconds: 5));
        response = null;
        continue;
      }
      break;
    }
    if (response == null) throw const FormatException('Redirect limit');
    if (response.contentLength > next.size ||
        response.compressionState ==
            HttpClientResponseCompressionState.decompressed) {
      throw const FormatException('Unexpected response');
    }
    final start = await next.policy.resume(
      next.size,
      offset,
      response.statusCode,
      response.contentLength,
      response.headers.value(HttpHeaders.contentRangeHeader),
    );
    if (start == null) throw const FormatException('Unexpected download range');
    offset = start;
    received = offset;
    final sink = part.openWrite(
      mode: offset == 0 ? FileMode.write : FileMode.append,
    );
    var lastNotice = DateTime.now();
    try {
      await for (final bytes in response.timeout(const Duration(seconds: 20))) {
        if (_pauseRequested) break;
        if (received + bytes.length > next.size) {
          throw const FormatException('Oversized download');
        }
        sink.add(bytes);
        await sink.flush();
        received += bytes.length;
        if (DateTime.now().difference(lastNotice).inMilliseconds >= 150) {
          lastNotice = DateTime.now();
          notifyListeners();
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }
    if (!_pauseRequested && received != next.size) {
      throw const FormatException('Truncated download');
    }
  }

  Future<void> install() async {
    final selected = asset;
    if (isDisposed ||
        busy ||
        selected == null ||
        phase != UpdateDownloadPhase.ready) {
      return;
    }
    installing = true;
    notifyListeners();
    try {
      final directory = await _directory();
      final file = File(
        '${directory.path}/${selected.sha256}.${selected.target.extension}',
      );
      final valid =
          await selected.policy.verify(selected) &&
          !await FileSystemEntity.isLink(file.path) &&
          await file.exists() &&
          await _verified(file, selected);
      final result = valid ? await _installer(selected) : 'invalid';
      if (result == 'invalid') {
        // Native verification rejected the APK (package name, version or
        // signature). Re-installing can never succeed and the stored file
        // would keep resolving back to "ready", so drop it and return to a
        // re-downloadable state. Other install results stay retryable here.
        await _discardDownloaded();
        phase = UpdateDownloadPhase.failed;
        message = '安装包校验失败，包名、版本或签名不符合要求。本机文件已清理，请重新下载。';
      } else {
        message = switch (result) {
          'opened' => '已打开 Android 安装确认，请在系统界面完成',
          'restarting' => '已交给更新工具，正在准备重新启动',
          'notWritable' => '当前目录不能更新。请将应用移到可写的独立目录后重试。',
          'unavailable' => '此构建未包含更新工具，请前往发布页下载完整安装包。',
          'permission' => '请允许 Ginkgo 安装应用，返回后再次点击安装',
          _ => '未能打开安装界面，请重试或前往发布页下载',
        };
      }
    } catch (_) {
      message = '未能打开安装界面，请重试';
    } finally {
      installing = false;
      notifyListeners();
    }
  }

  Future<void> _discardDownloaded() async {
    final selected = asset;
    if (selected == null) return;
    try {
      final directory = await _directory();
      for (final suffix in ['.${selected.target.extension}', '.part']) {
        final file = File('${directory.path}/${selected.sha256}$suffix');
        if (await file.exists()) await file.delete();
      }
    } catch (_) {
      // Cleanup is best-effort: the phase change below re-enables the download
      // action even when deletion failed.
    }
    received = 0;
  }
}
