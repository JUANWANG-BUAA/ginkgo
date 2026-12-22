import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/checkin_progress.dart';
import 'package:ginkgo_mirror/features/checkin/checkin_loading.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/mirror_service.dart';

class _ProgressService implements CheckInGateway {
  _ProgressService(this.read);

  final CheckinProgressRead read;
  int reads = 0;

  @override
  bool get isDemo => false;

  @override
  Future<CheckinProgressRead> checkinProgress() async {
    reads++;
    return read;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _CompleterProgressService implements CheckInGateway {
  final completer = Completer<CheckinProgressRead>();
  int reads = 0;

  @override
  bool get isDemo => false;

  @override
  Future<CheckinProgressRead> checkinProgress() {
    reads++;
    return completer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  testWidgets(
    'iClass progress keeps its label in the compact branded view, not a spinner',
    (tester) async {
      await tester.pumpWidget(
        ginkgoApp(
          home: const CheckInLoading(
            isDemo: true,
            service: DemoMirrorService(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(GinkgoLoadingView), findsOneWidget);
      final loading = tester.widget<GinkgoLoadingView>(
        find.byType(GinkgoLoadingView),
      );
      expect(loading.label, '正在读取 iClass 课程…');
      expect(loading.detail, isNull);
      expect(loading.compact, isTrue);
      expect(find.text('正在读取 iClass 课程…'), findsOneWidget);
      expect(
        tester.widget<GinkgoActivity>(find.byType(GinkgoActivity)).size,
        24,
      );
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('local progress polling updates the phase and elapsed seconds', (
    tester,
  ) async {
    final service = _ProgressService(
      CheckinProgressRead(
        data: CheckinProgressTelemetry(phase: 'courses', elapsedSeconds: 2),
      ),
    );
    await tester.pumpWidget(
      ginkgoApp(home: CheckInLoading(isDemo: false, service: service)),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final loading = tester.widget<GinkgoLoadingView>(
      find.byType(GinkgoLoadingView),
    );
    expect(loading.label, '正在读取当天课程…');
    expect(loading.detail, '已等待 2 秒');
    expect(service.reads, greaterThanOrEqualTo(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('reduced motion leaves the loading leaf static', (tester) async {
    await tester.pumpWidget(
      ginkgoApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const CheckInLoading(
              isDemo: true,
              service: DemoMirrorService(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(GinkgoLoadingView), findsOneWidget);
    expect(find.text('正在读取 iClass 课程…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'stale progress completion after service switch neither updates UI nor unlocks overlapping reads',
    (tester) async {
      final first = _CompleterProgressService();
      final second = _CompleterProgressService();

      await tester.pumpWidget(
        ginkgoApp(home: CheckInLoading(isDemo: false, service: first)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(first.reads, 1);

      // Switch service in-place while first.checkinProgress() is still pending.
      await tester.pumpWidget(
        ginkgoApp(home: CheckInLoading(isDemo: false, service: second)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(second.reads, 1);

      // Complete the stale first request; its finally must not reset `reading`
      // for the active second generation or overwrite UI telemetry.
      first.completer.complete(
        const CheckinProgressRead(
          data: CheckinProgressTelemetry(phase: 'appLogin', elapsedSeconds: 99),
        ),
      );
      await tester.pump();
      expect(find.text('正在建立 iClass 会话…'), findsNothing);
      expect(find.text('已等待 99 秒'), findsNothing);

      // Next periodic tick must still see reading==true for second and skip.
      await tester.pump(const Duration(seconds: 1));
      expect(second.reads, 1);

      second.completer.complete(
        const CheckinProgressRead(
          data: CheckinProgressTelemetry(phase: 'courses', elapsedSeconds: 4),
        ),
      );
      // The loading animation has settled. Flush the telemetry completion
      // and verify it schedules its own frame before rendering the result.
      await tester.idle();
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump();
      expect(find.text('正在读取当天课程…'), findsOneWidget);
      expect(find.text('已等待 4 秒'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
