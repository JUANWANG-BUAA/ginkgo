import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show SelectableText;
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'package:ginkgo_mirror/application/shuttle.dart';

import 'shuttle_widgets.dart';

/// Official shuttle timetable. Only the published page is shown: the app does
/// not guess live seat counts and never proxies ticketing.
class ShuttlePage extends StatefulWidget {
  const ShuttlePage({super.key, required this.service, this.now});
  final ShuttleGateway service;

  /// Beijing wall time used by the first-screen plan; tests inject it so the
  /// selection never depends on the device clock or timezone.
  final DateTime? now;
  @override
  State<ShuttlePage> createState() => _ShuttlePageState();
}

class _ShuttlePageState extends State<ShuttlePage> with WidgetsBindingObserver {
  ShuttleTimetable? timetable;
  String source = '';
  String? error;
  bool busy = false;
  int _generation = 0;
  bool _pendingReload = false;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startClock();
    load();
  }

  /// The first-screen plan is derived from the wall clock, so it must advance
  /// while the page stays open across a departure minute. Local recompute
  /// only: no timer-driven school requests.
  void _startClock() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startClock();
      if (mounted) setState(() {});
    } else {
      _clock?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ShuttlePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.service, widget.service)) {
      timetable = null;
      source = '';
      error = null;
      busy = false;
      _pendingReload = false;
      load();
    }
  }

  Future<void> load() async {
    // A reload request during an in-flight read is remembered and rerun once
    // it settles, never silently dropped.
    if (busy) {
      _pendingReload = true;
      return;
    }
    final generation = ++_generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.service.shuttleTimetable();
      if (!mounted || generation != _generation) return;
      final decoded = result.data;
      if (result.failure == null && decoded != null) {
        setState(() {
          timetable = decoded;
          source = decoded.source;
        });
      } else {
        // A failed refresh keeps the timetable already on screen and only adds
        // the notice; an unexplained empty response still explains itself.
        setState(
          () => error = result.failure == null
              ? '时刻表读取未完成，请稍后重试'
              : failureMessage(result.failure),
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => error = '时刻表读取未完成，请稍后重试');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => busy = false);
      }
    }
    if (!mounted || generation != _generation) return;
    if (_pendingReload) {
      _pendingReload = false;
      await load();
    }
  }

  Future<void> openOfficial({bool live = false}) async {
    final uri = Uri.tryParse(live ? (timetable?.liveSource ?? '') : source);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      await _showOfficialDialog(
        '官方页面暂不可用',
        const Text('尚未取得有效的官方页面地址，请刷新时刻表后重试。'),
      );
      return;
    }
    final generation = _generation;
    final opened = await openSchoolLink(context, uri.toString());
    if (opened || !mounted || generation != _generation) return;
    await _showOfficialDialog(
      '未能打开浏览器',
      SelectableText(
        '请手动访问：\n$uri',
        contextMenuBuilder: (context, editableText) =>
            CupertinoAdaptiveTextSelectionToolbar.buttonItems(
              anchors: editableText.contextMenuAnchors,
              buttonItems: editableText.contextMenuButtonItems,
            ),
      ),
    );
  }

  Future<void> _showOfficialDialog(String title, Widget content) =>
      showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: Text(title),
          content: content,
          actions: [
            CupertinoDialogAction(
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent ?? false) {
                  Navigator.pop(context);
                }
              },
              child: const Text('知道了'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final clock = widget.now ?? todaySchoolNow(DateTime.now());
    final nowMinute = clock.hour * 60 + clock.minute;
    final tables = timetable?.tables ?? const <ShuttleTable>[];
    final hasLiveSource = timetable?.liveSource.isNotEmpty == true;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: CustomScrollView(
        key: const Key('shuttle-scroll'),
        slivers: [
          ApplePageHeader(
            largeTitle: const Text('校车'),
            section: '校园生活',
            subtitle: '计划班次与实时余票，分开核对',
            icon: CupertinoIcons.bus,
            border: null,
            trailing: AppleToolbarButton(
              key: const Key('shuttle-refresh'),
              label: '刷新校车时刻表',
              busy: busy,
              onPressed: busy ? null : load,
              child: busy
                  ? const GinkgoActivity(size: 17)
                  : const Icon(CupertinoIcons.refresh, size: 22),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                if (tables.isNotEmpty)
                  ShuttlePlanSection(
                    runs: timetable!.todayRuns(clock),
                    clock: clock,
                  ),
                SummaryStrip(
                  items: [
                    SummaryItem(
                      '今日班次',
                      timetable == null
                          ? '未读取'
                          : '${timetable!.todayRuns(clock).length} 班',
                      icon: timetable == null
                          ? CupertinoIcons.question_circle
                          : CupertinoIcons.bus,
                      tone: timetable == null
                          ? StatusTone.uncertain
                          : StatusTone.neutral,
                    ),
                    SummaryItem(
                      '时刻表分区',
                      timetable == null ? '未读取' : '${tables.length} 个',
                      icon: timetable == null
                          ? CupertinoIcons.question_circle
                          : CupertinoIcons.list_bullet,
                      tone: timetable == null
                          ? StatusTone.uncertain
                          : StatusTone.neutral,
                    ),
                  ],
                ),
                AppleSection(
                  header: const Text('官方入口'),
                  children: [
                    AppleListTile(
                      key: const Key('shuttle-live-official'),
                      leading: GinkgoIconTile(
                        icon: CupertinoIcons.ticket,
                        size: GinkgoIconTokens.md,
                        iconSize: GinkgoIconTokens.glyphMd,
                        color: hasLiveSource
                            ? GinkgoColors.resourceBlue
                            : AppleDesign.statusUncertain,
                      ),
                      title: Text(hasLiveSource ? '前往官方页面核对余票' : '应用内暂未接入实时余票'),
                      subtitle: Text(
                        hasLiveSource
                            ? '需完成学校认证 · 应用内不读取实时数据'
                            : '请查看下方公开时刻表',
                      ),
                      trailing: hasLiveSource
                          ? const CupertinoListTileChevron()
                          : null,
                      onTap: hasLiveSource
                          ? () => openOfficial(live: true)
                          : null,
                    ),
                    AppleListTile(
                      key: const Key('shuttle-official'),
                      title: const Text('查看时刻表原文'),
                      leading: const GinkgoIconTile(
                        icon: CupertinoIcons.arrow_up_right_square,
                        size: GinkgoIconTokens.md,
                        iconSize: GinkgoIconTokens.glyphMd,
                        color: GinkgoColors.accent,
                      ),
                      trailing: const CupertinoListTileChevron(),
                      onTap: openOfficial,
                    ),
                  ],
                ),
                if (busy && timetable == null)
                  const GinkgoLoadingView(label: '正在读取校车时刻表…'),
                if (error != null)
                  AppleSection(children: [AppleListTile(title: Text(error!))]),
                if (timetable != null && timetable!.tables.isEmpty && !busy)
                  const AppleSection(
                    children: [
                      AppleListTile(
                        title: Text('暂时没有可显示的时刻表'),
                        subtitle: Text('官方页面结构可能已变化，请到官方页面查看。'),
                      ),
                    ],
                  ),
                for (final table in tables)
                  for (final section in table.sections)
                    ShuttleTableSection(
                      section: section,
                      leftName: table.left,
                      rightName: table.right,
                      nowMinute: nowMinute,
                    ),
                // The former ListView sat inside SafeArea; keep the bottom inset
                // now that the page is a sliver list.
                SizedBox(height: GinkgoSpacing.xl + MediaQuery.paddingOf(context).bottom),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
