import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_sections.dart';
import 'package:ginkgo_mirror/features/homework/homework_files_panel.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/school_clock_state.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

class HomeworkDetailPage extends StatefulWidget {
  const HomeworkDetailPage({
    super.key,
    required this.item,
    required this.fileActions,
    required this.service,
    this.taskService,
    this.storageRoot,
    this.openTaskOnLinked = true,
    this.embedded = false,
    this.onClose,
    this.now,
  });

  final HomeworkItem item;

  /// The platform actions bound by the composition root.
  final PlatformActions fileActions;
  final AcademicGateway service;
  final LocalTaskGateway? taskService;
  final String? storageRoot;
  final bool openTaskOnLinked;
  final bool embedded;
  final VoidCallback? onClose;

  /// An instant, converted to Beijing wall time for presentation.
  final DateTime Function()? now;

  @override
  State<HomeworkDetailPage> createState() => _HomeworkDetailPageState();
}

class _HomeworkDetailPageState extends SchoolClockState<HomeworkDetailPage> {
  late final RefreshSection<HomeworkDetailResponse> section;
  HomeworkDetailResponse? get data => section.value;
  String? get error => section.error;
  set error(String? value) => section.error = value;
  bool get busy => section.loading;
  int generation = 0;
  int _filesRefreshGeneration = 0;

  @override
  void didUpdateWidget(covariant HomeworkDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.item.id != widget.item.id) {
      generation++;
      section
        ..invalidate()
        ..value = null
        ..error = null
        ..loading = false;
      load();
    }
  }

  @override
  void initState() {
    super.initState();
    section = RefreshSection<HomeworkDetailResponse>()
      ..addListener(() {
        if (mounted) setState(() {});
      });
    load();
  }

  @override
  void dispose() {
    section.dispose();
    super.dispose();
  }

  Future<void> load({bool force = false}) {
    final service = widget.service;
    final itemId = widget.item.id;
    return section.refresh(
      () async {
        final result = await service.homeworkDetail(
          itemId.replaceFirst('spoc:', ''),
          forceRefresh: force,
        );
        if (result.failure != null && !result.stale) {
          return SectionResult(error: failureMessage(result.failure));
        }
        return SectionResult(value: result);
      },
      fallbackError: failureMessage(null),
      force: force,
    );
  }

  void _refreshAll() {
    setState(() => _filesRefreshGeneration++);
    load(force: true);
  }

  bool get _latestSubmitted {
    final text = data?.status.trim() ?? '';
    if (text.isNotEmpty) return text == '已提交';
    return widget.item.status == HomeworkStatus.submitted;
  }

  HomeworkStatus get _effectiveStatus {
    final text = data?.status.trim() ?? '';
    if (text == '已提交') return HomeworkStatus.submitted;
    if (text == '待完成' || text == '待提交' || text == '未提交') {
      return HomeworkStatus.pending;
    }
    return widget.item.status;
  }

  @override
  Widget build(BuildContext context) {
    final clock = todaySchoolNow((widget.now ?? DateTime.now)());
    final courseVisual = spocCourseVisual(
      widget.item.courseId ?? '',
      widget.item.courseName,
    );
    final effectiveDueAt = data?.dueAt ?? widget.item.dueAt;
    final deadline = _latestSubmitted ? null : homeworkCutoff(effectiveDueAt);
    watchSchoolClock(clock, deadline: deadline, enabled: deadline != null);
    final rawStatus = data?.status.trim();
    final statusLabel = switch (rawStatus) {
      null || '' => switch (widget.item.status) {
        HomeworkStatus.pending => '待提交',
        HomeworkStatus.submitted => '已提交',
        HomeworkStatus.unknown => '待确认',
      },
      '待完成' || '未提交' => '待提交',
      final value => value,
    };

    final refreshButton = AppleToolbarButton(
      label: '刷新作业详情',
      busy: busy,
      onPressed: busy ? null : _refreshAll,
      child: busy
          ? const GinkgoActivity(size: 17)
          : const Icon(CupertinoIcons.refresh),
    );

    final body = SafeArea(
      top: !widget.embedded,
      child: ListView(
        padding: const EdgeInsets.only(bottom: GinkgoSpacing.xl),
        children: [
          HomeworkDetailHeroCard(
            item: widget.item,
            effectiveStatus: _effectiveStatus,
            effectiveDueAt: effectiveDueAt,
            clock: clock,
          ),
          HomeworkDeadlineCard(
            submitted: _latestSubmitted,
            statusLabel: statusLabel,
            dueAt: effectiveDueAt,
            submittedAt: data?.submittedAt,
            clock: clock,
          ),
          if (error != null)
            InlineStatusBanner(
              message: data == null ? error! : '${error!}，正在保留上次详情。',
              isError: data == null,
              onRetry: busy ? null : _refreshAll,
            ),
          if (data == null && busy)
            const AppleSection(
              children: [GinkgoLoadingView(label: '正在读取作业详情…')],
            ),
          if (data case final detail?) ...[
            if (detail.stale)
              AppleSection(
                children: [
                  SpocMetadataRow(
                    label: '上次结果',
                    value: failureMessage(detail.failure),
                    icon: CupertinoIcons.exclamationmark_triangle,
                    valueColor: AppleDesign.statusPending.resolveFrom(context),
                  ),
                ],
              ),
            HomeworkDescriptionSection(
              content: detail.content,
              accentColor: courseVisual.color,
            ),
            HomeworkMetadataSection(
              item: widget.item,
              detail: detail,
              submitted: _latestSubmitted,
            ),
          ],
          if (widget.item.status == HomeworkStatus.unknown &&
              widget.item.statusDetail != null)
            AppleSection(
              children: [
                SpocMetadataRow(
                  label: '状态说明',
                  value: widget.item.statusDetail!,
                  icon: CupertinoIcons.question_circle,
                ),
              ],
            ),
          if (widget.service case final HomeworkFilesGateway files)
            if (widget.fileActions.homeworkFilePicker != null &&
                widget.fileActions.homeworkFileSave != null)
              HomeworkFilesPanel(
                assignmentId: widget.item.id,
                title: widget.item.title,
                course: widget.item.courseName,
                gateway: files,
                refreshGeneration: _filesRefreshGeneration,
                onSubmitted: () => load(force: true),
                pickFile: widget.fileActions.homeworkFilePicker!,
                saveFile: widget.fileActions.homeworkFileSave!,
              ),
          AppleSection(
            children: [
              AppleListTile(
                leading: Icon(
                  CupertinoIcons.globe,
                  color: CupertinoColors.activeBlue.resolveFrom(context),
                ),
                title: const Text('在 SPOC 官网继续处理'),
                subtitle: const Text('查看完整排版、在线作答或提交'),
                trailing: const Icon(CupertinoIcons.arrow_up_right_square),
                onTap: data?.sourceUrl == null
                    ? null
                    : () async {
                        final epoch = generation;
                        final opened = await openSchoolLink(
                          context,
                          data!.sourceUrl!,
                        );
                        if (!opened && mounted && epoch == generation) {
                          setState(() => error = schoolLinkError);
                        }
                      },
              ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
        ],
      ),
    );

    if (widget.embedded) {
      return ColoredBox(
        color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
        child: Column(
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '作业详情',
                      style: GinkgoTypography.headline.copyWith(
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                  refreshButton,
                  if (widget.onClose != null) ...[
                    const SizedBox(width: GinkgoSpacing.xs),
                    AppleToolbarButton(
                      key: const Key('homework-detail-close'),
                      label: '关闭详情',
                      onPressed: widget.onClose,
                      child: const Icon(CupertinoIcons.xmark),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              height: GinkgoSpacing.hairline,
              color: GinkgoSurfaceTokens.dividerColor(context),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('作业详情'),
        previousPageTitle: '作业',
        trailing: refreshButton,
      ),
      child: body,
    );
  }
}
