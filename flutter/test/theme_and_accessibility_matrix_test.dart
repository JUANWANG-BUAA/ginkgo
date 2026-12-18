@Tags(['a11y', 'widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/student_service_links.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/campus_card/campus_card_page.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/features/library/library_page.dart';
import 'package:ginkgo_mirror/features/notices/notices_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/features/settings/settings_page.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/workspace/more_page.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

import 'platform_actions_fake.dart';
import 'test_harness.dart';

class _FakeOfficialLinks implements StudentServiceLinksGateway {
  const _FakeOfficialLinks();

  @override
  String? studentServiceUrl(String serviceId) => 'https://print.lib.buaa.edu.cn/';
}

void main() {
  const demo = DemoMirrorService();
  const fakeLinks = _FakeOfficialLinks();

  group('Dark Mode Dynamic-Color & Contrast Audit', () {
    final pages = <String, Widget Function()>{
      'TodayPage': () => TodayPage(
        service: demo,
        fileActions: platformActions,
        accountId: 'synthetic-a11y',
        now: () => DateTime.utc(2026, 10, 22, 1, 40),
      ),
      'SchedulePage': () => const SchedulePage(service: demo),
      'HomeworkPage': () => HomeworkPage(
        service: demo,
        fileActions: platformActions,
      ),
      'LibraryPage': () => const LibraryPage(service: demo),
      'CloudPrintPage': () => CloudPrintPage(
        gateway: demo,
        officialLinks: fakeLinks,
        platformActions: PlatformActions(
          cloudPrintFilesPicker: () async => const [],
        ),
      ),
      'BhpanPage': () => BhpanPage(
        gateway: demo,
        officialLinks: fakeLinks,
        isDemo: true,
      ),
      'NoticesPage': () => const NoticesPage(service: demo),
      'CampusCardPage': () => const CampusCardPage(gateway: demo),
      'MorePage': () => MorePage(
        service: demo,
        platformActions: platformActions,
        destinations: workspaceDestinations,
        onSignOut: () async {},
        openFeature: (_) {},
      ),
      'SettingsPage': () => SettingsPage(
        service: demo,
        maintenance: null,
        onSignOut: () async {},
      ),
      'LoginPage': () => LoginPage(
        service: demo,
        onSignedIn: (_) {},
        onDemo: () {},
      ),
    };

    for (final entry in pages.entries) {
      testWidgets('${entry.key} resolves all text colors safely in Dark Mode', (
        tester,
      ) async {
        await pumpGinkgoPage(
          tester,
          brightness: Brightness.dark,
          home: entry.value(),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: entry.key);
        expectDarkModeTextResolved(tester, page: entry.key);
      });
    }
  });

  group('Flutter Official Accessibility Guidelines (Labeled Tap Targets)', () {
    final a11yPages = <String, Widget Function()>{
      'CloudPrintPage': () => CloudPrintPage(
        gateway: demo,
        officialLinks: fakeLinks,
        platformActions: PlatformActions(
          cloudPrintFilesPicker: () async => const [],
        ),
      ),
      'BhpanPage': () => BhpanPage(
        gateway: demo,
        officialLinks: fakeLinks,
        isDemo: true,
      ),
      'NoticesPage': () => const NoticesPage(service: demo),
      'CampusCardPage': () => const CampusCardPage(gateway: demo),
      'LoginPage': () => LoginPage(
        service: demo,
        onSignedIn: (_) {},
        onDemo: () {},
      ),
    };

    for (final entry in a11yPages.entries) {
      testWidgets('${entry.key} meets labeled tap-target guidelines', (
        tester,
      ) async {
        await pumpGinkgoPage(
          tester,
          brightness: Brightness.light,
          home: entry.value(),
        );
        await tester.pumpAndSettle();
        await expectMeetsFlutterAccessibilityGuidelines(
          tester,
          checkTapTargets: false,
          checkLabeledTapTargets: true,
        );
      });
    }
  });

  group('Compact 320dp + 1.6x Large Text Dark Mode Overflow Sweep', () {
    final compactPages = <String, Widget Function()>{
      'CloudPrintPage': () => CloudPrintPage(
        gateway: demo,
        officialLinks: fakeLinks,
        platformActions: PlatformActions(
          cloudPrintFilesPicker: () async => const [],
        ),
      ),
      'BhpanPage': () => BhpanPage(
        gateway: demo,
        officialLinks: fakeLinks,
        isDemo: true,
      ),
      'NoticesPage': () => const NoticesPage(service: demo),
      'CampusCardPage': () => const CampusCardPage(gateway: demo),
      'MorePage': () => MorePage(
        service: demo,
        platformActions: const PlatformActions(),
        destinations: workspaceDestinations,
        onSignOut: () async {},
        openFeature: (_) {},
      ),
      'SettingsPage': () => SettingsPage(
        service: demo,
        maintenance: null,
        onSignOut: () async {},
      ),
    };

    for (final entry in compactPages.entries) {
      testWidgets('${entry.key} renders at 320dp / 1.6x dark without overflow', (
        tester,
      ) async {
        await pumpGinkgoPage(
          tester,
          brightness: Brightness.dark,
          textScale: 1.6,
          viewport: GinkgoTestViewports.compactPhone,
          home: entry.value(),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: entry.key);
        expectDarkModeTextResolved(tester, page: '${entry.key} 320dp 1.6x');
      });
    }
  });
}
