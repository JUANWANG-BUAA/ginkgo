import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

import 'package:flutter/material.dart' show SelectableText;
import 'package:ginkgo_mirror/widgets/school_links.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/features/homework/homework_files_panel.dart';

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
  @override
  State<HomeworkDetailPage> createState() => _HomeworkDetailPageState();
}

class _HomeworkDetailPageState extends State<HomeworkDetailPage> {
  late final RefreshSection<HomeworkDetailResponse> section;
  HomeworkDetailResponse? get data => section.value;
  String? get error => section.error;
  set error(String? value) => section.error = value;
  bool get busy => section.loading;
  int generation = 0;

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

  /// The freshest submission status. The loaded detail wins over the list
  /// snapshot that opened this page, so a stale "pending" list item can never
  /// keep a countdown alive next to an "已提交" detail.
  bool get _latestSubmitted {
    final text = data?.status.trim() ?? '';
    if (text.isNotEmpty) return text == '已提交';
    return widget.item.status == HomeworkStatus.submitted;
  }

  @override
  Widget build(BuildContext context) {
    final refreshButton = AppleToolbarButton(
      label: '刷新作业详情',
      busy: busy,
      onPressed: busy ? null : () => load(force: true),
      child: busy
          ? const GinkgoActivity(size: 17)
          : const Icon(CupertinoIcons.refresh),
    );
    final body = SafeArea(
      top: !widget.embedded,
      child: ListView(
        padding: const EdgeInsets.only(bottom: GinkgoSpacing.xl),
        children: [
          FeatureIntro(
            icon: CupertinoIcons.doc_text_fill,
            prominent: true,
            title: widget.item.title,
            description: isNonStudentCourseRole(widget.item.courseRole)
                ? '${widget.item.courseName} · ${homeworkCourseRoleLabel(widget.item.courseRole)}'
                : widget.item.courseName,
            color: GinkgoColors.resourcePurple,
          ),
          AppleSection(
            children: [
              Padding(
                key: const Key('homework-deadline-summary'),
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '截止时间 · 北京时间',
                      style: GinkgoTypography.footnote.copyWith(
                        color: AppleDesign.statusInactive.resolveFrom(context),
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      schoolTimestampLabel(data?.dueAt ?? widget.item.dueAt),
                      style: GinkgoTypography.headline.copyWith(
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    // A submitted assignment must not show a live countdown:
                    // it is history, not something still due. The decision
                    // uses the freshest status, not the stale list item.
                    if (!_latestSubmitted &&
                        homeworkRelativeDeadline(
                              data?.dueAt ?? widget.item.dueAt,
                              todaySchoolNow(DateTime.now()),
                            ) !=
                            null) ...[
                      const SizedBox(height: GinkgoSpacing.small),
                      Text(
                        homeworkRelativeDeadline(
                          data?.dueAt ?? widget.item.dueAt,
                          todaySchoolNow(DateTime.now()),
                        )!,
                        style: GinkgoTypography.subheadline.copyWith(
                          fontWeight: FontWeight.w500,
                          color:
                              isHomeworkOverdue(
                                data?.dueAt ?? widget.item.dueAt,
                                todaySchoolNow(DateTime.now()),
                              )
                              ? AppleDesign.statusDanger.resolveFrom(context)
                              : AppleDesign.statusPending.resolveFrom(context),
                        ),
                      ),
                    ],
                    // Only a parsed 00:00 deadline means "previous evening
                    // 23:59"; string matching misread 10:00 or 12:00 too.
                    if ((data?.dueAt ?? widget.item.dueAt) != null &&
                        (() {
                          final instant = parseSchoolTimestamp(
                            data?.dueAt ?? widget.item.dueAt,
                          );
                          return instant != null &&
                              instant.hour == 0 &&
                              instant.minute == 0;
                        })()) ...[
                      const SizedBox(height: GinkgoSpacing.small),
                      Text(
                        '提示：00:00 截止即前一天夜里 23:59:59 前必须提交完成，避免误以为当天整天仍可提交。',
                        style: GinkgoTypography.caption.copyWith(
                          height: 1.4,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: GinkgoSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.doc_text,
                          size: 16,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                        const SizedBox(width: GinkgoSpacing.sm),
                        Expanded(
                          child: Text(
                            data?.status ??
                                switch (widget.item.status) {
                                  HomeworkStatus.pending => '待完成',
                                  HomeworkStatus.submitted => '已提交',
                                  HomeworkStatus.unknown => '待确认',
                                },
                            style: GinkgoTypography.footnote.copyWith(
                              color: AppleDesign.statusInactive.resolveFrom(
                                context,
                              ),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (error != null)
            AppleSection(
              children: [
                AppleEmptyState(
                  title: error!,
                  description: data == null ? '' : '正在保留上次详情。',
                  error: true,
                  action: '重试',
                  onAction: () => load(force: true),
                ),
              ],
            ),
          if (data == null && busy)
            const AppleSection(
              children: [GinkgoLoadingView(label: '正在读取作业详情…')],
            ),
          if (data case final detail?) ...[
            if (detail.stale)
              AppleSection(
                children: [_field('上次结果', failureMessage(detail.failure))],
              ),
            AppleSection(
              header: const FeatureSectionTitle(
                '作业说明',
                icon: CupertinoIcons.doc_text,
              ),
              children: [
                Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(
                      detail.content ?? '上游未返回正文，请在 SPOC 原站点查看。',
                      style: GinkgoTypography.body.copyWith(
                        fontSize: AppleDesign.bodyCondensedSize,
                        textBaseline: TextBaseline.alphabetic,
                        height: 1.6,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                      contextMenuBuilder: _cupertinoSelectionMenu,
                    ),
                  ),
                ),
              ],
            ),
            AppleSection(
              header: const FeatureSectionTitle(
                '发布与提交',
                icon: CupertinoIcons.tray_arrow_up,
              ),
              children: [
                _field('授课教师', widget.item.teacherName ?? '上游未提供'),
                _field(
                  '发布时间',
                  schoolTimestampLabel(
                    detail.publishedAt ?? widget.item.publishedAt,
                  ),
                ),
                _field('提交时间', schoolTimestampLabel(detail.submittedAt)),
                _field('作业分值', detail.score ?? widget.item.score ?? '未确认'),
              ],
            ),
          ],
          if (widget.item.status == HomeworkStatus.unknown &&
              widget.item.statusDetail != null)
            AppleSection(children: [_field('上游状态', widget.item.statusDetail!)]),
          if (widget.service case final HomeworkFilesGateway files)
            if (widget.fileActions.homeworkFilePicker != null &&
                widget.fileActions.homeworkFileSave != null)
              HomeworkFilesPanel(
                assignmentId: widget.item.id,
                title: widget.item.title,
                course: widget.item.courseName,
                gateway: files,
                onSubmitted: () => load(force: true),
                pickFile: widget.fileActions.homeworkFilePicker!,
                saveFile: widget.fileActions.homeworkFileSave!,
              ),
          AppleSection(
            children: [
              AppleListTile(
                leading: const Icon(
                  CupertinoIcons.globe,
                  color: CupertinoColors.activeBlue,
                ),
                title: const Text('在 SPOC 官网继续处理'),
                subtitle: const Text('查看附件、作答与提交'),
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
  Widget _field(String label, String value) => Padding(
    padding: GinkgoSpacing.edgeInsetsCard,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GinkgoTypography.footnote.copyWith(
              color: AppleDesign.statusInactive.resolveFrom(context),
            ),
          ),
          const SizedBox(height: GinkgoSpacing.small),
          SelectableText(
            value,
            contextMenuBuilder: _cupertinoSelectionMenu,
            style: TextStyle(
              fontSize: AppleDesign.bodyCondensedSize,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
        ],
      ),
    ),
  );
}

// The app deliberately provides Cupertino localizations on Android/Windows.
// Keep copy/select-all menus Cupertino too, so selection never asks for a
// MaterialLocalizations ancestor that does not exist in CupertinoApp.
Widget _cupertinoSelectionMenu(BuildContext context, EditableTextState state) =>
    CupertinoAdaptiveTextSelectionToolbar.editableText(
      editableTextState: state,
    );
