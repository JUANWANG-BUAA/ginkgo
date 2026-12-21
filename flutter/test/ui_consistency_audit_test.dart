@Tags(['widget', 'a11y'])
library;

import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/application/cgyy_models.dart';
import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_page.dart';
import 'package:ginkgo_mirror/features/cgyy/cgyy_day_view.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_page.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_preview_sheet.dart';
import 'package:ginkgo_mirror/features/homework/homework_files_panel.dart';
import 'package:ginkgo_mirror/features/settings/settings_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_bhpan.dart';
import 'package:ginkgo_mirror/infrastructure/demo_cloud_print.dart';
import 'package:ginkgo_mirror/infrastructure/demo_mirror_service.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_hero_card.dart';

import 'test_harness.dart';

class _LinksStub implements StudentServiceLinksGateway {
  @override
  String? studentServiceUrl(String id) => 'https://example.edu/$id';
}

class _FreshDemoBhpan with DemoBhpan {}

class _FreshDemoCloudPrint with DemoCloudPrint {}

class _FailEmptyStationsCloudPrint with DemoCloudPrint {
  bool failStations = false;

  @override
  Future<CloudPrintStationsRead> loadCloudPrintStations({
    bool forceRefresh = false,
  }) async {
    if (failStations) {
      return const CloudPrintStationsRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    return const CloudPrintStationsRead(stations: []);
  }
}

class _PreviewCloudPrint with DemoCloudPrint {
  int lastPage = 0;

  @override
  Future<CloudPrintPreviewRead> loadCloudPrintPreview({
    required String jobId,
    required String rawCreateTime,
    required int page,
  }) async {
    lastPage = page;
    return const CloudPrintPreviewRead(failure: FailureCode.serviceUnavailable);
  }
}

class _BhpanEmptyFailGateway with DemoBhpan {
  bool failNextDir = false;

  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async {
    if (failNextDir) {
      return const BhpanDirRead(failure: FailureCode.networkUnreachable);
    }
    return const BhpanDirRead(
      listing: BhpanDirListing(items: [], complete: true, totalHint: 0),
    );
  }
}

class _MemoryXFile extends XFile {
  _MemoryXFile(this._name, this._bytes) : super('');

  final String _name;
  final Uint8List _bytes;

  @override
  String get name => _name;

  @override
  Future<int> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> openRead([int? start, int? end]) =>
      Stream.value(_bytes.sublist(start ?? 0, end));
}

class _UncertainUploadBhpan with DemoBhpan {
  @override
  bool get isSyntheticDemo => false;

  @override
  Future<MutationResponse> uploadBhpanFile({
    required String parentId,
    required BhpanScope scope,
    required String name,
    required Uint8List bytes,
    BhpanUploadProgressCallback? onProgress,
    bool Function()? isCancelled,
  }) async => const MutationResponse(
    state: 'uncertain',
    message: '上传结果待核实，请刷新目录核对',
  );
}

class _ShareSubdirFailBhpan with DemoBhpan {
  bool failShareDir = false;

  @override
  Future<BhpanDirRead> listBhpanDir(
    String folderId, {
    required BhpanScope scope,
  }) async {
    if (failShareDir && scope == BhpanScope.receivedShare) {
      return const BhpanDirRead(failure: FailureCode.networkUnreachable);
    }
    return super.listBhpanDir(folderId, scope: scope);
  }
}

class _HomeworkErrorIconGateway implements HomeworkFilesGateway {
  bool failLoad = false;
  bool failReconcile = false;
  List<HomeworkPendingSubmission> pendingItems = const [];

  @override
  Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId) async {
    if (failLoad) throw StateError('network error');
    return HomeworkFileWorkspace(
      assignmentId: assignmentId,
      methods: const ['file'],
      canSubmit: true,
      attachments: const [],
      extensions: const ['pdf'],
      limitBytes: 1024 * 1024,
    );
  }

  @override
  Future<List<HomeworkPendingSubmission>> pendingHomeworkSubmissions({
    String? assignmentId,
  }) async => pendingItems;

  @override
  Future<List<HomeworkCapabilityEvidence>> homeworkCapabilities(
    String assignmentId,
  ) async => const [
    HomeworkCapabilityEvidence(
      capability: 'fileUpload',
      state: 'available',
      reason: 'ok',
      evidence: 'test',
    ),
    HomeworkCapabilityEvidence(
      capability: 'fileSubmit',
      state: 'available',
      reason: 'ok',
      evidence: 'test',
    ),
  ];

  @override
  Future<MutationResponse> reconcileHomeworkFile(String handle) async {
    if (failReconcile) throw StateError('reconcile failed');
    return const MutationResponse(state: 'accepted', message: '已确认');
  }

  @override
  Future<HomeworkFileReceipt> uploadHomeworkFile(
    String assignmentId,
    String name,
    Uint8List bytes,
  ) => throw UnimplementedError();

  @override
  Future<MutationResponse> submitHomeworkFile(String handle) =>
      throw UnimplementedError();

  @override
  Future<HomeworkFileDownload> downloadHomeworkFile(
    String assignmentId,
    String attachmentId,
  ) => throw UnimplementedError();
}

void main() {
  test('CloudPrint classifies HEIC consistently as a raw image', () {
    final validation = validateCloudPrintCandidate('photo.heic', 1024);
    expect(validation.supported, isTrue);
    expect(validation.isImage, isTrue);
    expect(validation.isJpeg, isFalse);
    expect(validation.disablesAutoPaper, isTrue);
    const job = CloudPrintJob(
      id: '1',
      name: 'photo.heic',
      date: '2026-12-18',
      time: '12:00',
      rawCreateTime: '2026-12-18 12:00',
      pages: 1,
      copies: 1,
    );
    expect(job.isRawImage, isTrue);
  });

  testWidgets('BhpanPage live-unbacked state hides fake summary and shows web CTA', (
    tester,
  ) async {
    await pumpGinkgoPage(
      tester,
      home: BhpanPage(gateway: null, officialLinks: _LinksStub()),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SummaryStrip), findsNothing);
    expect(find.byKey(const Key('bhpan-tab-switch')), findsNothing);
    expect(find.text('当前账号暂未接入应用内北航云盘'), findsOneWidget);
    expect(find.text('打开北航云盘网页端'), findsWidgets);
  });

  testWidgets('BhpanPage download catches saver errors and reports cancellation honestly', (
    tester,
  ) async {
    final gateway = _FreshDemoBhpan();
    var throwOnSave = false;

    await pumpGinkgoPage(
      tester,
      home: BhpanPage(
        gateway: gateway,
        isDemo: true,
        platformActions: PlatformActions(
          bhpanFileSave: (
            file, {
            required isCurrent,
            openAfterSave = false,
          }) async {
            if (throwOnSave) throw ArgumentError('文件超过本机保存大小限制');
            return const FileSaveResult.cancelled();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find
        .descendant(
          of: find.byKey(const Key('bhpan-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final more = find.byKey(
      const ValueKey('bhpan-more-gns://demo-personal/guide'),
    );
    await tester.scrollUntilVisible(more, 200, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bhpan-action-download')));
    await tester.pumpAndSettle();
    expect(find.textContaining('已取消保存'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('bhpan-transfer-dismiss')));
    await tester.pumpAndSettle();
    throwOnSave = true;
    await tester.scrollUntilVisible(more, 200, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bhpan-action-download')));
    await tester.pumpAndSettle();
    expect(find.textContaining('失败'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BhpanFilesSection surfaces stale refresh error even when directory is empty', (
    tester,
  ) async {
    final gateway = _BhpanEmptyFailGateway();
    await pumpGinkgoPage(
      tester,
      home: BhpanPage(gateway: gateway, isDemo: true),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bhpan-dir-empty')), findsOneWidget);

    gateway.failNextDir = true;
    await tester.tap(find.byKey(const Key('bhpan-refresh')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bhpan-dir-stale')), findsOneWidget);
    expect(find.byKey(const Key('bhpan-dir-empty')), findsOneWidget);
  });

  testWidgets('CloudPrintStationsSection surfaces refresh error when prior snapshot was empty', (
    tester,
  ) async {
    final gateway = _FailEmptyStationsCloudPrint();
    await pumpGinkgoPage(
      tester,
      home: CloudPrintPage(gateway: gateway, isDemo: true),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('打印点状态'));
    await tester.pumpAndSettle();
    expect(find.text('暂无打印点数据'), findsOneWidget);

    gateway.failStations = true;
    await tester.tap(find.byKey(const Key('cloud-print-refresh')));
    await tester.pumpAndSettle();
    expect(find.byType(InlineStatusBanner), findsOneWidget);
    expect(find.text('暂无打印点数据'), findsOneWidget);
  });

  testWidgets('CloudPrintPreviewSheet handles unknown pages and 320dp 2.0x scale cleanly', (
    tester,
  ) async {
    final gateway = _PreviewCloudPrint();
    await pumpGinkgoPage(
      tester,
      viewport: GinkgoTestViewports.compactPhone,
      textScale: 2.0,
      home: Builder(
        builder: (context) => CupertinoPageScaffold(
          child: Center(
            child: CupertinoButton(
              onPressed: () => showCloudPrintPreviewSheet(
                context: context,
                gateway: gateway,
                job: const CloudPrintJob(
                  id: '9',
                  name: '未知页数文档.pdf',
                  date: '2026-12-18',
                  time: '12:00',
                  rawCreateTime: '2026-12-18 12:00',
                  pages: null,
                  copies: 2,
                ),
              ),
              child: const Text('打开预览'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开预览'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('cloud-print-preview-next')), findsOneWidget);
    await tester.tap(find.byKey(const Key('cloud-print-preview-next')));
    await tester.pumpAndSettle();
    expect(gateway.lastPage, 2);
  });

  testWidgets('SettingsPage demo mode return-to-login dialog uses accurate non-destructive copy', (
    tester,
  ) async {
    final demoService = DemoMirrorService();
    await pumpGinkgoPage(
      tester,
      home: SettingsPage(
        service: demoService,
        maintenance: null,
        onSignOut: () async {},
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('返回登录页？'), findsOneWidget);
    expect(find.textContaining('退出后会清除本机会话和已保存的密码'), findsNothing);
  });

  testWidgets('CgyyOrderManageSection omits empty card when no order is cancellable', (
    tester,
  ) async {
    await pumpGinkgoPage(
      tester,
      home: CupertinoPageScaffold(
        child: CgyyOrderManageSection(
          orders: const [
            CgyyOrder(
              id: 1,
              place: '主楼 201',
              date: '2026-12-18',
              time: '10:00-11:00',
              status: '已完成',
              canCancel: false,
            ),
          ],
          enabled: true,
          onCancel: (_) {},
        ),
      ),
    );
    expect(find.text('预约管理'), findsNothing);
  });

  testWidgets(
    'Desktop macOS header preserves sidebar expand + constrained modal on pushed page',
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      var expanded = false;
      await pumpGinkgoPage(
        tester,
        viewport: const Size(1280, 800),
        home: DesktopContentScope(
          paneWidth: 1180,
          sidebarCollapsed: true,
          onExpandSidebar: () => expanded = true,
          child: Navigator(
            onGenerateRoute: (_) => CupertinoPageRoute<void>(
              builder: (rootContext) => CupertinoPageScaffold(
                child: Center(
                  child: CupertinoButton(
                    onPressed: () => Navigator.of(rootContext).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => const CupertinoPageScaffold(
                          child: CustomScrollView(
                            slivers: [
                              ApplePageHeader(
                                largeTitle: Text('子页面'),
                                section: '校园',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    child: const Text('进入子页'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('进入子页'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('desktop-page-back')), findsOneWidget);
      expect(find.byKey(const Key('desktop-sidebar-expand')), findsOneWidget);
      await tester.tap(find.byKey(const Key('desktop-sidebar-expand')));
      expect(expanded, isTrue);

      unawaited(
        showGinkgoModalSheet<void>(
          context: tester.element(find.text('子页面')),
          builder: (_) => const Padding(
            padding: EdgeInsets.all(16),
            child: Text('桌面弹窗内容'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('桌面弹窗内容'), findsOneWidget);
      expect(
        tester.getSize(find.byType(ClipRRect).last).width,
        lessThanOrEqualTo(600.1),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('桌面弹窗内容'), findsNothing);
    },
  );

  testWidgets(
    'CloudPrintPage uses side-by-side layout on wide macOS desktop and shows demo note',
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await pumpGinkgoPage(
        tester,
        viewport: const Size(1280, 800),
        home: DesktopContentScope(
          paneWidth: 1180,
          sidebarCollapsed: false,
          child: CloudPrintPage(gateway: _FreshDemoCloudPrint(), isDemo: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('离线演示模式'), findsOneWidget);
      final uploadRect = tester.getRect(find.text('上传文档'));
      final queueRect = tester.getRect(find.text('待打印队列').last);
      expect(queueRect.left, greaterThan(uploadRect.left));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BhpanPage desktop header eyebrow matches Campus section in catalog',
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await pumpGinkgoPage(
        tester,
        viewport: const Size(1280, 800),
        home: DesktopContentScope(
          paneWidth: 1180,
          sidebarCollapsed: false,
          child: BhpanPage(gateway: _FreshDemoBhpan(), isDemo: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('校园'), findsOneWidget);
      expect(find.text('空间资源'), findsNothing);
    },
  );

  testWidgets(
    'Bhpan real-account uncertain upload keeps honest state and dismissing transfer does not resurrect duplicate banner',
    (tester) async {
      final gateway = _UncertainUploadBhpan();
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(
          gateway: gateway,
          isDemo: false,
          platformActions: PlatformActions(
            multiFilesPicker: () async => [
              _MemoryXFile('thesis.pdf', Uint8List.fromList([1, 2, 3])),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('bhpan-upload-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bhpan-upload-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('确认上传'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bhpan-transfer-banner')), findsOneWidget);
      expect(find.byKey(const Key('bhpan-mutation-banner')), findsNothing);
      expect(find.text('未提交'), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('bhpan-transfer-dismiss')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bhpan-transfer-dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bhpan-transfer-banner')), findsNothing);
      expect(find.byKey(const Key('bhpan-mutation-banner')), findsNothing);
    },
  );

  test(
    'BhpanController openFolderFromSearch preserves root escape path for both personal and shared scopes',
    () async {
      final controller = BhpanController(_FreshDemoBhpan());
      addTearDown(controller.dispose);
      await controller.initialize();

      await controller.openFolderFromSearch(
        const BhpanItem(
          id: 'gns://demo-personal/courses',
          name: '课程资料',
          kind: BhpanItemKind.folder,
          scope: BhpanScope.personal,
        ),
      );
      expect(controller.rootKind, BhpanRootKind.personal);
      expect(controller.breadcrumbs.length, 2);
      await controller.navigateUp();
      expect(controller.breadcrumbs.length, 1);

      await controller.openFolderFromSearch(
        const BhpanItem(
          id: 'gns://demo-shared/lab',
          name: '实验室共享',
          kind: BhpanItemKind.folder,
          scope: BhpanScope.shared,
        ),
      );
      expect(controller.rootKind, BhpanRootKind.shared);
      await controller.selectRootKind(BhpanRootKind.shared);
      expect(controller.breadcrumbs.length, 1);
      expect(controller.currentFolder?.scope, BhpanScope.shared);
      expect(controller.currentFolder?.id, isNot('gns://demo-shared/lab'));
    },
  );

  testWidgets(
    'CloudPrintPreviewSheet on macOS responds immediately to ArrowRight and Escape without prior tap',
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final gateway = _PreviewCloudPrint();
      await pumpGinkgoPage(
        tester,
        viewport: const Size(1280, 800),
        home: Builder(
          builder: (context) => CupertinoPageScaffold(
            child: Center(
              child: CupertinoButton(
                onPressed: () => showCloudPrintPreviewSheet(
                  context: context,
                  gateway: gateway,
                  job: const CloudPrintJob(
                    id: 'job-kb',
                    name: 'slides.pdf',
                    date: '2026-12-18',
                    time: '12:00',
                    rawCreateTime: '2026-12-18 12:00',
                    pages: 3,
                    copies: 1,
                  ),
                ),
                child: const Text('打开桌面预览'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开桌面预览'));
      await tester.pumpAndSettle();
      expect(gateway.lastPage, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(gateway.lastPage, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cloud-print-preview-close')), findsNothing);
    },
  );

  testWidgets(
    'BhpanShareSection shows retryable error instead of empty state when share directory load fails',
    (tester) async {
      final gateway = _ShareSubdirFailBhpan()..failShareDir = true;
      await pumpGinkgoPage(
        tester,
        home: BhpanPage(gateway: gateway, isDemo: true),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('打开分享'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('bhpan-share-sample-demo01')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bhpan-share-sample-demo01')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bhpan-share-error')), findsOneWidget);
      expect(find.text('分享目录为空'), findsNothing);
      expect(find.text('重试'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeworkFilesPanel uses warning icon rather than green checkmark on refresh and reconcile errors',
    (tester) async {
      final gateway = _HomeworkErrorIconGateway()
        ..pendingItems = const [
          HomeworkPendingSubmission('h-1', 'hw-1', fileName: 'report.pdf'),
        ];
      var refreshGen = 0;
      late StateSetter outerSetState;

      await pumpGinkgoPage(
        tester,
        home: StatefulBuilder(
          builder: (context, setState) {
            outerSetState = setState;
            return CupertinoPageScaffold(
              child: ListView(
                children: [
                  HomeworkFilesPanel(
                    gateway: gateway,
                    assignmentId: 'hw-1',
                    course: '软件工程',
                    title: '实验一',
                    refreshGeneration: refreshGen,
                    pickFile: () async => null,
                    saveFile: (_, {required isCurrent, openAfterSave = false}) async =>
                        const FileSaveResult.cancelled(),
                  ),
                ],
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      gateway.failLoad = true;
      outerSetState(() => refreshGen++);
      await tester.pumpAndSettle();
      expect(find.text('附件及提交信息加载失败，请重试或前往官网'), findsOneWidget);
      expect(
        find.byIcon(CupertinoIcons.exclamationmark_triangle_fill),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsNothing);

      gateway.failLoad = false;
      gateway.failReconcile = true;
      await tester.tap(find.text('回查待确认提交 1'));
      await tester.pumpAndSettle();
      expect(find.text('回查失败，请在官网确认，勿重发'), findsOneWidget);
      expect(
        find.byIcon(CupertinoIcons.exclamationmark_triangle_fill),
        findsOneWidget,
      );
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsNothing);
    },
  );
}
