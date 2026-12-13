import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/platform/android_qr_scanner.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';
import 'package:integration_test/integration_test.dart';

import 'support.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(() async => RustLib.init());

  testWidgets(
    'demo resolveLibraryQr resolves seat QR, ISBN, and unsupported over Android FFI',
    (tester) async {
      const demo = DemoMirrorService();

      final shortSeat = await demo.resolveLibraryQr(
        'https://booking.lib.buaa.edu.cn/reserve/s/8irDuP',
      );
      expect(shortSeat.failure, isNull);
      expect(shortSeat.kind, LibraryQrKind.librarySeat);
      expect(shortSeat.areaId, 'a1');
      expect(shortSeat.seatId, 's1');
      expect(shortSeat.slots, isNotEmpty);

      final directSeat = await demo.resolveLibraryQr(
        'https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=23&seat_id=5081&t=52111687924&m=1440',
      );
      expect(directSeat.failure, isNull);
      expect(directSeat.kind, LibraryQrKind.librarySeat);
      expect(directSeat.areaId, '23');
      expect(directSeat.seatId, '5081');

      final isbn = await demo.resolveLibraryQr('978-7-111-42190-0');
      expect(isbn.failure, isNull);
      expect(isbn.kind, LibraryQrKind.bookIsbn);
      expect(isbn.isbn, '9787111421900');

      final unsupported = await demo.resolveLibraryQr('https://evil.example/x');
      expect(unsupported.failure, isNull);
      expect(unsupported.kind, LibraryQrKind.unsupported);
    },
  );

  testWidgets(
    'Android library QR & ISBN entries and real camera scanner UI work without crash',
    (tester) async {
      await tester.pumpWidget(
        GinkgoApp(
          key: UniqueKey(),
          service: const DemoMirrorService(),
          platformActions: const PlatformActions(qrScanner: scanAndroidQrCode),
        ),
      );
      await settle(tester, frames: 30);

      await tapTab(tester, '图书馆');
      await settle(tester, frames: 20);
      expect(find.byKey(const Key('library-qr-scan')), findsOneWidget);

      await tester.tap(find.byKey(const Key('library-qr-scan')));
      await settle(tester, frames: 30);
      expect(find.text('扫一扫'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.xmark));
      await settle(tester, frames: 20);
      expect(find.byKey(const Key('library-qr-scan')), findsOneWidget);

      await tester.tap(find.byKey(const Key('library-books')));
      await settle(tester, frames: 20);
      expect(find.byKey(const Key('library-books-scan')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
