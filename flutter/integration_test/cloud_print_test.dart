import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

import 'support.dart' show settle;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await RustLib.init();
  });

  testWidgets(
    'demo cloud print crosses FFI for queue, preview PNG, stations, and themes',
    (tester) async {
      const demo = DemoMirrorService();
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey('cloud-print-app-${brightness.name}'),
            child: ginkgoApp(
              brightness: brightness,
              home: CloudPrintPage(
                key: ValueKey('cloud-print-${brightness.name}'),
                gateway: demo,
                officialLinks: demo,
                platformActions: PlatformActions(
                  cloudPrintFilesPicker: () async => const [],
                ),
              ),
            ),
          ),
        );
        await settle(tester, frames: 12);

        expect(find.text('图书馆云打印'), findsWidgets);
        expect(find.textContaining('合成实验报告.pdf'), findsOneWidget);
        expect(find.text('打开图书馆云打印官网'), findsOneWidget);

        // Open page preview sheet and confirm the synthetic A4 preview decodes.
        final previewJobRow = find.byKey(const Key('cloud-print-job-90001'));
        await tester.ensureVisible(previewJobRow);
        await settle(tester, frames: 4);
        await tester.tap(previewJobRow);
        await settle(tester, frames: 10);
        expect(find.textContaining('第 1 / 3 页'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        await tester.tap(find.byKey(const Key('cloud-print-preview-close')));
        await settle(tester, frames: 8);

        // Switch to print stations segment and verify campus grouping.
        await tester.tap(find.text('打印点状态'));
        await settle(tester, frames: 12);
        expect(find.textContaining('学院路'), findsWidgets);
        expect(tester.takeException(), isNull, reason: brightness.name);
      }
    },
  );
}
