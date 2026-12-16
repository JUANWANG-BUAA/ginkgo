import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/evaluation.dart';
import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/application/student_service_links.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

class EvaluationPage extends StatefulWidget {
  const EvaluationPage({super.key, this.gateway, this.officialLinks});

  final TeachingEvaluationGateway? gateway;
  final StudentServiceLinksGateway? officialLinks;

  @override
  State<EvaluationPage> createState() => _EvaluationPageState();
}

class _EvaluationPageState extends State<EvaluationPage> {
  TeachingEvaluationReport? _data;
  FailureCode? _failure;
  bool _busy = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    if (widget.gateway != null) {
      _load(forceRefresh: false);
    }
  }

  @override
  void didUpdateWidget(EvaluationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway)) {
      _generation++;
      _data = null;
      _failure = null;
      _busy = false;
      if (widget.gateway != null) {
        _load(forceRefresh: false);
      }
    }
  }

  Future<void> _load({required bool forceRefresh}) async {
    final gateway = widget.gateway;
    if (_busy || gateway == null) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      if (_data == null) _failure = null;
    });
    TeachingEvaluationRead result;
    try {
      result = await gateway.loadTeachingEvaluation(forceRefresh: forceRefresh);
    } catch (_) {
      result = const TeachingEvaluationRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _failure = result.failure;
      if (result.data != null) {
        _data = result.data;
      } else if (result.failure == null) {
        _failure = FailureCode.changedResponse;
      }
    });
  }

  Future<void> _openOfficialEvaluation() async {
    final url = widget.officialLinks?.studentServiceUrl('official-evaluation');
    if (url == null || url.isEmpty) return;
    var opened = false;
    try {
      opened = await openSchoolLink(context, url);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) await showSchoolLinkError(context);
  }

  static Widget _statusChip(EvaluationCourseStatus status) => switch (status) {
    EvaluationCourseStatus.completed => const StatusChip.done(
      '已评教',
      compact: true,
    ),
    EvaluationCourseStatus.pending => const StatusChip.pending(
      '未评教',
      compact: true,
    ),
    EvaluationCourseStatus.unknown => const StatusChip.unknown(
      '待确认',
      compact: true,
    ),
  };

  static String _courseSubtitle(EvaluationCourseItem item) {
    final parts = <String>[];
    if (item.teacherName != null && item.teacherName!.isNotEmpty) {
      parts.add(item.teacherName!);
    }
    if (item.questionnaireName != null && item.questionnaireName!.isNotEmpty) {
      parts.add(item.questionnaireName!);
    } else if (item.category != null && item.category!.isNotEmpty) {
      parts.add(item.category!);
    }
    return parts.isEmpty ? '学校未提供授课教师与问卷分类' : parts.join(' · ');
  }

  static int _statusOrder(EvaluationCourseStatus status) => switch (status) {
    EvaluationCourseStatus.pending => 0,
    EvaluationCourseStatus.unknown => 1,
    EvaluationCourseStatus.completed => 2,
  };

  Widget _buildHero(BuildContext context, TeachingEvaluationReport data) {
    final termText = formatSchoolTerm(data.term);
    final eyebrow = termText.isEmpty ? '本学期课程评教' : '$termText · 课程评教';

    if (data.courses.isEmpty) {
      return MetricHeroCard(
        key: const Key('evaluation-empty-confirmed'),
        eyebrow: eyebrow,
        trailing: const SoftStatusTag(
          label: '暂无任务',
          icon: CupertinoIcons.checkmark_circle,
          tone: StatusTone.neutral,
        ),
        primaryValue: '0',
        primaryUnit: '门待评课程',
        compactPrimary: true,
        subtitle: '当前暂无待评教任务，官网暂未返回本学期课程。',
        semanticLabel: '$eyebrow，当前暂无待评教任务',
      );
    }

    final total = data.courses.length;
    final done = data.completedCount;
    final pending = data.pendingCount;
    final unknown = data.unknownCount;
    final doneRatio = (done / total).clamp(0.0, 1.0);
    final donePct = (doneRatio * 100).round();
    final allDone = pending == 0 && unknown == 0;

    final tag = pending > 0
        ? SoftStatusTag(label: '待评 $pending 门', tone: StatusTone.pending)
        : unknown > 0
        ? SoftStatusTag(label: '待确认 $unknown 门', tone: StatusTone.uncertain)
        : const SoftStatusTag(label: '全部完成', tone: StatusTone.success);

    return MetricHeroCard(
      eyebrow: eyebrow,
      trailing: tag,
      primaryValue: '$done / $total',
      primaryUnit: '门已评',
      subtitle: allDone ? '本学期全部课程已完成评价' : '已完成 $donePct%',
      visual: SemanticProgressBar(
        ratio: doneRatio,
        fillColor: GinkgoColors.accent.resolveFrom(context),
        semanticLabel: '课程评教完成比例',
        semanticValue: '$donePct%',
      ),
      visualLeadingCaption: '已完成 $donePct%',
      visualTrailingCaption: pending > 0 ? '剩余 $pending 门' : null,
      breakdown: [
        MetricBreakdownItem(
          label: '已评教',
          value: '$done 门',
          valueColor: GinkgoColors.statusSuccess.resolveFrom(context),
        ),
        MetricBreakdownItem(
          label: '待评教',
          value: '$pending 门',
          valueColor: pending > 0
              ? GinkgoColors.statusPending.resolveFrom(context)
              : null,
        ),
        if (unknown > 0) MetricBreakdownItem(label: '待确认', value: '$unknown 门'),
        MetricBreakdownItem(label: '总计', value: '$total 门'),
      ],
    );
  }

  Widget? _buildTrailing(bool desktop) {
    if (widget.gateway == null) return null;
    return SensitiveBalanceToolbar(
      desktop: desktop,
      busy: _busy,
      refreshKey: const Key('evaluation-refresh'),
      refreshLabel: '刷新评教状态',
      onRefresh: () => _load(forceRefresh: true),
    );
  }

  List<Widget> _buildChildren(
    BuildContext context,
    TeachingEvaluationReport? data,
    FailureCode? failure,
  ) {
    final officialUrl = widget.officialLinks?.studentServiceUrl(
      'official-evaluation',
    );
    final sortedCourses = data == null
        ? const <EvaluationCourseItem>[]
        : (List<EvaluationCourseItem>.of(data.courses)
            ..sort((a, b) => _statusOrder(a.status) - _statusOrder(b.status)));

    return [
      if (widget.gateway == null)
        const AppleSection(
          children: [
            AppleEmptyState(
              title: '暂不支持查询',
              description: '当前服务未提供课程评教状态查询能力。',
              icon: CupertinoIcons.checkmark_rectangle,
            ),
          ],
        )
      else if (data == null && _busy)
        const AppleSection(
          children: [GinkgoLoadingView(label: '正在读取课程评教任务…')],
        )
      else if (data == null && failure != null)
        AppleSection(
          children: [
            AppleEmptyState(
              key: const Key('evaluation-feedback'),
              title: failureMessage(failure),
              description: '请检查网络连接后重试，或直接前往官网查看。',
              error: true,
              action: '重试',
              onAction: () => _load(forceRefresh: true),
            ),
          ],
        )
      else if (data != null) ...[
        DataFreshnessHeader(
          text: data.stale || failure != null
              ? '上次读取 ${schoolClockLabel(data.fetchedAt)}；当前展示旧快照'
              : '更新于 ${schoolClockLabel(data.fetchedAt)}'
                    '${data.fromCache ? ' · 缓存' : ''}',
          isStale: data.stale || failure != null,
        ),
        if (failure != null)
          InlineStatusBanner(
            key: const Key('evaluation-feedback'),
            message: '${failureMessage(failure)}，正在保留上次读取结果。',
            onRetry: _busy ? null : () => _load(forceRefresh: true),
          ),
        _buildHero(context, data),
      ],
      if (officialUrl != null && officialUrl.isNotEmpty)
        AppleSection(
          header: const Text('官方入口'),
          children: [
            AppleListTile(
              key: const Key('evaluation-official-link'),
              leading: const GinkgoIconTile(
                icon: CupertinoIcons.globe,
                size: 34,
                iconSize: 18,
                color: GinkgoColors.accent,
              ),
              leadingSize: 34,
              title: const Text('前往学校评教系统'),
              subtitle: const Text('在官网核对评教开放时间并提交教学评价'),
              trailing: const CupertinoListTileChevron(),
              onTap: _openOfficialEvaluation,
            ),
          ],
        ),
      if (data != null && data.courses.isEmpty)
        const AppleSection(
          header: Text('评教说明'),
          children: [
            AppleListTile(
              leading: GinkgoIconTile(
                icon: CupertinoIcons.arrow_2_circlepath,
                size: 34,
                iconSize: 18,
                color: GinkgoColors.statusUncertain,
              ),
              leadingSize: 34,
              title: Text('同步范围'),
              subtitle: Text('仅读取本学期已下发的评教课程与状态'),
            ),
            AppleListTile(
              leading: GinkgoIconTile(
                icon: CupertinoIcons.doc_text,
                size: 34,
                iconSize: 18,
                color: GinkgoColors.statusUncertain,
              ),
              leadingSize: 34,
              title: Text('提交方式'),
              subtitle: Text('教学评价需在学校官网评教系统中完成'),
            ),
          ],
        ),
      if (sortedCourses.isNotEmpty)
        AppleSection(
          header: Text('课程明细（${sortedCourses.length} 门）'),
          children: [
            for (final course in sortedCourses)
              AppleListTile(
                key: ValueKey('eval-course-${course.id}'),
                leading: GinkgoIconTile(
                  icon: course.status == EvaluationCourseStatus.completed
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.doc_checkmark,
                  size: 34,
                  iconSize: 18,
                  color: course.status == EvaluationCourseStatus.completed
                      ? GinkgoColors.accent
                      : GinkgoColors.resourceBlue,
                ),
                leadingSize: 34,
                title: Text(course.courseName),
                subtitle: Text(_courseSubtitle(course)),
                trailing: _statusChip(course.status),
              ),
          ],
        ),
      const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final failure = _failure;
    return AdaptiveGroupedPageScaffold(
      title: '课程评教',
      section: '学业',
      subtitle: '学期教学评价进度与待评课程',
      icon: CupertinoIcons.checkmark_seal,
      trailingBuilder: _buildTrailing,
      onRefresh: widget.gateway == null
          ? null
          : () => _load(forceRefresh: true),
      children: _buildChildren(context, data, failure),
    );
  }
}
