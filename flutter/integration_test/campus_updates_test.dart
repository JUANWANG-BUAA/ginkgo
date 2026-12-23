import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/src/rust/api/live/exercise.dart' as live;
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

import 'support.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  setUpAll(() async {
    await RustLib.init();
  });
  Widget page(String id, MirrorService service) {
    final context = WorkspaceContext(
      service: service,
      platformActions: platformActions,
      mobile: true,
      openFeature: (_) {},
      openSettings: () {},
    );
    return destinationById(id)!.build(context);
  }

  testWidgets(
    'exercise route uses synthetic counts and rejects an unbound read',
    (tester) async {
      const service = DemoMirrorService();
      await tester.pumpWidget(ginkgoApp(home: page('exercise', service)));
      await settle(tester);
      expect(find.text('31 次'), findsOneWidget);
      expect(find.text('18 次'), findsOneWidget);
      expect(find.byKey(const Key('official-exercise')), findsNothing);
      final read = await live.loadExerciseCounts(expectedAccount: '');
      expect(read.data, isNull);
      expect(read.failure, isNotNull);
    },
  );

  testWidgets('public notice boards cross native FFI without login', (
    tester,
  ) async {
    const service = NativeMirrorService();
    for (final board in NoticeBoard.values) {
      final read = board == NoticeBoard.news
          ? await service.notices()
          : await service.departmentNotices(board);
      expect(read.failure, isNull, reason: board.name);
      expect(read.data, isNotEmpty, reason: board.name);
      expect(
        read.data!.every(
          (item) =>
              Uri.parse(item.url).scheme == 'https' && item.title.isNotEmpty,
        ),
        isTrue,
      );
    }
    await tester.pumpWidget(ginkgoApp(home: page('notices', service)));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('notice-filter-academic')));
    await settle(tester);
    expect(find.textContaining('教务部 · '), findsWidgets);
  }, skip: !const bool.fromEnvironment('GINKGO_MANUAL_LIVE_NETWORK'));
}
