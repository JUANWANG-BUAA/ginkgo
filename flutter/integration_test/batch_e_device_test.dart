import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/infrastructure/checkin_qr_saver.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/widget_sync.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_page.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';

const _kOneByOnePngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await RustLib.init();
  });

  testWidgets('E1: Android ScheduleWidgetProvider handles v2 syncToday, syncWeek, and clear', (
    tester,
  ) async {
    await syncTodayScheduleWidget(
      const TodayResponse(
        date: '2026-12-03',
        courses: [
          TodayCourse(name: '软件体系结构', time: '08:00–09:35', place: '新主楼 G201'),
        ],
        fetchedAt: '2026-12-03T07:30:00+08:00',
      ),
    );
    await syncScheduleWeekWidget(
      const ScheduleResponse(
        termId: '20261',
        weekNumber: 14,
        terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
        weeks: [
          ScheduleWeek(
            number: 14,
            startDate: '2026-11-30',
            endDate: '2026-12-06',
            current: true,
          ),
        ],
        courses: [
          ScheduleCourse(
            id: 'c1',
            name: '操作系统',
            day: 5,
            startSection: 1,
            endSection: 2,
            place: '沙河 J3-102',
          ),
        ],
        exams: [],
      ),
    );
    await clearScheduleWidget();
  });

  testWidgets('E2: Android MediaStore saves distinct BYKC PNG via GalleryImageSaver', (
    tester,
  ) async {
    final png = Uint8List.fromList(base64Decode(_kOneByOnePngBase64));
    final status = await saveGalleryImagePng(
      png,
      fileName: 'ginkgo_bykc_qa_42_1.png',
      isCurrent: () => true,
    );
    expect(status, GalleryImageSaveStatus.savedToGallery);
  });

  testWidgets('E3/E6/E7: LocalFeatureFileStore atomic roundtrip and account isolation on Android', (
    tester,
  ) async {
    final store = LocalFeatureFileStore.shared;
    const accA = '__ginkgo_qa_batch_e_a__';
    const accB = '__ginkgo_qa_batch_e_b__';
    addTearDown(() async {
      for (final acc in [accA, accB]) {
        for (final ns in [
          kBykcFilterStoreNamespace,
          kCustomScheduleNamespace,
          kGradeBaselineNamespace,
        ]) {
          await store.delete(acc, ns);
        }
      }
    });

    await store.write(
      accA,
      kBykcFilterStoreNamespace,
      const BykcFilterState(
        campus: '沙河',
        signMode: BykcSignFilter.selfSignOnly,
      ).encode(),
    );
    await store.write(
      accB,
      kBykcFilterStoreNamespace,
      const BykcFilterState(campus: '学院路').encode(),
    );

    final restoredA = BykcFilterState.decode(
      await store.read(accA, kBykcFilterStoreNamespace),
    );
    final restoredB = BykcFilterState.decode(
      await store.read(accB, kBykcFilterStoreNamespace),
    );
    expect(restoredA.campus, '沙河');
    expect(restoredA.signMode, BykcSignFilter.selfSignOnly);
    expect(restoredB.campus, '学院路');
    expect(restoredB.signMode, BykcSignFilter.all);
  });

  testWidgets('E3/E5/E6: Real ARM64 Rust demo bridge renders BYKC filters, Grade simulator, and Schedule export', (
    tester,
  ) async {
    const demo = DemoMirrorService();

    // 1. BYKC multi-dimensional filter UI with real Rust demo bridge
    await tester.pumpWidget(
      CupertinoApp(
        home: BykcPage(
          demo: true,
          service: demo,
          scheduleService: demo,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bykc-filter-status')), findsOneWidget);
    expect(find.byKey(const Key('bykc-filter-sign')), findsOneWidget);

    // 2. Grades local GPA simulator with real Rust demo bridge
    await tester.pumpWidget(
      const CupertinoApp(
        home: GradesPage(service: demo),
      ),
    );
    await tester.pumpAndSettle();
    final simToggle = find.byKey(const Key('grades-simulator-toggle'));
    expect(simToggle, findsOneWidget);
    await tester.tap(simToggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('grade-sim-preset-picker')), findsOneWidget);
    expect(find.byKey(const Key('grade-sim-import-rule')), findsOneWidget);

    // 3. Schedule export sheet (.ics + WakeUp) with real Rust demo bridge
    await tester.pumpWidget(
      CupertinoApp(
        home: SchedulePage(
          service: demo,
          fileActions: PlatformActions(
            learningFileSaver: (file, isCurrent) async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final exportBtn = find.byKey(const Key('schedule-export-ics'));
    expect(exportBtn, findsOneWidget);
    await tester.tap(exportBtn);
    await tester.pumpAndSettle();
    expect(find.text('系统日历 (.ics)'), findsOneWidget);
    expect(find.text('WakeUp 兼容'), findsOneWidget);
  });
}
