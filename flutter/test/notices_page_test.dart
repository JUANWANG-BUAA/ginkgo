@Tags(['widget'])
library;

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/features/notices/notices_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';

import 'test_harness.dart';

class _FakeNoticeGateway extends Fake implements NoticeGateway {
  _FakeNoticeGateway({
    this.nextRead,
    this.pending,
  });

  @override
  bool get isDemo => false;

  NoticesRead Function(bool forceRefresh)? nextRead;
  Completer<NoticesRead>? pending;
  int calls = 0;

  @override
  Future<NoticesRead> notices({bool forceRefresh = false}) {
    calls++;
    final completer = pending;
    if (completer != null && !completer.isCompleted) {
      return completer.future;
    }
    final handler = nextRead;
    if (handler != null) {
      return Future.value(handler(forceRefresh));
    }
    return Future.value(const NoticesRead(data: []));
  }
}

const _sampleNotices = [
  Notice(
    title: '合成通知：关于秋季学期选课退补选安排',
    summary: '请在教务系统规定时间内完成退补选确认。',
    publishedAt: '2026-10-20',
    url: 'https://jiaowu.buaa.edu.cn/info/1001.htm',
  ),
  Notice(
    title: '合成通知：无摘要条目',
    summary: '',
    publishedAt: '2026-10-18',
    url: 'javascript:alert(1)',
  ),
];

void main() {
  testWidgets('renders loading, notice list, summary count, and detail route', (
    tester,
  ) async {
    final pending = Completer<NoticesRead>();
    final gateway = _FakeNoticeGateway(pending: pending);
    Uri? launchedUri;

    configureTestViewport(tester);
    await tester.pumpWidget(
      ginkgoApp(
        externalLinkLauncher: (uri) async {
          launchedUri = uri;
          return true;
        },
        home: NoticesPage(service: gateway),
      ),
    );
    await tester.pump();
    expect(find.text('正在读取校园通知…'), findsOneWidget);

    pending.complete(const NoticesRead(data: _sampleNotices));
    await tester.pumpAndSettle();

    expect(find.text('2 条'), findsOneWidget);
    expect(find.text('合成通知：关于秋季学期选课退补选安排'), findsOneWidget);

    // Open mobile detail page and launch official HTTPS link.
    await tester.tap(find.byKey(const ValueKey('notice-item-0')));
    await tester.pumpAndSettle();
    expect(find.text('通知详情'), findsOneWidget);
    expect(find.text('请在教务系统规定时间内完成退补选确认。'), findsOneWidget);

    await tester.tap(find.text('在浏览器查看原文'));
    await tester.pumpAndSettle();
    expect(launchedUri, Uri.parse('https://jiaowu.buaa.edu.cn/info/1001.htm'));

    // Return and open notice with empty summary and unsafe URL scheme.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('notice-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('列表未提供摘要，请查看官网原文。'), findsOneWidget);
    launchedUri = null;
    await tester.tap(find.text('在浏览器查看原文'));
    await tester.pumpAndSettle();
    expect(launchedUri, isNull);
    expect(find.textContaining('无法打开'), findsOneWidget);
  });

  testWidgets('distinguishes confirmed empty state from read failure', (
    tester,
  ) async {
    var shouldFail = true;
    final gateway = _FakeNoticeGateway(
      nextRead: (_) => shouldFail
          ? const NoticesRead(failure: FailureCode.networkUnreachable)
          : const NoticesRead(data: []),
    );

    await pumpGinkgoPage(tester, home: NoticesPage(service: gateway));
    await tester.pumpAndSettle();

    expect(find.textContaining('无法连接网络'), findsOneWidget);
    expect(find.text('暂无校园通知'), findsNothing);

    shouldFail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('暂无校园通知'), findsOneWidget);
  });

  testWidgets('preserves prior notices snapshot when forced refresh fails', (
    tester,
  ) async {
    var failNext = false;
    final gateway = _FakeNoticeGateway(
      nextRead: (_) => failNext
          ? const NoticesRead(failure: FailureCode.serviceUnavailable)
          : const NoticesRead(data: _sampleNotices),
    );

    await pumpGinkgoPage(tester, home: NoticesPage(service: gateway));
    await tester.pumpAndSettle();
    expect(find.text('合成通知：关于秋季学期选课退补选安排'), findsOneWidget);

    failNext = true;
    await tester.tap(find.bySemanticsLabel('刷新校园通知'));
    await tester.pumpAndSettle();

    expect(find.textContaining('暂时不可用'), findsOneWidget);
    expect(find.text('正在显示上次结果。'), findsOneWidget);
    expect(find.text('合成通知：关于秋季学期选课退补选安排'), findsOneWidget);
  });

  testWidgets('gateway replacement discards late response from prior gateway', (
    tester,
  ) async {
    final staleCompleter = Completer<NoticesRead>();
    final oldGateway = _FakeNoticeGateway(pending: staleCompleter);
    final newGateway = _FakeNoticeGateway(
      nextRead: (_) => const NoticesRead(
        data: [
          Notice(
            title: '新服务通知',
            summary: '新实例结果',
            publishedAt: '2026-10-21',
            url: 'https://news.buaa.edu.cn/info/2002.htm',
          ),
        ],
      ),
    );

    configureTestViewport(tester);
    await tester.pumpWidget(ginkgoApp(home: NoticesPage(service: oldGateway)));
    await tester.pump();
    expect(find.text('正在读取校园通知…'), findsOneWidget);

    await tester.pumpWidget(ginkgoApp(home: NoticesPage(service: newGateway)));
    await tester.pumpAndSettle();
    expect(find.text('新服务通知'), findsOneWidget);

    // Late reply from old gateway must never overwrite new gateway's list.
    staleCompleter.complete(const NoticesRead(data: _sampleNotices));
    await tester.pumpAndSettle();
    expect(find.text('新服务通知'), findsOneWidget);
    expect(find.text('合成通知：关于秋季学期选课退补选安排'), findsNothing);
  });

  testWidgets('desktop split pane selects and closes notice detail inline', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final gateway = _FakeNoticeGateway(
        nextRead: (_) => const NoticesRead(data: _sampleNotices),
      );

      await pumpGinkgoPage(
        tester,
        viewport: GinkgoTestViewports.desktop,
        home: DesktopContentScope(
          paneWidth: 1080,
          sidebarCollapsed: false,
          child: NoticesPage(service: gateway),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('选择一条校园通知'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notice-item-0')));
      await tester.pumpAndSettle();
      expect(find.text('请在教务系统规定时间内完成退补选确认。'), findsOneWidget);

      await tester.tap(find.byKey(const Key('notice-detail-close')));
      await tester.pumpAndSettle();
      expect(find.text('选择一条校园通知'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
