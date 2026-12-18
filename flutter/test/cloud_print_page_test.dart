import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

final Uint8List _validPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakeOfficialLinks implements StudentServiceLinksGateway {
  @override
  String? studentServiceUrl(String id) =>
      id == kCloudPrintOfficialServiceId
          ? 'https://print.lib.buaa.edu.cn/client/new/cprintPc/cprint.html'
          : null;
}

class _FakeCloudPrintGateway implements CloudPrintGateway {
  _FakeCloudPrintGateway({
    this.jobsHandler,
    this.previewHandler,
    this.stationsHandler,
    this.uploadHandler,
    this.deleteHandler,
  });

  Future<CloudPrintJobsRead> Function()? jobsHandler;
  Future<CloudPrintPreviewRead> Function(
    String jobId,
    String rawCreateTime,
    int page,
  )?
  previewHandler;
  Future<CloudPrintStationsRead> Function()? stationsHandler;
  Future<MutationResponse> Function(
    String name,
    Uint8List bytes,
    CloudPrintOptions options,
  )?
  uploadHandler;
  Future<MutationResponse> Function(String jobId)? deleteHandler;

  int jobsCalls = 0;
  int stationsCalls = 0;
  final List<({String name, int bytesLen, CloudPrintOptions options})> uploads =
      [];
  final List<String> deletes = [];
  final List<({String jobId, int page})> previews = [];

  @override
  Future<CloudPrintJobsRead> loadCloudPrintJobs() {
    jobsCalls++;
    return jobsHandler?.call() ??
        Future.value(const CloudPrintJobsRead(jobs: []));
  }

  @override
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  }) {
    previews.add((jobId: jobId, page: page));
    return previewHandler?.call(jobId, rawCreateTime, page) ??
        Future.value(CloudPrintPreviewRead(pngBytes: _validPng));
  }

  @override
  Future<CloudPrintStationsRead> loadCloudPrintStations() {
    stationsCalls++;
    return stationsHandler?.call() ??
        Future.value(const CloudPrintStationsRead(stations: []));
  }

  @override
  Future<MutationResponse> uploadCloudPrintFile({
    required String name,
    required Uint8List bytes,
    required CloudPrintOptions options,
  }) {
    uploads.add((name: name, bytesLen: bytes.length, options: options));
    return uploadHandler?.call(name, bytes, options) ??
        Future.value(
          const MutationResponse(state: 'accepted', message: '文档已上传至待打印队列'),
        );
  }

  @override
  Future<MutationResponse> deleteCloudPrintJob(String jobId) {
    deletes.add(jobId);
    return deleteHandler?.call(jobId) ??
        Future.value(
          const MutationResponse(state: 'accepted', message: '已从待打印队列移除该文档'),
        );
  }
}

Future<void> _scrollToAndTap(
  WidgetTester tester,
  Finder finder, {
  bool settle = true,
}) async {
  await tester.scrollUntilVisible(
    finder,
    240,
    scrollable: find.byType(Scrollable).first,
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  test('pure candidate validation and options rules match backend constraints', () {
    final pdf = validateCloudPrintCandidate('作业.pdf', 2048);
    expect(pdf.supported, isTrue);
    expect(pdf.isImage, isFalse);
    expect(pdf.disablesAutoPaper, isFalse);

    final jpg = validateCloudPrintCandidate('photo.JPG', 4096);
    expect(jpg.supported, isTrue);
    expect(jpg.isImage, isTrue);
    expect(jpg.isJpeg, isTrue);
    expect(jpg.disablesAutoPaper, isTrue);

    final txt = validateCloudPrintCandidate('notes.txt', 128);
    expect(txt.supported, isTrue);
    expect(txt.isTxt, isTrue);
    expect(txt.disablesAutoPaper, isTrue);

    expect(validateCloudPrintCandidate('bad.exe', 100).supported, isFalse);
    expect(validateCloudPrintCandidate('empty.pdf', 0).supported, isFalse);
    expect(
      validateCloudPrintCandidate('huge.pdf', kCloudPrintMaxBytes + 1).supported,
      isFalse,
    );
    expect(validateCloudPrintCandidate('../evil.pdf', 100).supported, isFalse);

    const opts = CloudPrintOptions(paper: CloudPrintPaper.auto);
    expect(opts.effectivePaper(disablesAutoPaper: true), CloudPrintPaper.a4);
    expect(opts.effectivePaper(disablesAutoPaper: false), CloudPrintPaper.auto);
    expect(
      opts.copyWith(pageFrom: 5, pageTo: 2).validationError(),
      isNotNull,
    );
    expect(
      opts.copyWith(pageFrom: 5, pageTo: 2).validationError(ignorePageRange: true),
      isNull,
    );
    expect(formatCloudPrintBytes(512), '512 B');
    expect(formatCloudPrintBytes(2048), '2.0 KiB');
  });

  testWidgets(
    'upload requires confirmation, passes chosen options, and stays decoupled from failing queue read',
    (tester) async {
      final jobsCompleter = Completer<CloudPrintJobsRead>();
      var callIndex = 0;
      final gateway = _FakeCloudPrintGateway(
        jobsHandler: () {
          callIndex++;
          if (callIndex == 1) return jobsCompleter.future;
          return Future.value(
            const CloudPrintJobsRead(
              jobs: [
                CloudPrintJob(
                  id: '90012',
                  name: '报告.pdf',
                  date: '2026-12-17',
                  time: '12:00:00',
                  rawCreateTime: '120000',
                  pages: 4,
                  copies: 2,
                ),
              ],
            ),
          );
        },
      );

      final picked = [
        XFile.fromData(
          Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF\n')),
          path: '报告.pdf',
          name: '报告.pdf',
        ),
        XFile.fromData(
          Uint8List.fromList([1, 2, 3]),
          path: '脚本.exe',
          name: '脚本.exe',
        ),
      ];

      await tester.pumpWidget(
        ginkgoApp(
          home: CloudPrintPage(
            gateway: gateway,
            officialLinks: _FakeOfficialLinks(),
            platformActions: PlatformActions(
              cloudPrintFilesPicker: () async => picked,
            ),
          ),
        ),
      );
      // Queue load is STILL pending (never completed yet)!
      await tester.pump();
      expect(gateway.jobsCalls, 1);

      // Pick files while queue is still loading.
      await tester.tap(find.byKey(const Key('cloud-print-pick-files')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('报告.pdf'), findsOneWidget);
      expect(find.text('脚本.exe'), findsOneWidget);
      expect(find.text('不可上传'), findsOneWidget);

      // Increment copies to 2.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-copies-inc')),
        settle: false,
      );
      expect(find.text('2 份'), findsOneWidget);

      // Tap submit -> confirmation dialog appears; cancel does NOT upload.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-submit-upload')),
        settle: false,
      );
      expect(find.text('确认上传 1 个文件？'), findsOneWidget);
      await tester.tap(find.text('返回'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(gateway.uploads, isEmpty);

      // Confirm upload -> dispatches even though initial queue load hasn't finished.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-submit-upload')),
        settle: false,
      );
      await tester.tap(find.text('确认上传'));
      await tester.pumpAndSettle();

      expect(gateway.uploads.length, 1);
      expect(gateway.uploads.single.name, '报告.pdf');
      expect(gateway.uploads.single.options.copies, 2);
      expect(find.text('已入队'), findsOneWidget);
      // Queue auto-refreshed after accepted upload and now shows the new job.
      expect(gateway.jobsCalls, 2);
      await tester.scrollUntilVisible(
        find.byKey(const Key('cloud-print-job-90012')),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('cloud-print-job-90012')), findsOneWidget);

      // Late completion of first queue call is discarded.
      jobsCompleter.complete(
        const CloudPrintJobsRead(failure: FailureCode.serviceUnavailable),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cloud-print-job-90012')), findsOneWidget);
    },
  );

  testWidgets('uncertain upload removes file from staging to prevent double submit', (
    tester,
  ) async {
    final gateway = _FakeCloudPrintGateway(
      uploadHandler: (_, _, _) async => const MutationResponse(
        state: 'uncertain',
        message: '上传结果待核实，请刷新待打印列表确认',
      ),
    );
    await tester.pumpWidget(
      ginkgoApp(
        home: CloudPrintPage(
          gateway: gateway,
          platformActions: PlatformActions(
            cloudPrintFilesPicker: () async => [
              XFile.fromData(
                Uint8List.fromList([1, 2, 3, 4]),
                path: '讲义.pdf',
                name: '讲义.pdf',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cloud-print-pick-files')));
    await tester.pumpAndSettle();
    await _scrollToAndTap(
      tester,
      find.byKey(const Key('cloud-print-submit-upload')),
    );
    await tester.tap(find.text('确认上传'));
    await tester.pumpAndSettle();

    expect(find.text('待核实'), findsOneWidget);
    // Submit button hides cleanly once staging is cleared for the uncertain file.
    expect(find.byKey(const Key('cloud-print-submit-upload')), findsNothing);
  });

  testWidgets(
    'queue preview paginates PNGs, explains raw-image code=1, and delete confirms before mutation',
    (tester) async {
      final jobs = <CloudPrintJob>[
        const CloudPrintJob(
          id: '91001',
          name: '论文.pdf',
          date: '2026-12-17',
          time: '09:00:00',
          rawCreateTime: '90000',
          pages: 2,
          copies: 1,
        ),
        const CloudPrintJob(
          id: '91002',
          name: '照片.jpg',
          date: '2026-12-17',
          time: '09:10:00',
          rawCreateTime: '91000',
          pages: 1,
          copies: 1,
        ),
      ];
      final gateway = _FakeCloudPrintGateway(
        jobsHandler: () async => CloudPrintJobsRead(jobs: List.of(jobs)),
        previewHandler: (jobId, _, page) async {
          if (jobId == '91002') {
            return const CloudPrintPreviewRead(
              failure: FailureCode.businessRejected,
              failureDetail: 'cloud_print_code_1',
            );
          }
          return CloudPrintPreviewRead(pngBytes: _validPng);
        },
        deleteHandler: (jobId) async {
          jobs.removeWhere((j) => j.id == jobId);
          return const MutationResponse(state: 'accepted', message: '已删除文档');
        },
      );

      await tester.pumpWidget(
        ginkgoApp(home: CloudPrintPage(gateway: gateway)),
      );
      await tester.pumpAndSettle();

      // Tap PDF job -> preview opens page 1, paginate to page 2.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-job-91001')),
      );
      expect(find.textContaining('第 1 / 2 页 · 1 份'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cloud-print-preview-next')));
      await tester.pumpAndSettle();
      expect(find.textContaining('第 2 / 2 页 · 1 份'), findsOneWidget);
      expect(gateway.previews.length, 2);

      await tester.tap(find.byKey(const Key('cloud-print-preview-close')));
      await tester.pumpAndSettle();

      // Tap raw JPEG job -> graceful explanation for code=1.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-job-91002')),
      );
      expect(find.text('原格式图片暂不支持预览'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cloud-print-preview-close')));
      await tester.pumpAndSettle();

      // Delete job: cancel first, then confirm.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-delete-91001')),
      );
      expect(find.text('确认删除待打印文档？'), findsOneWidget);
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      expect(gateway.deletes, isEmpty);

      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-delete-91001')),
      );
      await tester.tap(find.text('确认删除'));
      await tester.pumpAndSettle();
      expect(gateway.deletes, ['91001']);
      expect(find.byKey(const Key('cloud-print-job-91001')), findsNothing);
    },
  );

  testWidgets('stations tab lazy-loads and groups stations by library', (
    tester,
  ) async {
    final gateway = _FakeCloudPrintGateway(
      stationsHandler: () async => const CloudPrintStationsRead(
        stations: [
          CloudPrintStation(
            name: '一层 1 号机',
            group: '学院路图书馆',
            state: CloudPrintStationState.idle,
            papers: ['A4', 'A3'],
            capabilities: ['打印', '彩色'],
          ),
          CloudPrintStation(
            name: '二层 2 号机',
            group: '沙河图书馆',
            state: CloudPrintStationState.unavailable,
            papers: ['A4'],
            capabilities: ['打印'],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ginkgoApp(home: CloudPrintPage(gateway: gateway)),
    );
    await tester.pumpAndSettle();
    expect(gateway.stationsCalls, 0);

    await tester.tap(find.text('打印点状态'));
    await tester.pumpAndSettle();

    expect(gateway.stationsCalls, 1);
    expect(find.text('学院路图书馆'), findsOneWidget);
    expect(find.text('一层 1 号机'), findsOneWidget);
    expect(find.text('空闲'), findsOneWidget);
    expect(find.text('不可用'), findsOneWidget);
  });

  testWidgets('gateway swap discards late response and clears staged state', (
    tester,
  ) async {
    final firstCompleter = Completer<CloudPrintJobsRead>();
    final first = _FakeCloudPrintGateway(
      jobsHandler: () => firstCompleter.future,
    );
    final second = _FakeCloudPrintGateway(
      jobsHandler: () async => const CloudPrintJobsRead(
        jobs: [
          CloudPrintJob(
            id: '222',
            name: '新账号文档.pdf',
            date: '2026-12-17',
            time: '14:00:00',
            rawCreateTime: '140000',
            pages: 1,
            copies: 1,
          ),
        ],
      ),
    );

    await tester.pumpWidget(ginkgoApp(home: CloudPrintPage(gateway: first)));
    await tester.pump();

    await tester.pumpWidget(ginkgoApp(home: CloudPrintPage(gateway: second)));
    await tester.pumpAndSettle();

    firstCompleter.complete(
      const CloudPrintJobsRead(
        jobs: [
          CloudPrintJob(
            id: '111',
            name: '旧账号文档.pdf',
            date: '2026-12-17',
            time: '08:00:00',
            rawCreateTime: '80000',
            pages: 1,
            copies: 1,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('新账号文档.pdf'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('新账号文档.pdf'), findsOneWidget);
    expect(find.text('旧账号文档.pdf'), findsNothing);
  });

  testWidgets('renders cleanly in dark mode with large accessibility text', (
    tester,
  ) async {
    final gateway = _FakeCloudPrintGateway(
      jobsHandler: () async => const CloudPrintJobsRead(
        jobs: [
          CloudPrintJob(
            id: '333',
            name: '非常长的文件名用于验证大字号换行与深色模式可读性.pdf',
            date: '2026-12-17',
            time: '15:00:00',
            rawCreateTime: '150000',
            pages: 12,
            copies: 3,
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 740),
          textScaler: TextScaler.linear(1.6),
          platformBrightness: Brightness.dark,
        ),
        child: ginkgoApp(home: CloudPrintPage(gateway: gateway)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('cloud-print is registered in workspace catalog and service search', () {
    expect(
      workspaceDestinations.any((d) => d.id == 'cloud-print'),
      isTrue,
    );
    final results = searchableServices(workspaceDestinations)
        .where((entry) => entry.matches('云打印'))
        .toList();
    expect(results.any((entry) => entry.id == 'cloud-print'), isTrue);
  });

  testWidgets(
    'image upload clears hidden invalid page range and gateway swap resets range UI',
    (tester) async {
      final first = _FakeCloudPrintGateway();
      final second = _FakeCloudPrintGateway();

      await tester.pumpWidget(
        ginkgoApp(
          home: CloudPrintPage(
            gateway: first,
            platformActions: PlatformActions(
              cloudPrintFilesPicker: () async => [
                XFile.fromData(
                  Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
                  path: 'photo.jpg',
                  name: 'photo.jpg',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand print parameters, enable custom range and enter an invalid range (5..2).
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-expand-options')),
      );
      await _scrollToAndTap(tester, find.text('指定页码'));
      await tester.enterText(
        find.byKey(const Key('cloud-print-page-from')),
        '5',
      );
      await tester.enterText(
        find.byKey(const Key('cloud-print-page-to')),
        '2',
      );
      await tester.pumpAndSettle();

      // Now pick an image -> page range hides and upload normalizes range to null.
      await tester.drag(
        find.byKey(const Key('cloud-print-scroll')),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cloud-print-pick-files')));
      await tester.pumpAndSettle();

      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-submit-upload')),
      );
      await tester.tap(find.text('确认上传'));
      await tester.pumpAndSettle();

      expect(first.uploads.length, 1);
      expect(first.uploads.single.options.pageFrom, isNull);
      expect(first.uploads.single.options.pageTo, isNull);

      // Swap gateway -> custom range UI resets back to 全部页 (no stale '5'/'2').
      await tester.pumpWidget(ginkgoApp(home: CloudPrintPage(gateway: second)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cloud-print-page-from')), findsNothing);
    },
  );

  testWidgets(
    'uncertain delete locks button until a fresh queue refresh confirms survival',
    (tester) async {
      var deleteAttempt = 0;
      final jobs = <CloudPrintJob>[
        const CloudPrintJob(
          id: '95001',
          name: '核验文档.pdf',
          date: '2026-12-17',
          time: '16:00:00',
          rawCreateTime: '160000',
          pages: 1,
          copies: 1,
        ),
      ];
      final gateway = _FakeCloudPrintGateway(
        jobsHandler: () async => CloudPrintJobsRead(jobs: List.of(jobs)),
        deleteHandler: (jobId) async {
          deleteAttempt++;
          if (deleteAttempt == 1) {
            return const MutationResponse(
              state: 'uncertain',
              message: '删除结果待核实，请刷新待打印列表确认',
            );
          }
          jobs.removeWhere((j) => j.id == jobId);
          return const MutationResponse(state: 'accepted', message: '已删除');
        },
      );

      await tester.pumpWidget(
        ginkgoApp(home: CloudPrintPage(gateway: gateway)),
      );
      await tester.pumpAndSettle();

      // First delete returns uncertain -> locks button.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-delete-95001')),
      );
      await tester.tap(find.text('确认删除'));
      await tester.pumpAndSettle();
      expect(find.text('删除待核实'), findsOneWidget);

      // Refresh queue -> job still exists -> lock clears so user can retry manually.
      await tester.tap(find.byKey(const Key('cloud-print-refresh')));
      await tester.pumpAndSettle();
      expect(find.text('删除待核实'), findsNothing);

      // Second delete succeeds.
      await _scrollToAndTap(
        tester,
        find.byKey(const Key('cloud-print-delete-95001')),
      );
      await tester.tap(find.text('确认删除'));
      await tester.pumpAndSettle();
      expect(gateway.deletes, ['95001', '95001']);
      expect(find.byKey(const Key('cloud-print-job-95001')), findsNothing);
    },
  );
}
