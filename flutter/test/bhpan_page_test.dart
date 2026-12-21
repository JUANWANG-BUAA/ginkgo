@Tags(['widget', 'a11y'])
library;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/student_service_links.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';

import 'test_harness.dart';

class _FakeOfficialLinks implements StudentServiceLinksGateway {
  const _FakeOfficialLinks();

  @override
  String? studentServiceUrl(String serviceId) => switch (serviceId) {
    kBhpanOfficialServiceId => 'https://bhpan.buaa.edu.cn/anyshare/zh-cn/portal',
    _ => 'https://print.lib.buaa.edu.cn/client/new/cprintPc/cprint.html',
  };
}

class _FreshDemoBhpan with DemoBhpan {}

class _NonDemoGateway with DemoBhpan {
  @override
  bool get isSyntheticDemo => false;
}

class _NoDownloadShareGateway with DemoBhpan {
  @override
  Future<BhpanShareOpenRead> openBhpanShare({
    required String shareId,
    String? password,
  }) async => const BhpanShareOpenRead(
    share: BhpanReceivedShare(
      shareId: 'VIEWONLY',
      title: '仅预览受限分享',
      root: BhpanItem(
        id: 'gns://demo-share-03/file',
        name: '机密讲义.pdf',
        kind: BhpanItemKind.file,
        sizeBytes: 2048,
        scope: BhpanScope.receivedShare,
      ),
      canDownload: false,
      canUpload: false,
      canSave: false,
      passwordRequired: false,
    ),
  );
}

Future<void> _tapScrollable(WidgetTester tester, Finder finder) async {
  final scroll = find.byKey(const Key('bhpan-scroll'));
  for (var i = 0; i < 16; i++) {
    if (finder.evaluate().isNotEmpty) {
      final dy = tester.getCenter(finder.first).dy;
      if (dy >= 100 && dy <= 760) break;
      await tester.drag(
        scroll,
        Offset(0, dy > 760 ? -240 : 240),
      );
      await tester.pumpAndSettle();
    } else {
      await tester.drag(scroll, const Offset(0, -240));
      await tester.pumpAndSettle();
    }
  }
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  const fakeLinks = _FakeOfficialLinks();

  group('BhpanPage interactive workflows', () {
    testWidgets('renders quota, navigates folders/breadcrumbs, creates folder, and simulates fast upload', (
      tester,
    ) async {
      final gateway = _FreshDemoBhpan();
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(
          gateway: gateway,
          officialLinks: fakeLinks,
          isDemo: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('北航云盘'), findsWidgets);
      expect(find.byKey(const Key('bhpan-demo-banner')), findsOneWidget);
      expect(find.byKey(const Key('bhpan-quota-card')), findsOneWidget);
      expect(find.text('课程资料'), findsOneWidget);
      expect(find.text('2026秋季选课与实验指南.pdf'), findsOneWidget);

      // Drill down into 课程资料 -> 空气动力学, then navigate back via breadcrumb.
      await _tapScrollable(tester, find.text('课程资料'));
      expect(find.text('空气动力学'), findsOneWidget);

      await _tapScrollable(tester, find.text('空气动力学'));
      expect(find.text('第3章_机翼升力理论.pdf'), findsOneWidget);

      await _tapScrollable(tester, find.byKey(const Key('bhpan-crumb-0')));
      expect(find.text('2026秋季选课与实验指南.pdf'), findsOneWidget);

      // New folder dialog validates illegal name inline before allowing creation.
      await _tapScrollable(tester, find.byKey(const Key('bhpan-mkdir-button')));

      await tester.enterText(find.byKey(const Key('bhpan-name-input')), 'bad/dir');
      await tester.tap(find.byKey(const Key('bhpan-name-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bhpan-name-error')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('bhpan-name-input')),
        '仿真实验归档',
      );
      await tester.tap(find.byKey(const Key('bhpan-name-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('仿真实验归档'), findsOneWidget);
      expect(find.byKey(const Key('bhpan-mutation-banner')), findsOneWidget);

      // Synthetic fast upload flow.
      await _tapScrollable(tester, find.byKey(const Key('bhpan-upload-button')));
      await tester.tap(find.byKey(const Key('bhpan-upload-demo-fast')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bhpan-transfer-banner')), findsOneWidget);
      expect(find.text('秒传测试讲义.pdf'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('supports full-disk search and received share link open + save to personal', (
      tester,
    ) async {
      final gateway = _FreshDemoBhpan();
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(
          gateway: gateway,
          officialLinks: fakeLinks,
          isDemo: true,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to 全盘搜索 tab and search.
      await tester.tap(find.text('全盘搜索'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bhpan-search-sample-复习')));
      await tester.pumpAndSettle();
      expect(find.text('数值分析期末复习提纲.pdf'), findsOneWidget);

      // Switch to 打开分享 tab and test password-protected DEMO02 via sample message.
      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('bhpan-share-sample-demo02')),
      );
      await tester.tap(find.byKey(const Key('bhpan-share-sample-demo02')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bhpan-active-share-card')), findsOneWidget);
      expect(find.text('允许上传'), findsOneWidget);
      expect(find.text('作业提交规范说明.pdf'), findsOneWidget);

      // Save entire share to personal root.
      await tester.ensureVisible(find.byKey(const Key('bhpan-share-save-root')));
      await tester.tap(find.byKey(const Key('bhpan-share-save-root')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bhpan-dest-gns://demo-personal')));
      await tester.pumpAndSettle();
      expect(find.textContaining('已另存到'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hands off printable files directly to CloudPrintPage and omits action for unsupported files', (
      tester,
    ) async {
      final gateway = _FreshDemoBhpan();
      const demo = DemoMirrorService();
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(
          gateway: gateway,
          officialLinks: fakeLinks,
          isDemo: true,
          onSendToCloudPrint: (ctx, file) => Navigator.of(ctx).push(
            CupertinoPageRoute<void>(
              builder: (_) => CloudPrintPage(
                gateway: demo,
                officialLinks: fakeLinks,
                platformActions: PlatformActions(
                  cloudPrintFilesPicker: () async => const <XFile>[],
                ),
                initialFiles: [file],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Non-printable 128 MiB tar.gz must NOT show "发送到图书馆云打印".
      await _tapScrollable(
        tester,
        find.byKey(const ValueKey('bhpan-more-gns://demo-personal/dataset')),
      );
      expect(find.byKey(const Key('bhpan-action-cloud-print')), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      // Printable PDF shows "发送到图书馆云打印" and opens CloudPrintPage pre-staged.
      await _tapScrollable(
        tester,
        find.byKey(const ValueKey('bhpan-more-gns://demo-personal/guide')),
      );
      expect(find.byKey(const Key('bhpan-action-cloud-print')), findsOneWidget);
      await tester.tap(find.byKey(const Key('bhpan-action-cloud-print')));
      await tester.pumpAndSettle();

      expect(find.text('图书馆云打印'), findsWidgets);
      expect(find.text('2026秋季选课与实验指南.pdf'), findsOneWidget);
      expect(find.text('1 个'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('enforces Direct-only guard under WebVPN while keeping share tab accessible', (
      tester,
    ) async {
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(
          gateway: _NonDemoGateway(),
          officialLinks: fakeLinks,
          route: RouteChoice.webVpn,
          isDemo: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bhpan-webvpn-blocked')), findsOneWidget);
      expect(find.text('北航云盘暂仅支持直连模式'), findsOneWidget);

      // Share link tab remains usable even when personal library is WebVPN-gated,
      // while personal-library save actions are hidden and share refresh stays enabled.
      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bhpan-share-link-input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('bhpan-share-link-input')),
        'DEMO01',
      );
      await tester.tap(find.byKey(const Key('bhpan-share-open-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bhpan-active-share-card')), findsOneWidget);
      expect(find.byKey(const Key('bhpan-share-save-root')), findsNothing);
      expect(
        find.byKey(const Key('bhpan-share-save-webvpn-note')),
        findsOneWidget,
      );
      // Item action sheet under WebVPN must omit save-to-personal too.
      await _tapScrollable(
        tester,
        find.byKey(const ValueKey('bhpan-more-gns://share-demo01/exam')),
      );
      expect(find.byKey(const Key('bhpan-action-save-share')), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'enforces canDownload=false on received shares and clears local filter on folder navigation',
      (tester) async {
        await pumpGinkgoPage(
          tester,
          home: BhpanPage(
            gateway: _NoDownloadShareGateway(),
            officialLinks: fakeLinks,
            isDemo: true,
            onSendToCloudPrint: (_, _) async {},
          ),
        );
        await tester.pumpAndSettle();

        // Enter local filter, then clear and enter subfolder -> filter box clears.
        await tester.enterText(find.byKey(const Key('bhpan-local-filter')), '课程');
        await tester.pumpAndSettle();
        await _tapScrollable(tester, find.text('课程资料'));
        final filterField = tester.widget<CupertinoSearchTextField>(
          find.byKey(const Key('bhpan-local-filter')),
        );
        expect(filterField.controller?.text, isEmpty);

        // Open canDownload=false share and verify download & cloud-print actions are hidden.
        await tester.tap(find.text('打开分享'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('bhpan-share-link-input')),
          'VIEWONLY',
        );
        await tester.tap(find.byKey(const Key('bhpan-share-open-button')));
        await tester.pumpAndSettle();
        await _tapScrollable(
          tester,
          find.byKey(const ValueKey('bhpan-more-gns://demo-share-03/file')),
        );
        expect(find.byKey(const Key('bhpan-action-download')), findsNothing);
        expect(find.byKey(const Key('bhpan-action-cloud-print')), findsNothing);
        expect(find.byKey(const Key('bhpan-action-details')), findsOneWidget);
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('BhpanPage dark mode, TalkBack a11y, and 320dp 1.6x layout matrix', () {
    testWidgets('passes dark-mode text resolution and labeledTapTargetGuideline across all 3 tabs', (
      tester,
    ) async {
      final gateway = _FreshDemoBhpan();
      await pumpGinkgoPage(
        tester,
        brightness: Brightness.dark,
        home: BhpanPage(
          gateway: gateway,
          officialLinks: fakeLinks,
          isDemo: true,
        ),
      );
      await tester.pumpAndSettle();
      expectDarkModeTextResolved(tester, page: 'BhpanPage files dark');
      await expectMeetsFlutterAccessibilityGuidelines(
        tester,
        checkTapTargets: false,
        checkLabeledTapTargets: true,
      );

      await tester.tap(find.text('全盘搜索'));
      await tester.pumpAndSettle();
      expectDarkModeTextResolved(tester, page: 'BhpanPage search dark');
      await expectMeetsFlutterAccessibilityGuidelines(
        tester,
        checkTapTargets: false,
        checkLabeledTapTargets: true,
      );

      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      expectDarkModeTextResolved(tester, page: 'BhpanPage share dark');
      await expectMeetsFlutterAccessibilityGuidelines(
        tester,
        checkTapTargets: false,
        checkLabeledTapTargets: true,
      );
    });

    testWidgets('renders cleanly at 320dp / 1.6x large text in Dark Mode without overflow', (
      tester,
    ) async {
      final gateway = _FreshDemoBhpan();
      await pumpGinkgoPage(
        tester,
        brightness: Brightness.dark,
        textScale: 1.6,
        viewport: GinkgoTestViewports.compactPhone,
        home: BhpanPage(
          gateway: gateway,
          officialLinks: fakeLinks,
          isDemo: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectDarkModeTextResolved(tester, page: 'BhpanPage 320dp 1.6x files');

      // At 1.6x text scale, GinkgoSegmentedControl falls back to ApplePickerTile.
      await tester.tap(find.byKey(const Key('bhpan-tab-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全盘搜索'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('bhpan-tab-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
