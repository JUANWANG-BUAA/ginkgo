import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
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
    'demo bhpan exercises files, search, received share, and cloud-print handoff in light and dark themes',
    (tester) async {
      for (final brightness in Brightness.values) {
        final demo = DemoMirrorService();
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey('bhpan-app-${brightness.name}'),
            child: ginkgoApp(
              brightness: brightness,
              home: BhpanPage(
                key: ValueKey('bhpan-${brightness.name}'),
                gateway: demo,
                officialLinks: demo,
                isDemo: true,
                platformActions: PlatformActions(
                  cloudPrintFilesPicker: () async => const <XFile>[],
                ),
                onSendToCloudPrint: (ctx, file) => Navigator.of(ctx).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => CloudPrintPage(
                      gateway: demo,
                      officialLinks: demo,
                      platformActions: PlatformActions(
                        cloudPrintFilesPicker: () async => const <XFile>[],
                      ),
                      initialFiles: [file],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await settle(tester, frames: 12);

        expect(find.text('北航云盘'), findsWidgets);
        expect(find.byKey(const Key('bhpan-quota-card')), findsOneWidget);
        expect(find.text('课程资料'), findsOneWidget);

        // Full-disk search tab.
        await tester.tap(find.text('全盘搜索'));
        await settle(tester, frames: 8);
        await tester.tap(find.byKey(const Key('bhpan-search-sample-复习')));
        await settle(tester, frames: 8);
        expect(find.text('数值分析期末复习提纲.pdf'), findsOneWidget);

        // Received share tab with extracted password.
        await tester.tap(find.text('打开分享'));
        await settle(tester, frames: 8);
        final sampleBtn = find.byKey(const Key('bhpan-share-sample-demo02'));
        await tester.ensureVisible(sampleBtn);
        await settle(tester, frames: 4);
        await tester.tap(sampleBtn);
        await settle(tester, frames: 8);
        expect(find.text('作业提交规范说明.pdf'), findsOneWidget);

        // Return to Files tab and verify Cloud Print handoff.
        await tester.tap(find.text('文件'));
        await settle(tester, frames: 8);
        final scroll = find.byKey(const Key('bhpan-scroll'));
        final pdfMore = find.byKey(
          const ValueKey('bhpan-more-gns://demo-personal/guide'),
        );
        for (var i = 0; i < 12; i++) {
          if (pdfMore.evaluate().isNotEmpty) {
            final dy = tester.getCenter(pdfMore.first).dy;
            if (dy >= 100 && dy <= 700) break;
            await tester.drag(scroll, Offset(0, dy > 700 ? -220 : 220));
            await settle(tester, frames: 4);
          } else {
            await tester.drag(scroll, const Offset(0, -220));
            await settle(tester, frames: 4);
          }
        }
        await tester.tap(pdfMore.first);
        await settle(tester, frames: 8);
        await tester.tap(find.byKey(const Key('bhpan-action-cloud-print')));
        await settle(tester, frames: 12);
        expect(find.text('图书馆云打印'), findsWidgets);
        expect(find.text('2026秋季选课与实验指南.pdf'), findsOneWidget);

        expect(tester.takeException(), isNull, reason: brightness.name);
      }
    },
  );
}
