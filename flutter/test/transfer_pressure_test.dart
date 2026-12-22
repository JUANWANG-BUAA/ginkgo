@Tags(['unit', 'widget'])
library;

import 'dart:io';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/upload_file.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_transfer_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_cloud_print.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/main.dart' show ginkgoApp;
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

import 'test_harness.dart';

const _stress = bool.fromEnvironment('GINKGO_STRESS');
const _mib = 1024 * 1024;
const _printSize = _stress ? kCloudPrintMaxBytes : 128 * 1024;
const _driveSize = _stress ? kBhpanSingleUploadMaxBytes : 256 * 1024;
void _sample(String stage) {
  if (_stress) {
    debugPrintSynchronously(
      'PRESSURE $stage rssMiB=${ProcessInfo.currentRss ~/ _mib} peakMiB=${ProcessInfo.maxRss ~/ _mib}',
    );
  }
}

class _Printer with DemoCloudPrint {
  int active = 0;
  int peak = 0;
  int sent = 0;
  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) async {
    active++;
    if (active > peak) peak = active;
    await Future<void>.delayed(const Duration(milliseconds: 2));
    if (bytes.length != _printSize || bytes.first != 37 || bytes.last != 127) {
      throw StateError('上传内容不完整');
    }
    sent++;
    active--;
    _sample('print-$sent');
    return const MutationResponse(state: 'accepted', message: '已接收');
  }
}

Future<XFile> _file(Directory directory, String name, int size) async {
  final path = '${directory.path}${Platform.pathSeparator}$name';
  final fp = await File(path).open(mode: FileMode.write);
  try {
    await fp.writeByte(37);
    await fp.setPosition(size - 1);
    await fp.writeByte(127);
  } finally {
    await fp.close();
  }
  return XFile(path);
}

void main() {
  const demo = DemoMirrorService();
  final native = Platform.environment['GINKGO_HOST_BRIDGE'];
  if (native != null) {
    setUpAll(() async {
      await RustLib.init(externalLibrary: ExternalLibrary.open(native));
      expect((await demo.today()).courses, isNotEmpty);
    });
  }

  test('单批十份打印文件串行处理、云盘上限和超限文件', () async {
    final directory = await Directory.systemTemp.createTemp('ginkgo-pressure-');
    addTearDown(() async => directory.delete(recursive: true));
    final printer = _Printer();
    final controller = CloudPrintController(printer);
    addTearDown(controller.dispose);
    final files = [
      for (var i = 0; i < kCloudPrintMaxBatchFiles; i++)
        await _file(directory, 'doc-$i.pdf', _printSize),
    ];
    _sample('before');
    await controller.addPickedFiles(files);
    _sample('selected');
    expect(controller.validSelectedFiles, hasLength(10));
    await Future.wait([
      controller.submitSelectedUploads(),
      controller.submitSelectedUploads(),
    ]);
    expect(printer.peak, 1);
    expect(printer.sent, 10);
    expect(controller.selectedFiles, isEmpty);
    final oversized = await _file(
      directory,
      'large.pdf',
      kBhpanSingleUploadMaxBytes + 1,
    );
    expect((await readBhpanLocalUpload(oversized)).bytes, isNull);
    final single = await _file(directory, 'drive.pdf', _driveSize);
    final transfer = await readBhpanLocalUpload(single);
    expect(transfer.bytes, hasLength(_driveSize));
    expect(transfer.bytes!.last, 127);
    _sample('drive');
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('云盘直接交给云打印的内存文件无需再复制正文', () async {
    final data = Uint8List(_printSize);
    final file = InMemoryUpload('test.pdf', data);
    final bytes = await readConfirmedUpload(
      file,
      size: data.length,
      limit: kCloudPrintMaxBytes,
      isCurrent: () => true,
    );
    expect(identical(bytes, data), isTrue);
  });

  testWidgets(
    '工作台反复切换云盘和打印页，进入后台再恢复，无残留加载或异常',
    (tester) async {
      final desktop = defaultTargetPlatform == TargetPlatform.macOS;
      configureTestViewport(
        tester,
        size: desktop
            ? GinkgoTestViewports.desktop
            : GinkgoTestViewports.standardPhone,
      );
      const count = _stress
          ? int.fromEnvironment('GINKGO_PAGE_CYCLES', defaultValue: 600)
          : 8;
      expect(count, greaterThanOrEqualTo(8));
      for (var i = 0; i < count; i++) {
        final drive = i.isEven;
        await tester.pumpWidget(
          ginkgoApp(
            home: drive
                ? const BhpanPage(gateway: demo, isDemo: true)
                : const CloudPrintPage(gateway: demo, isDemo: true),
          ),
        );
        await tester.pumpAndSettle();
        // pumpAndSettle advances the fake clock. Platform text input messages
        // also need a turn of the host event loop after a route is disposed.
        if (_stress) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();
        }
        expect(find.byType(drive ? BhpanPage : CloudPrintPage), findsOneWidget);
        expect(find.byType(drive ? CloudPrintPage : BhpanPage), findsNothing);
        if (i % 20 == 7) {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          tester.binding.handleMemoryPressure();
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        if (i % 100 == 99) _sample('${defaultTargetPlatform.name}-${i + 1}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.android,
    }),
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
