@Tags(['widget'])
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_preview_sheet.dart';

const _next = Key('cloud-print-preview-next');
const _prev = Key('cloud-print-preview-prev');
const _close = Key('cloud-print-preview-close');
const _pageBytes = 768 * 1024 * 4;

class _Pages extends Fake implements CloudPrintGateway {
  _Pages(this.images);
  final List<Uint8List> images;
  final calls = <int>[];
  Completer<CloudPrintPreviewRead>? blocked;

  @override
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  }) async {
    calls.add(page);
    return blocked?.future ?? CloudPrintPreviewRead(pngBytes: images[page - 1]);
  }
}

Future<Uint8List> _png(int i) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(ui.Color(0xff003300 + i), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(768, 1024);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Future<void> _open(
  WidgetTester tester,
  _Pages gateway, {
  Uint8List? shared,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: CupertinoPageScaffold(
        child: Builder(
          builder: (context) => Column(
            children: [
              if (shared != null) Image.memory(shared, height: 50),
              CupertinoButton(
                onPressed: () => showCloudPrintPreviewSheet(
                  context: context,
                  gateway: gateway,
                  job: CloudPrintJob(
                    id: 'fixture',
                    name: '合成文档.pdf',
                    date: '2026-12-26',
                    time: '10:00:00',
                    rawCreateTime: '100000',
                    pages: gateway.images.length,
                    copies: 1,
                  ),
                ),
                child: const Text('预览'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('预览'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key target) async {
  await tester.tap(find.byKey(target));
  await tester.pumpAndSettle();
}

// Decode the next real PNG outside the fake test clock. The pump releases
// precacheImage's transient listener before the preview acquires the page.
Future<void> _decode(WidgetTester tester, Uint8List bytes) async {
  final context = tester.element(find.byType(CupertinoPageScaffold).first);
  await tester.runAsync(() => precacheImage(MemoryImage(bytes), context));
  await tester.pump();
}

void main() {
  final cache = TestWidgetsFlutterBinding.ensureInitialized().imageCache;
  late List<Uint8List> pages;
  setUpAll(() async {
    pages = [for (var i = 0; i < 7; i++) await _png(i)];
  });

  testWidgets('only the current print preview stays in the image cache', (
    tester,
  ) async {
    final gateway = _Pages(pages.take(6).toList());
    await tester.pumpWidget(
      const CupertinoApp(home: CupertinoPageScaffold(child: SizedBox())),
    );
    await _decode(tester, pages.last);
    final baseline = cache.currentSizeBytes;
    expect(cache.statusForKey(MemoryImage(pages.last)).keepAlive, isTrue);
    final sizes = <int>[];
    for (var page = 0; page < gateway.images.length; page++) {
      await _decode(tester, pages[page]);
      if (page == 0) {
        await _open(tester, gateway);
      } else {
        await _tap(tester, _next);
      }
      expect(cache.statusForKey(MemoryImage(pages[page])).live, isTrue);
      sizes.add(cache.currentSizeBytes - baseline);
    }
    await _tap(tester, _close);
    final after = cache.currentSizeBytes - baseline;
    expect(gateway.calls, [1, 2, 3, 4, 5, 6]);
    expect(sizes, everyElement(_pageBytes));
    expect(after, 0);
    expect(cache.statusForKey(MemoryImage(pages.last)).keepAlive, isTrue);
    for (final bytes in gateway.images) {
      expect(cache.statusForKey(MemoryImage(bytes)).untracked, isTrue);
    }
  });

  testWidgets(
    'overlapping A B A transitions and shared bytes keep active listeners',
    (tester) async {
      final a = pages.first;
      final b = pages[1];
      final gateway = _Pages([a, b, b]);
      await tester.pumpWidget(
        const CupertinoApp(home: CupertinoPageScaffold(child: SizedBox())),
      );
      await _decode(tester, a);
      await _decode(tester, b);
      await _open(tester, gateway, shared: a);
      await tester.tap(find.byKey(_next));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(find.byKey(_prev));
      await tester.pumpAndSettle();
      expect(gateway.calls, [1, 2, 1]);
      expect(cache.statusForKey(MemoryImage(a)).live, isTrue);
      expect(cache.statusForKey(MemoryImage(b)).untracked, isTrue);
      await _decode(tester, b);
      await _tap(tester, _next);
      await _tap(tester, _next);
      expect(cache.statusForKey(MemoryImage(b)).live, isTrue);
      await _tap(tester, _close);
      expect(cache.statusForKey(MemoryImage(b)).untracked, isTrue);
      expect(cache.statusForKey(MemoryImage(a)).live, isTrue);
      expect(cache.statusForKey(MemoryImage(a)).keepAlive, isTrue);
    },
  );

  testWidgets(
    'failed and dismissed loads release previous preview and reject late bytes',
    (tester) async {
      final gateway = _Pages(pages);
      await tester.pumpWidget(
        const CupertinoApp(home: CupertinoPageScaffold(child: SizedBox())),
      );
      await _decode(tester, pages.first);
      await _open(tester, gateway);
      final failure = gateway.blocked = Completer<CloudPrintPreviewRead>();
      await tester.tap(find.byKey(_next));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(cache.statusForKey(MemoryImage(pages.first)).untracked, isTrue);
      failure.complete(
        const CloudPrintPreviewRead(failure: FailureCode.serviceUnavailable),
      );
      await tester.pumpAndSettle();
      expect(find.text('页面预览读取失败'), findsOneWidget);
      final late = gateway.blocked = Completer<CloudPrintPreviewRead>();
      await tester.tap(find.text('重试'));
      await tester.pump();
      await _tap(tester, _close);
      late.complete(CloudPrintPreviewRead(pngBytes: pages[1]));
      await tester.pumpAndSettle();
      expect(gateway.calls, [1, 2, 2]);
      expect(cache.statusForKey(MemoryImage(pages[1])).untracked, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a concurrent image still receives a pending decode after the preview closes',
    (tester) async {
      final bytes = pages.first;
      final key = MemoryImage(bytes);
      final decoded = Completer<ImageInfo>();
      cache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(decoded.future),
      );
      await _open(tester, _Pages([bytes]), shared: bytes);
      expect(cache.statusForKey(key).pending, isTrue);
      await _tap(tester, _close);
      expect(cache.statusForKey(key).live, isTrue);
      final image = await tester.runAsync(() => createTestImage(cache: false));
      decoded.complete(ImageInfo(image: image!));
      await tester.pumpAndSettle();
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      await tester.pumpWidget(const SizedBox());
      expect(cache.statusForKey(key).untracked, isTrue);
    },
  );
}
