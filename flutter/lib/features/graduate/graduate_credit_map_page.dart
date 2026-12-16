import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate_credit_map.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'graduate_credit_map_widgets.dart';
import 'graduate_presentation.dart';

Future<void> refreshGraduateCreditMap(
  RefreshSection<GraduateCreditMapRead> target,
  GraduateCreditMapGateway? gateway, {
  bool force = false,
}) {
  if (gateway == null) return Future.value();
  return target.refresh(
    () async {
      GraduateCreditMapRead result;
      try {
        result = await gateway.graduateCreditMap(forceRefresh: force);
      } on TimeoutException {
        result = const GraduateCreditMapRead(
          issue: GraduateCreditReadIssue(GraduateCreditIssueKind.timeout),
        );
      } catch (_) {
        result = const GraduateCreditMapRead(
          issue: GraduateCreditReadIssue(GraduateCreditIssueKind.unknown),
        );
      }
      final authentication =
          result.issue?.kind == GraduateCreditIssueKind.authentication;
      if (authentication) target.value = null;
      return SectionResult(
        value: authentication || result.data == null ? null : result,
        error:
            result.issue?.message ??
            (result.data == null ? '暂未取得可确认的执行报告' : null),
      );
    },
    fallbackError: '暂未取得可确认的执行报告',
    force: force,
  );
}

class GraduateCreditMapView extends StatelessWidget {
  const GraduateCreditMapView({
    super.key,
    required this.report,
    required this.supported,
    this.embedSummary = true,
    this.collapsibleNodes = false,
    this.onOpenCategory,
  });

  final RefreshSection<GraduateCreditMapRead> report;
  final bool supported;
  final bool embedSummary;
  final bool collapsibleNodes;
  final ValueChanged<String>? onOpenCategory;

  List<Widget> children(BuildContext context) {
    final read = report.value;
    final data = read?.data;
    final groups = data == null
        ? const <GraduateCreditCategoryGroup>[]
        : groupGraduateCreditNodes(data.nodes);
    return [
      if (!supported)
        const GraduateCreditMapNotice('当前服务未接入学分地图；未发起学校读取，不能据此判断接口失效'),
      if (report.loading && data == null)
        const Padding(
          padding: EdgeInsets.all(GinkgoSpacing.xl),
          child: GinkgoActivity(size: GinkgoSpacing.xl),
        ),
      if (report.error case final error?)
        GraduateCreditMapNotice(
          '${data == null ? '' : '保留上次成功内容。'}$error',
          warning: true,
        ),
      if (read?.stale == true && report.error == null)
        const GraduateCreditMapNotice('当前显示上次成功内容，尚未取得最新报告', warning: true),
      if (data != null) ...[
        if (data.notice case final notice?) GraduateCreditMapNotice(notice),
        if (data.isEmpty) const GraduateCreditMapNotice('学校返回的执行报告暂无条目'),
        if (embedSummary && data.summary != null)
          GraduateCreditMapNodeCard(node: data.summary!, summary: true),
        if (embedSummary && !data.isEmpty && data.summary == null)
          const GraduateCreditMapNotice(
            '未提供可确认的执行报告总进度。以下可能是方案课程池，不推算总学分或毕业缺口。',
            warning: true,
          ),
        for (var i = 0; i < groups.length; i++)
          AppleSection(
            compactHeader: i == 0 || groups[i].parentNode == null,
            header: groups[i].parentNode == null
                ? TodaySectionHeader(
                    title: groups[i].title,
                    badge: '${groups[i].children.length} 个课组',
                  )
                : null,
            children: [
              if (groups[i].parentNode != null)
                GraduateCreditMapNodeCard(
                  node: groups[i].parentNode!,
                  embedded: true,
                  collapsible: collapsibleNodes,
                  onOpenCategory: onOpenCategory == null
                      ? null
                      : () => onOpenCategory!(groups[i].parentNode!.title),
                ),
              for (final child in groups[i].children)
                GraduateCreditMapNodeCard(
                  node: child.node,
                  displayTitle: child.shortTitle,
                  indented: groups[i].parentNode != null,
                  embedded: true,
                  collapsible: collapsibleNodes,
                  onOpenCategory: onOpenCategory == null
                      ? null
                      : () => onOpenCategory!(child.node.title),
                ),
            ],
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => Column(children: children(context));
}

/// Parent supplies an account-scoped gateway and identity. This page never
/// reads credentials, raw school fields, or global native commands.
class GraduateCreditMapPage extends StatefulWidget {
  const GraduateCreditMapPage({
    super.key,
    required this.service,
    this.accountId,
  });

  final GraduateCreditMapGateway? service;
  final String? accountId;

  @override
  State<GraduateCreditMapPage> createState() => _GraduateCreditMapPageState();
}

class _GraduateCreditMapPageState extends State<GraduateCreditMapPage> {
  late RefreshSection<GraduateCreditMapRead> report;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    report = RefreshSection()..addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load({bool force = false}) =>
      refreshGraduateCreditMap(report, widget.service, force: force);

  @override
  void didUpdateWidget(covariant GraduateCreditMapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.accountId != widget.accountId) {
      report.dispose();
      _attach();
    }
  }

  @override
  void dispose() {
    report.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supported = widget.service != null;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: CustomScrollView(
        key: const Key('graduate-credit-map-scroll'),
        slivers: [
          ApplePageHeader(
            largeTitle: const Text('研究生学分地图'),
            section: '研究生教务',
            subtitle: '培养方案学分执行情况',
            icon: CupertinoIcons.chart_bar,
            trailing: AppleToolbarButton(
              label: '刷新学分地图',
              busy: report.loading,
              onPressed: supported && !report.loading
                  ? () => _load(force: true)
                  : null,
              child: report.loading
                  ? const GinkgoActivity(size: 17)
                  : const Icon(CupertinoIcons.refresh),
            ),
          ),
          SliverList.list(
            children: GraduateCreditMapView(
              report: report,
              supported: supported,
            ).children(context),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
          ),
        ],
      ),
    );
  }
}
