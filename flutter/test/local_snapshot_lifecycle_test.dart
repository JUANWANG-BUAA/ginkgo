@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/app/ginkgo_session_controller.dart';
import 'package:ginkgo_mirror/app/ginkgo_session_shell.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/offline_cache_store.dart';
import 'package:ginkgo_mirror/main.dart' show GinkgoRoot;
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';
import 'package:path_provider/path_provider.dart';

const _account = 'sy2501001';
const _time = '2026-12-21T01:00:00Z';

class _Context extends Fake implements BuildContext {}

class _Bridge extends Fake implements RustLibApi {
  Completer<TodayResponse>? today;
  Completer<ScheduleResponse>? schedule;
  Completer<HomeworkResponse>? homework;
  Completer<void>? signingOut;
  Completer<void>? allowSignOut;
  @override
  Future<ScheduleResponse> crateApiLiveAcademicLoadSchedule({
    String? termId,
    int? week,
    required bool forceRefresh,
  }) => schedule!.future;
  @override
  Future<HomeworkResponse> crateApiLiveHomeworkLoadHomework({
    required bool forceRefresh,
  }) => homework!.future;
  @override
  Future<bool> crateApiLiveClearCache() async => true;
  @override
  Future<TodayResponse> crateApiLiveAcademicLoadToday({
    required bool forceRefresh,
  }) => today!.future;
  @override
  Future<SessionResponse> crateApiLiveSignOut() async {
    signingOut?.complete();
    if (allowSignOut != null) await allowSignOut!.future;
    return const SessionResponse(
      state: SessionState.signedOut,
      remembered: false,
    );
  }
}

GinkgoSessionController _session() {
  // 读取生产入口的服务和账号绑定函数，全程使用模拟的 Rust API。
  final shell = const GinkgoRoot().build(_Context()) as GinkgoSessionShell;
  final preferences = AppPreferences(writer: (_) async {});
  final session = GinkgoSessionController(
    liveService: shell.liveService,
    preferences: preferences,
    initialPlaceholderSession: const SessionResponse(
      state: SessionState.signedIn,
      account: _account,
      remembered: true,
    ),
    bindWorkspaceService: shell.bindWorkspaceService,
    onClearSessionHint: shell.onClearSessionHint,
  );
  addTearDown(preferences.dispose);
  addTearDown(session.dispose);
  return session;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = _Bridge();
  RustLib.initMock(api: api);
  group('本机缓存生命周期', () {
    late Directory dir;
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    setUpAll(() async {
      dir = await Directory.systemTemp.createTemp('ginkgo-review-');
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method != 'getApplicationSupportDirectory') {
          throw MissingPluginException();
        }
        return dir.path;
      });
      // 只有确认应用支持目录已指向本测试独占的空目录，才可以开始登出测试。
      final support = await getApplicationSupportDirectory();
      expect(support.path, dir.path, reason: '未能隔离本机数据目录，停止测试');
    });
    tearDownAll(() async {
      messenger.setMockMethodCallHandler(channel, null);
      await dir.delete(recursive: true);
    });
    test('显式退出后应清掉当前账号的出分摘要和未读提示', () async {
      final store = LocalFeatureFileStore.shared;
      final controller = _session();
      const baseline = GradeBaseline(
        terms: {
          'semester': {'demo-course': 'demo-digest'},
        },
        updatedAt: _time,
      );
      const notice = GradeNewNotice(
        termId: 'semester',
        newCount: 1,
        updatedCount: 0,
        detectedAt: _time,
      );
      await store.write(_account, kGradeBaselineNamespace, baseline.encode());
      await store.write(_account, kGradeNoticeNamespace, notice.encode());
      await store.write('sy2501002', kGradeNoticeNamespace, notice.encode());
      expect(
        await dir.list(recursive: true).where((e) => e is File).length,
        greaterThanOrEqualTo(2),
      );
      await controller.signOut();
      await controller.awaitPendingRevocation();
      expect(controller.stage, GinkgoSessionStage.signedOut);
      expect(
        [
          await store.read(_account, kGradeBaselineNamespace),
          await store.read(_account, kGradeNoticeNamespace),
        ],
        [null, null],
      );
      expect(
        await store.read('sy2501002', kGradeNoticeNamespace),
        notice.encode(),
      );
    });

    test('清缓存期间返回的周课表与作业不能重新落盘', () async {
      final service = _session().resolveWorkspaceService();
      api.schedule = Completer<ScheduleResponse>();
      api.homework = Completer<HomeworkResponse>();
      final queries = Future.wait<Object>([
        service.schedule(forceRefresh: true),
        service.homework(forceRefresh: true),
      ]);
      expect(await service.clearCache(), isTrue);
      api.schedule!.complete(
        const ScheduleResponse(
          terms: [],
          weeks: [],
          termId: 'T',
          weekNumber: 5,
          courses: [],
          exams: [],
        ),
      );
      api.homework!.complete(
        const HomeworkResponse(termName: '学期', termCode: 'T', items: []),
      );
      await queries;
      await OfflineCacheStore.shared.readHomework(_account);
      final disk = OfflineCacheStore(supportDirectory: () async => dir);
      expect(await disk.readSchedule(_account), isNull);
      expect(await disk.readHomework(_account), isNull);
    });

    test('后发的强制刷新先返回时，旧结果不能覆盖新快照', () async {
      final service = _session().resolveWorkspaceService();
      final first = api.today = Completer<TodayResponse>();
      final old = service.today(forceRefresh: true);
      final second = api.today = Completer<TodayResponse>();
      final fresh = service.today(forceRefresh: true);
      second.complete(const TodayResponse(date: '2026-12-21', courses: []));
      await fresh;
      first.complete(const TodayResponse(date: '2026-12-20', courses: []));
      await old;
      await OfflineCacheStore.shared.readToday(_account);
      final disk = OfflineCacheStore(supportDirectory: () async => dir);
      expect((await disk.readToday(_account))?.date, '2026-12-21');
    });

    test('退出期间迟到的今日课程不得重新写回磁盘', () async {
      final session = _session();
      final cache = OfflineCacheStore.shared;
      api.today = Completer<TodayResponse>();
      api.signingOut = Completer<void>();
      api.allowSignOut = Completer<void>();
      addTearDown(() {
        api.signingOut = null;
        api.allowSignOut = null;
        api.today = null;
      });
      await cache.saveToday(
        _account,
        const TodayResponse(date: '2026-12-20', courses: []),
      );
      expect(await cache.readToday(_account), isNotNull);
      final pending = session.resolveWorkspaceService().today(
        forceRefresh: true,
      );
      final logout = session.signOut();
      await api.signingOut!.future.timeout(const Duration(seconds: 3));
      // 模拟旧查询在 Rust 的登出排他锁取得之前返回。
      api.today!.complete(
        const TodayResponse(
          date: '2026-12-21',
          courses: [
            TodayCourse(name: '合成课程', time: '08:00-09:35', place: 'A101'),
          ],
        ),
      );
      try {
        await pending;
      } finally {
        api.allowSignOut!.complete();
      }
      await logout;
      await session.awaitPendingRevocation();
      await cache.readToday(_account); // 等待已排队的本机写入结束。
      final disk = OfflineCacheStore(supportDirectory: () async => dir);
      expect(
        (await disk.readToday(_account))?.date,
        isNull,
        reason: '新建缓存实例仍可从磁盘读到课程',
      );
    });
  });
}
