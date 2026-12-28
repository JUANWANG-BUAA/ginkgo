import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../application/library_stats.dart';

import '../application/maintenance.dart';

import '../src/rust/api/live.dart' as live;
import '../src/rust/api/live/updates.dart' as live;
import '../src/rust/api/mirror.dart' as bridge;

import 'package:ginkgo_mirror/infrastructure/native_command.dart';

class NativeUpdatePolicy implements UpdatePolicy {
  const NativeUpdatePolicy();
  @override
  Future<bool> verify(UpdateArtifact asset) async =>
      asset.isValid &&
      asset.signature.length == 512 &&
      await live.verifyUpdateSignature(
        digest: sha256.convert(utf8.encode(asset.signedMessage)).bytes,
        signature: asset.signature,
      );
  @override
  Future<int?> resume(
    int size,
    int offset,
    int status,
    int length,
    String? range,
  ) => live.updateResumeOffset(
    size: size,
    offset: offset,
    status: status,
    length: length,
    range: range,
  );
}

class NativeMaintenanceService
    implements MaintenanceService, StartupUpdateSchedule {
  Future<File> _stamp() async => File(
    '${(await getApplicationSupportDirectory()).path}/last-update-check',
  );
  @override
  Future<bool> due(String version) async {
    try {
      final stamp = await _stamp();
      if (!await stamp.exists() ||
          await stamp.length() > 128 ||
          await stamp.readAsString() != version) {
        return true;
      }
      final age = DateTime.now().difference(await stamp.lastModified());
      return age.isNegative || age >= const Duration(days: 1);
    } on FileSystemException {
      return true;
    }
  }

  @override
  Future<void> record(String version) async {
    try {
      final file = await _stamp();
      if (!await FileSystemEntity.isLink(file.path)) {
        await file.writeAsString(version);
      }
    } on FileSystemException {
      // A failed throttle write must not hide a verified update.
    }
  }

  const NativeMaintenanceService();
  static const repository = 'https://github.com/JUANWANG-BUAA/ginkgo';
  @override
  bool get supportsUpdates =>
      Platform.isAndroid || Platform.isMacOS || Platform.isWindows;

  Future<UpdateTarget> _target() async {
    if (Platform.isMacOS) return UpdateTarget.macos;
    if (Platform.isWindows) {
      final directory = File(Platform.resolvedExecutable).parent;
      return await File('${directory.path}/unins000.exe').exists() &&
              await File('${directory.path}/unins000.dat').exists()
          ? UpdateTarget.windowsInstaller
          : UpdateTarget.windowsPortable;
    }
    if (!Platform.isAndroid) throw UnsupportedError('Update target');
    return UpdateTarget.android;
  }

  @override
  Future<InstalledVersion> version() async {
    final info = await PackageInfo.fromPlatform();
    // Flutter normalizes prerelease versions on desktop (e.g. 0.1.0.17).
    const packaged = String.fromEnvironment('GINKGO_RELEASE_VERSION');
    return InstalledVersion(
      packaged.isEmpty ? info.version : packaged,
      info.buildNumber,
    );
  }

  @override
  Future<UpdateResult> checkUpdate(String current) async {
    final target = await _target();
    final result = await boundedNativeRead(
      () => live.checkPlatformUpdate(
        current: current,
        platform: live.UpdatePlatform.values.byName(target.name),
      ),
    );
    final summary = result.data;
    if (summary == null) throw const FormatException('Update unavailable');
    final asset = summary.download;
    final candidate = asset == null
        ? null
        : UpdateArtifact(
            target: target,
            policy: const NativeUpdatePolicy(),
            signature: asset.signature ?? '',
            version: asset.version,
            name: asset.name,
            url: asset.url,
            apiUrl: asset.apiUrl,
            size: asset.size,
            sha256: asset.sha256,
          );
    final verified =
        summary.available &&
        candidate != null &&
        await candidate.policy.verify(candidate);
    return UpdateResult(
      target: target,
      latest: summary.latest,
      available: summary.available,
      packageAvailable: summary.apkAvailable,
      pageUrl: summary.pageUrl,
      notes: summary.notes,
      signatureRejected: summary.available && summary.apkAvailable && !verified,
      download: verified ? candidate : null,
    );
  }

  @override
  Future<bool> openReleases(String? page) async {
    final uri = Uri.parse(page ?? '$repository/releases');
    if (uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.path == '/JUANWANG-BUAA/ginkgo/releases' ||
            RegExp(
              r'^/JUANWANG-BUAA/ginkgo/releases/tag/(android|desktop)-v[0-9A-Za-z.-]+$',
            ).hasMatch(uri.path))) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Future<bool> checkBridge() async {
    final result = await bridge.loadDemoSchedule();
    return result.failure == null && result.courses.isNotEmpty;
  }

  @override
  Future<bool> checkStorage() async {
    Directory? probe;
    var passed = false;
    try {
      final root = await getApplicationSupportDirectory();
      await root.create(recursive: true);
      probe = await root.createTemp('diagnostic-');
      final file = File('${probe.path}/probe');
      await file.writeAsString('ginkgo-synthetic-check', flush: true);
      passed = await file.readAsString() == 'ginkgo-synthetic-check';
    } finally {
      if (probe != null) {
        await probe.delete(recursive: true);
        passed = passed && !await probe.exists();
      }
    }
    return passed;
  }

  @override
  Future<bool> checkPublicService(LibraryStatsGateway service) async {
    if (service.isDemo) return false;
    final result = await service.libraryStats(forceRefresh: true);
    final data = result.data;
    if (result.failure != null || data == null) return false;
    return !data.fromCache;
  }

  @override
  Future<bool> checkVault() => boundedNativeRead(
    () => live.verifyCredentialStorage(
      account:
          '__ginkgo_vault_test__settings_${DateTime.now().microsecondsSinceEpoch}',
      secret: 'synthetic-diagnostic-not-a-password',
    ),
  );
}
