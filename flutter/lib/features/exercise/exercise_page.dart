import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/exercise.dart';
import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/application/student_service_links.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

class ExercisePage extends StatefulWidget {
  const ExercisePage({
    super.key,
    required this.gateway,
    this.officialLinks,
    this.demo = false,
  });
  final ExerciseGateway? gateway;
  final StudentServiceLinksGateway? officialLinks;
  final bool demo;
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  late RefreshSection<ExerciseCounts> section;
  bool _showExplanation = false;
  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    section = RefreshSection<ExerciseCounts>()..addListener(changed);
    if (widget.gateway != null) load();
  }

  void changed() {
    // Only act on results accepted by the section's deadline and generation.
    if (section.failure == FailureCode.sessionExpired ||
        section.failure == FailureCode.moduleAuthRequired) {
      section.value = null;
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(ExercisePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway) ||
        oldWidget.demo != widget.demo) {
      section.dispose();
      _showExplanation = false;
      start();
    }
  }

  @override
  void dispose() {
    section.dispose();
    super.dispose();
  }

  Future<void> load() {
    final gateway = widget.gateway;
    if (gateway == null) return Future.value();
    return section.refresh(() async {
      final response = await gateway.exerciseCounts();
      final failure =
          response.failure ??
          (response.data == null ? FailureCode.changedResponse : null);
      return SectionResult(
        value: failure == null ? response.data : null,
        failure: failure,
        error: failure == null ? null : failureMessage(failure),
      );
    }, fallbackError: '未能更新锻炼次数');
  }

  Future<void> openPortal() async {
    final url = widget.officialLinks?.studentServiceUrl('official-exercise');
    if (url == null || !await openSchoolLink(context, url)) {
      if (mounted) await showSchoolLinkError(context);
    }
  }

  String _count(int? value) => value == null ? '未确认' : '$value 次';

  Widget _week(ExerciseCounts data) {
    final week = data.week;
    final limit = data.weekLimit;
    final known = week != null && limit != null && limit > 0;
    final value = known ? '$week / $limit 次' : _count(week);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: GinkgoSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(known && week >= limit ? '已达本周上限' : '本周打卡'),
              Text(
                value,
                style: GinkgoTypography.headline.copyWith(
                  fontFeatures: GinkgoTypography.tabularDigits,
                  color: CupertinoTheme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          if (known) ...[
            const SizedBox(height: GinkgoSpacing.md),
            SemanticProgressBar(
              key: const Key('exercise-week-progress'),
              ratio: week / limit,
              semanticLabel: '本周打卡',
              semanticValue: '已打卡 $week 次，上限 $limit 次',
              fillColor: CupertinoTheme.of(context).primaryColor,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = section.value;
    final issue = section.error;
    final gateway = widget.gateway;
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: SafeArea(
        child: CustomScrollView(
          key: const Key('exercise-scroll'),
          slivers: [
            AppleRefreshPageHeader(
              title: '阳光打卡与 TD',
              fitTitle: true,
              section: '校园',
              subtitle: '本学期课外锻炼',
              icon: CupertinoIcons.sun_max_fill,
              refreshLabel: gateway == null ? null : '刷新锻炼次数',
              busy: section.loading,
              onRefresh: gateway == null ? null : load,
            ),
            if (gateway != null) CupertinoSliverRefreshControl(onRefresh: load),
            SliverList.list(
              children: [
                if (widget.demo)
                  const Padding(
                    padding: GinkgoSpacing.edgeInsetsPage,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusChip(
                        label: '演示数据',
                        icon: CupertinoIcons.info_circle,
                        tone: StatusTone.accent,
                      ),
                    ),
                  ),
                if (gateway == null)
                  const AppleStatusSection(
                    title: '当前服务不支持查询',
                    description: '可通过北航小程序查看个人锻炼记录。',
                  ),
                if (section.loading && data == null)
                  const AppleSection(
                    children: [GinkgoLoadingView(label: '正在查询锻炼次数…')],
                  ),
                if (issue != null)
                  AppleStatusSection(
                    title: issue,
                    description: data != null
                        ? '显示上次查询结果。'
                        : section.failure == FailureCode.moduleAuthRequired
                        ? '请前往官方平台核对登录状态。'
                        : '可稍后重试，或在官方平台查看。',
                    error: true,
                    onAction: load,
                  ),
                if (data != null) ...[
                  MetricHeroCard(
                    eyebrow: '本学期锻炼合计',
                    primaryValue: _count(data.total),
                    subtitle: data.total == null ? '部分次数未确认，暂不计算合计。' : null,
                    breakdown: [
                      MetricBreakdownItem(
                        label: '阳光认定',
                        value: _count(data.credited),
                      ),
                      MetricBreakdownItem(
                        label: 'TD 线',
                        value: _count(data.td),
                      ),
                      MetricBreakdownItem(
                        label: '赛事奖励折算',
                        value: _count(data.rewards),
                      ),
                    ],
                  ),
                  AppleSection(
                    header: const Text('阳光打卡'),
                    children: [
                      _week(data),
                      if (data.target case final target? when target > 0)
                        AppleListTile(
                          title: const Text('学期目标'),
                          additionalInfo: Text(_count(target)),
                        ),
                      AppleListTile(
                        title: const Text('学期已提交'),
                        additionalInfo: Text(_count(data.submitted)),
                      ),
                      Semantics(
                        expanded: _showExplanation,
                        child: AppleListTile(
                          key: const Key('exercise-explanation'),
                          title: const Text('次数怎么算？'),
                          subtitle: _showExplanation
                              ? const Text(
                                  '合计为阳光认定、TD 线和赛事奖励折算之和。已提交的打卡不一定都能认定。本周次数最多显示到学校规定的上限。',
                                )
                              : null,
                          trailing: Icon(
                            _showExplanation
                                ? CupertinoIcons.chevron_up
                                : CupertinoIcons.chevron_down,
                            size: GinkgoIconTokens.chevron,
                          ),
                          onTap: () => setState(
                            () => _showExplanation = !_showExplanation,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                AppleSection(
                  header: const Text('记录与打卡'),
                  footer: const Text('TD 线次数可能延迟同步。具体认定和截止安排以当学期体育部通知为准。'),
                  children: [
                    if (widget.officialLinks != null && !widget.demo)
                      AppleListTile(
                        key: const Key('official-exercise'),
                        title: Text(
                          '前往官方阳光打卡',
                          style: TextStyle(
                            color: CupertinoTheme.of(context).primaryColor,
                          ),
                        ),
                        subtitle: const Text('在浏览器查看记录或手动打卡。上传照片前请核对公开范围。'),
                        trailing: const Icon(
                          CupertinoIcons.arrow_up_right_square,
                        ),
                        onTap: openPortal,
                      )
                    else
                      const AppleListTile(
                        title: Text('北航小程序 · 阳光打卡'),
                        subtitle: Text('在官方平台查看记录或打卡。'),
                      ),
                  ],
                ),
                const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
