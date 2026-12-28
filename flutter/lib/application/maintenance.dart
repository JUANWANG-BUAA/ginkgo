import 'package:ginkgo_mirror/application/library_stats.dart';

/// The update and self-check capability the settings pages use.
///
/// The port lives here; the native implementation stays in the infrastructure
/// layer, so the pages depend on the contract and not on the adapter.
class InstalledVersion {
  const InstalledVersion(this.version, this.build);
  final String version, build;
  String get label => '$version ($build)';
}

enum UpdateTarget {
  android('Android', 'android-arm64.apk'),
  macos('macOS', 'macos-universal.dmg'),
  windowsInstaller('Windows', 'windows-x64-setup.exe'),
  windowsPortable('Windows 便携版', 'windows-x64.zip');

  const UpdateTarget(this.label, this.suffix);
  final String label, suffix;
  String get extension => suffix.split('.').last;
  String get prefix => this == android ? 'android-v' : 'desktop-v';
}

abstract interface class UpdatePolicy {
  Future<bool> verify(UpdateArtifact asset);
  Future<int?> resume(
    int size,
    int offset,
    int status,
    int length,
    String? range,
  );
}

class UpdateArtifact {
  const UpdateArtifact({
    required this.version,
    required this.name,
    required this.policy,
    required this.signature,
    this.target = UpdateTarget.android,
    required this.url,
    required this.apiUrl,
    required this.size,
    required this.sha256,
  });
  final String version, name, url, apiUrl, sha256;
  final int size;
  final UpdateTarget target;
  final UpdatePolicy policy;
  final String signature;
  String get signedMessage => 'Ginkgo-Update-v1\n$name\n$size\n$sha256\n';
  bool get isValid =>
      RegExp(r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$').hasMatch(version) &&
      name == 'Ginkgo-$version-${target.suffix}' &&
      url ==
          'https://github.com/JUANWANG-BUAA/ginkgo/releases/download/'
              '${target.prefix}$version/$name' &&
      RegExp(
        r'^https://api\.github\.com/repos/JUANWANG-BUAA/ginkgo/releases/assets/[1-9][0-9]*$',
      ).hasMatch(apiUrl) &&
      size > 0 &&
      size <= 268435456 &&
      RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256);
}

class UpdateResult {
  const UpdateResult({
    required this.latest,
    this.target = UpdateTarget.android,
    this.signatureRejected = false,
    required this.available,
    required this.packageAvailable,
    this.pageUrl,
    this.notes,
    this.download,
  });
  final String? latest, pageUrl, notes;
  final bool available, packageAvailable, signatureRejected;
  final UpdateTarget target;
  final UpdateArtifact? download;
  String get headline => latest == null
      ? '尚无 ${target.label} 发布'
      : !packageAvailable
      ? '发布尚未提供 ${target.label} 安装包'
      : available
      ? '发现 ${target.label} 新版本'
      : '当前已是最新 ${target.label} 版本';
}

abstract interface class StartupUpdateSchedule {
  Future<bool> due(String version);
  Future<void> record(String version);
}

abstract interface class MaintenanceService {
  bool get supportsUpdates;

  /// Network check is deliberately separate from the local checks. A cached
  /// fallback cannot prove connectivity, and synthetic demo data cannot prove a
  /// live API.
  Future<bool> checkPublicService(LibraryStatsGateway service);
  Future<InstalledVersion> version();
  Future<UpdateResult> checkUpdate(String current);
  Future<bool> openReleases(String? page);
  Future<bool> checkBridge();
  Future<bool> checkStorage();
  Future<bool> checkVault();
}
