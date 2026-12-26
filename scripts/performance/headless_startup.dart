// Started by headless_startup.py in a fresh macOS flutter_tester process.
// Synthetic sign-out and update results only. Never use the live service.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FramePhase;

import 'package:flutter/cupertino.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;
import 'package:ginkgo_mirror/application/school_rules.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/infrastructure/display_preferences_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/native_school_rules.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/platform/update_gate.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _SyntheticPath extends PathProviderPlatform {
  int calls = 0;

  @override
  Future<String> getApplicationSupportPath() async {
    calls++;
    final dir = Directory(Platform.environment['GINKGO_SYNTH_ROOT']!);
    await dir.create(recursive: true);
    return dir.path;
  }
}

Future<void> main() async {
  final start = DateTime.now().microsecondsSinceEpoch;
  final binding = WidgetsFlutterBinding.ensureInitialized();
  Timer(const Duration(seconds: 15), () => exit(2));
  FlutterError.onError = (error) {
    FlutterError.presentError(error);
    exit(3);
  };
  final path = _SyntheticPath();
  PathProviderPlatform.instance = path;
  PackageInfo.setMockInitialValues(
    appName: 'Ginkgo',
    packageName: 'ginkgo.test',
    version: '0.1.0',
    buildNumber: '25',
    buildSignature: '',
  );
  schoolRules = const NativeSchoolRules();
  final gate = Completer<UpdateGate?>();
  final store = DisplayPreferencesFileStore();
  final preferences = AppPreferences(reader: store.read, writer: store.write);
  final hint = OfflineCacheStore.shared.readSessionHint();
  await Future.wait([
    preferences.restore(),
    RustLib.init(
      externalLibrary: ExternalLibrary.open(
        Platform.environment['GINKGO_HOST_BRIDGE']!,
      ),
    ),
  ]);
  if (await hint != null || preferences.readFailed) {
    throw StateError('Unexpected initial state');
  }
  final ready = DateTime.now().microsecondsSinceEpoch;
  final calls = path.calls;
  final frame = Completer<int>();
  binding.addTimingsCallback((frames) {
    if (!frame.isCompleted && frames.isNotEmpty) {
      frame.complete(
        frames.first.timestampInMicroseconds(FramePhase.rasterFinishWallTime),
      );
    }
  });
  runApp(
    GinkgoRoot(
      liveService: const DemoMirrorService(),
      preferences: preferences,
      loadUpdateGate: () => gate.future,
    ),
  );
  final raster = await frame.future;
  await Future<void>.delayed(const Duration(milliseconds: 350));
  Element? login;
  void find(Element e) {
    if (e.widget is LoginPage) {
      login = e;
      return;
    }
    e.visitChildren(find);
  }

  find(binding.rootElement!);
  if (login == null) throw StateError('Login page missing');
  final before = login!.widget;
  gate.complete(const UpdateGate(minBuild: 1));
  final idleMs = int.parse(Platform.environment['GINKGO_BENCH_IDLE_MS']!);
  await Future<void>.delayed(Duration(milliseconds: idleMs));
  if (!login!.mounted) throw StateError('Lost the login page');
  stdout.writeln(
    jsonEncode({
      'dart_us': start,
      'ready_us': ready,
      'raster_us': raster,
      'rss_bytes': ProcessInfo.currentRss,
      'peak_bytes': ProcessInfo.maxRss,
      'paths': calls,
      'gate_rebuilt': !identical(before, login!.widget),
    }),
  );
  await stdout.flush();
  exit(0);
}
