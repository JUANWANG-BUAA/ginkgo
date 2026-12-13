import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/query_cache_scope.dart';
import 'package:ginkgo_mirror/workspace/workspace_connection_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';

import 'mirror_widget_test.dart'
    show mockLocalTaskSupportDirectory, homeworkFixture;
import 'workspace_navigation_test.dart' show WorkspaceService;

class _School extends WorkspaceService {
  final homeworkRequests = <Completer<HomeworkResponse>>[];
  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) {
    final result = Completer<HomeworkResponse>();
    homeworkRequests.add(result);
    return result.future;
  }
}

const _empty = HomeworkResponse(
  termName: '新学期',
  termCode: 'new',
  rolesComplete: true,
  items: [],
);
void main() {
  setUp(mockLocalTaskSupportDirectory);
  test('due order is stable for equal, invalid, and absent deadlines', () {
    final items = [
      for (final (id, due) in [
        ('invalid', '???'),
        ('first', '2026-10-01'),
        ('second', '2026-10-01'),
        ('absent', null),
        ('earlier', '2026-09-30'),
      ])
        HomeworkItem(
          id: id,
          title: id,
          courseName: '课程',
          dueAt: due,
          status: HomeworkStatus.pending,
        ),
    ];
    sortHomeworkByDue(items);
    expect(items.map((e) => e.id), [
      'earlier',
      'first',
      'second',
      'invalid',
      'absent',
    ]);
  });

  testWidgets(
    'Today and Homework join cold reads, preserve stale data, then share successful empty results',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final service = _School();
      await t.pumpWidget(GinkgoApp(service: service));
      await t.pump();
      Future<void> go(String name) async {
        await t.tap(
          find.descendant(
            of: find.byType(CupertinoTabBar),
            matching: find.text(name),
          ),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 350));
      }

      await go('作业');
      expect(service.homeworkRequests, hasLength(1));
      service.homeworkRequests.single.complete(homeworkFixture);
      await t.pumpAndSettle();
      expect(find.text('作业二'), findsOneWidget);
      Future<void> refresh(HomeworkResponse response) async {
        final count = service.homeworkRequests.length;
        final retry = find.byKey(const Key('homework-retry-stale'));
        await t.tap(
          count == 1 ? find.byIcon(CupertinoIcons.refresh).first : retry,
        );
        await t.pump();
        expect(service.homeworkRequests, hasLength(count + 1));
        service.homeworkRequests.last.complete(response);
        await t.pumpAndSettle();
      }

      await refresh(
        const HomeworkResponse(
          termName: '',
          termCode: '',
          items: [],
          failure: FailureCode.networkUnreachable,
        ),
      );
      expect(find.text('作业二'), findsOneWidget);
      expect(find.textContaining('正在显示上次结果'), findsOneWidget);
      await go('今天');
      await t.pumpAndSettle();
      expect(find.text('作业二'), findsOneWidget);
      await go('作业');
      await refresh(_empty);
      await go('今天');
      await t.pumpAndSettle();
      expect(find.text('作业二'), findsNothing);
      expect(service.homeworkRequests, hasLength(3));
    },
  );

  testWidgets(
    'clearing the workspace evicts shared reads and rejects late values',
    (t) async {
      final service = _School();
      await t.pumpWidget(GinkgoApp(service: service));
      await t.pump();
      expect(service.homeworkRequests, hasLength(1));
      QueryCacheScope.invalidate(
        t.element(find.byKey(const Key('today-scroll'))),
      );
      await t.pump();
      await t.pump();
      expect(service.homeworkRequests, hasLength(2));
      service.homeworkRequests.last.complete(_empty);
      service.homeworkRequests.first.complete(homeworkFixture);
      await t.pumpAndSettle();
      expect(find.text('作业二'), findsNothing);
    },
  );

  testWidgets(
    'account change never shares old work even if the gateway instance is reused',
    (t) async {
      final service = _School();
      for (final user in ['A', 'B']) {
        await t.pumpWidget(GinkgoApp(service: service, accountId: user));
        await t.pump();
      }
      expect(service.homeworkRequests, hasLength(2));
      service.homeworkRequests.last.complete(_empty);
      service.homeworkRequests.first.complete(homeworkFixture);
      await t.pumpAndSettle();
      expect(find.text('作业二'), findsNothing);
    },
  );

  for (final tab in ['today', 'homework']) {
    testWidgets(
      'expired offline session on $tab shows its actual login action',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.reset);
        final prefs = AppPreferences(writer: (_) async {})..lastMobileTab = tab;
        addTearDown(prefs.dispose);
        int calls = 0;
        await t.pumpWidget(
          GinkgoApp(
            service: WorkspaceService(),
            preferences: prefs,
            offlineState: WorkspaceOfflineState.offline,
            offlineReauthNeeded: true,
            offlineMessage: '登录已过期，当前显示离线缓存',
            onRetryRestore: () async {
              calls++;
            },
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('重试连接'), findsNothing);
        await t.tap(find.text('重新登录'));
        expect(calls, 1);
      },
    );
  }

  testWidgets(
    'offline message respects landscape cutouts and collapsed Mac chrome',
    (t) async {
      await t.pumpWidget(
        ginkgoApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              padding: EdgeInsets.symmetric(horizontal: 48),
            ),
            child: DesktopContentScope(
              paneWidth: 800,
              sidebarCollapsed: true,
              child: SessionReauthScope(
                onReauthenticate: null,
                offlineState: WorkspaceOfflineState.offline,
                onRetryRestore: () async {},
                child: const WorkspaceConnectionFrame(
                  destination: 'schedule',
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      final icon = t.getRect(find.byIcon(CupertinoIcons.wifi_slash));
      expect(icon.left, greaterThanOrEqualTo(48));
      expect(icon.top, greaterThanOrEqualTo(32));
      expect(t.getRect(find.text('重试连接')).right, lessThanOrEqualTo(752));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );
}
