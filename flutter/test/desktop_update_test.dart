import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/features/settings/maintenance_pages.dart';
import 'package:ginkgo_mirror/infrastructure/maintenance_service.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/platform/update_controller.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

import 'maintenance_test.dart' show TestMaintenance;
import 'update_policy_fake.dart';

const version = '0.1.0-beta.18';
UpdateArtifact artifact(UpdateTarget target, {String signature = 'fixture'}) {
  final name = 'Ginkgo-$version-${target.suffix}';
  return UpdateArtifact(
    target: target,
    policy: const UpdatePolicyFake(),
    version: version,
    name: name,
    signature: signature,
    url:
        'https://github.com/JUANWANG-BUAA/ginkgo/releases/download/${target.prefix}$version/$name',
    apiUrl:
        'https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases/assets/1',
    size: 3,
    sha256: sha256.convert(utf8.encode('abc')).toString(),
  );
}

void main() {
  final library = Platform.environment['GINKGO_HOST_BRIDGE'];
  test(
    'native update policy enforces range and rejects an unauthenticated proof',
    () async {
      await RustLib.init(externalLibrary: ExternalLibrary.open(library!));
      const policy = NativeUpdatePolicy();
      expect(await policy.resume(8, 3, 206, 5, 'bytes 3-7/8'), 3);
      expect(await policy.resume(8, 3, 206, 5, 'bytes 2-7/8'), isNull);
      expect(await policy.resume(8, 3, 200, 8, null), 0);
      expect(
        await policy.verify(artifact(UpdateTarget.macos, signature: 'A' * 512)),
        isFalse,
      );
    },
    skip: library == null ? 'Requires the local host bridge' : false,
  );

  for (final target in UpdateTarget.values) {
    test(
      '${target.name} rejects tampering at install even after a cached download',
      () async {
        final root = await Directory.systemTemp.createTemp('verified-update');
        addTearDown(() => root.delete(recursive: true));
        var installs = 0;
        final controller = UpdateController(
          root: () async => root,
          installer: (_) async {
            installs++;
            return 'opened';
          },
        );
        addTearDown(controller.dispose);
        final asset = artifact(target);
        final cache = await Directory('${root.path}/updates').create();
        final file = File('${cache.path}/${asset.sha256}.${target.extension}');
        await file.writeAsString('abc');
        await controller.download(artifact(target, signature: 'bad'));
        expect(controller.phase, UpdateDownloadPhase.failed);
        await controller.download(asset);
        expect(controller.phase, UpdateDownloadPhase.ready);
        await file.writeAsString('bad');
        await controller.install();
        expect(installs, 0);
        expect(controller.phase, UpdateDownloadPhase.failed);
        expect(await file.exists(), isFalse);
      },
    );
  }
  testWidgets(
    'desktop signature failure provides no download or unsigned notes',
    (tester) async {
      await tester.pumpWidget(
        ginkgoApp(
          home: SoftwareUpdatePage(
            service: TestMaintenance(),
            initialVersion: const InstalledVersion('0.1.0-beta.17', '27'),
            initialResult: const UpdateResult(
              target: UpdateTarget.macos,
              latest: version,
              available: true,
              packageAvailable: true,
              signatureRejected: true,
              notes: 'untrusted release body',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('无法验证发布签名'), findsOneWidget);
      expect(find.text('untrusted release body'), findsNothing);
      expect(find.text('下载与安装'), findsNothing);
      expect(find.textContaining('Android'), findsNothing);
    },
  );
  testWidgets(
    'portable update requires a second explicit install confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(1152, 980);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final asset = artifact(UpdateTarget.windowsPortable);
      final controller = UpdateController()
        ..asset = asset
        ..phase = UpdateDownloadPhase.ready;
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ginkgoApp(
          home: SoftwareUpdatePage(
            service: TestMaintenance(),
            downloader: controller,
            initialVersion: const InstalledVersion('0.1.0-beta.17', '27'),
            initialResult: UpdateResult(
              target: asset.target,
              latest: version,
              available: true,
              packageAvailable: true,
              download: asset,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('安装并重新启动'));
      await tester.tap(find.text('安装并重新启动'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('稍后'));
      await tester.pumpAndSettle();
      expect(controller.phase, UpdateDownloadPhase.ready);
      expect(controller.installing, isFalse);
    },
  );
}
