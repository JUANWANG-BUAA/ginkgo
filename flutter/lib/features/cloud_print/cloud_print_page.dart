import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart'
    show StudentServiceLinksGateway;
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_preview_sheet.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_queue_section.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_stations_section.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_upload_section.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/mutation_dialog.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';

/// Library Cloud Print page: stage & upload documents to the print queue,
/// inspect page previews, remove queued jobs, and browse print station status.
///
/// Uploading never deducts money; students still tap card / scan QR at a
/// library print station to release and pay for jobs.
class CloudPrintPage extends StatefulWidget {
  const CloudPrintPage({
    super.key,
    this.gateway,
    this.officialLinks,
    this.platformActions = const PlatformActions(),
    this.initialFiles = const [],
    this.isDemo = false,
    this.onOpenBhpan,
  });

  final CloudPrintGateway? gateway;
  final StudentServiceLinksGateway? officialLinks;
  final PlatformActions platformActions;

  /// Optional files handed off from another workspace feature (e.g. BUAA Cloud
  /// Drive) to pre-stage in the upload queue on first open.
  final List<XFile> initialFiles;
  final bool isDemo;
  final VoidCallback? onOpenBhpan;

  @override
  State<CloudPrintPage> createState() => _CloudPrintPageState();
}

class _CloudPrintPageState extends State<CloudPrintPage> {
  late CloudPrintController _controller;
  bool _confirming = false;
  bool _picking = false;
  bool _initialFilesConsumed = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _controller = CloudPrintController(widget.gateway)..addListener(_onChanged);
    if (!_initialFilesConsumed && widget.initialFiles.isNotEmpty) {
      _initialFilesConsumed = true;
      unawaited(_controller.addPickedFiles(widget.initialFiles));
    }
    if (widget.gateway != null) {
      unawaited(_controller.loadJobs());
    }
  }

  @override
  void didUpdateWidget(CloudPrintPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway)) {
      _controller.removeListener(_onChanged);
      _controller.dispose();
      _attach();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshActiveTab() => switch (_controller.tab) {
    CloudPrintTab.queue => _controller.loadJobs(force: true),
    CloudPrintTab.stations => _controller.loadStations(force: true),
  };

  Future<void> _pickFiles() async {
    final picker = widget.platformActions.cloudPrintFilesPicker;
    if (picker == null || _picking || _controller.uploading) return;
    final current = _controller;
    setState(() => _picking = true);
    try {
      final picked = await picker();
      if (!mounted || !identical(current, _controller)) return;
      await current.addPickedFiles(picked);
    } catch (_) {
      if (mounted && identical(current, _controller)) {
        current.reportSelectionNotice('读取本机文件失败，请确认文件权限后重试。');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _confirmAndUpload() async {
    final current = _controller;
    if (_confirming || _picking || !current.canSubmitUpload) return;
    final batch = current.validSelectedFiles;
    if (batch.isEmpty) return;

    final totalBytes = batch.fold<int>(0, (sum, f) => sum + f.size);
    final skippedCount = current.selectedFiles.length - batch.length;
    final names = batch.map((f) => '· ${f.name}').join('\n');
    final options = current.options;
    final optionsSummary = options.summaryLine(
      allDisablesAutoPaper: current.allDisablesAutoPaper,
      anyDisablesAutoPaper: current.anyDisablesAutoPaper,
      isImage: current.allSelectedImages,
    );
    final skippedNote = skippedCount > 0
        ? '\n（已自动忽略 $skippedCount 个不支持上传的文件）'
        : '';
    final jpegNote = current.hasSelectedJpeg && current.options.convertJpegToPdf
        ? '\nJPEG 图片将在本机封装为单页 PDF 上传以支持预览。'
        : '';

    _confirming = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认上传 ${batch.length} 个文件？',
        detail:
            '$names\n\n共 ${formatCloudPrintBytes(totalBytes)}\n参数：$optionsSummary$skippedNote$jpegNote\n\n仅入待打印队列，不会自动扣费；请到自助文印机刷卡或扫码确认打印。',
        action: '确认上传',
      );
    } finally {
      _confirming = false;
    }
    if (confirmed && mounted && identical(current, _controller)) {
      if (!current.matchesSelection(batch, options)) {
        current.reportSelectionNotice('文件或参数已变化，请核对后重新确认。');
        return;
      }
      await current.submitSelectedUploads();
    }
  }

  Future<void> _confirmAndDelete(CloudPrintJob job) async {
    final current = _controller;
    if (_confirming ||
        current.deletingJobId != null ||
        current.isDeleteUncertain(job.id)) {
      return;
    }
    _confirming = true;
    bool confirmed;
    try {
      confirmed = await confirmMutation(
        context,
        title: '确认删除待打印文档？',
        detail: '${job.name}\n上传时间：${job.date} ${job.time}\n删除后需重新上传才能打印。',
        action: '确认删除',
        destructive: true,
      );
    } finally {
      _confirming = false;
    }
    if (confirmed && mounted && identical(current, _controller)) {
      if (current.jobs?.contains(job) != true ||
          current.isDeleteUncertain(job.id)) {
        return;
      }
      await current.deleteJob(job);
    }
  }

  Future<void> _previewJob(CloudPrintJob job) async {
    final gateway = widget.gateway;
    if (gateway == null) return;
    await showCloudPrintPreviewSheet(
      context: context,
      gateway: gateway,
      job: job,
    );
  }

  Future<void> _openOfficialPortal() async {
    final url =
        widget.officialLinks?.studentServiceUrl(kCloudPrintOfficialServiceId) ??
        '';
    if (url.isEmpty) return;
    var opened = false;
    try {
      opened = await openSchoolLink(context, url);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      await showSchoolLinkError(context);
    }
  }

  List<SummaryItem> _buildSummaryItems() {
    if (_controller.tab == CloudPrintTab.stations) {
      final stations = _controller.stations;
      if (_controller.loadingStations && stations == null) {
        return const [
          SummaryItem('空闲打印点', '读取中', icon: CupertinoIcons.printer),
          SummaryItem('设备总数', '读取中', icon: CupertinoIcons.square_grid_2x2),
        ];
      }
      if (stations == null) {
        return const [
          SummaryItem.unconfirmed('空闲打印点'),
          SummaryItem.unconfirmed('设备总数'),
        ];
      }
      final idleCount = stations
          .where((s) => s.state == CloudPrintStationState.idle)
          .length;
      return [
        SummaryItem(
          '空闲打印点',
          '$idleCount 台',
          icon: CupertinoIcons.checkmark_circle,
          tone: idleCount > 0 ? StatusTone.success : StatusTone.neutral,
        ),
        SummaryItem(
          '设备总数',
          '${stations.length} 台',
          icon: CupertinoIcons.printer,
          tone: StatusTone.neutral,
        ),
      ];
    }

    final jobs = _controller.jobs;
    final jobsItem = _controller.loadingJobs && jobs == null
        ? const SummaryItem('待打印队列', '读取中', icon: CupertinoIcons.doc_text)
        : jobs != null
        ? SummaryItem(
            '待打印队列',
            '${jobs.length} 份',
            icon: CupertinoIcons.doc_text,
            tone: StatusTone.neutral,
          )
        : const SummaryItem.unconfirmed('待打印队列');

    final selectedCount = _controller.validSelectedFiles.length;
    final stagedItem = SummaryItem(
      '待上传文件',
      selectedCount == 0 ? '未选择' : '$selectedCount 个',
      icon: CupertinoIcons.arrow_up_doc,
      tone: selectedCount > 0 ? StatusTone.success : StatusTone.neutral,
    );

    return [jobsItem, stagedItem];
  }

  @override
  Widget build(BuildContext context) {
    final busy = _controller.tab == CloudPrintTab.queue
        ? _controller.loadingJobs
        : _controller.loadingStations;
    final officialUrl =
        widget.officialLinks?.studentServiceUrl(kCloudPrintOfficialServiceId) ??
        '';
    final splitDesktop = DesktopContentScope.canSplit(context);
    final uploadSection = CloudPrintUploadSection(
      controller: _controller,
      canPickFiles: widget.platformActions.cloudPrintFilesPicker != null,
      picking: _picking,
      onPickFiles: _pickFiles,
      onOpenBhpan: widget.onOpenBhpan,
      onRequestUpload: _confirmAndUpload,
    );
    final queueSection = CloudPrintQueueSection(
      controller: _controller,
      onRetryLoad: () => _controller.loadJobs(force: true),
      onPreviewJob: _previewJob,
      onRequestDelete: _confirmAndDelete,
    );

    return PopScope(
      canPop: !_controller.uploading && _controller.deletingJobId == null,
      child: PageRefreshShortcut(
        onRefresh: widget.gateway == null ? null : _refreshActiveTab,
        child: CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
            context,
          ),
          child: SafeArea(
            child: CustomScrollView(
              key: const Key('cloud-print-scroll'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                AppleRefreshPageHeader(
                  title: '图书馆云打印',
                  subtitle: '上传文档入队、逐页预览与查看自助打印点',
                  icon: CupertinoIcons.printer,
                  refreshLabel: _controller.tab == CloudPrintTab.queue
                      ? '刷新待打印队列'
                      : '刷新打印点状态',
                  refreshKey: const Key('cloud-print-refresh'),
                  busy: busy,
                  onRefresh: widget.gateway == null ? null : _refreshActiveTab,
                ),
                if (widget.gateway != null)
                  CupertinoSliverRefreshControl(onRefresh: _refreshActiveTab),
                SliverList.list(
                  children: [
                    if (widget.gateway != null) ...[
                      SummaryStrip(
                        items: _buildSummaryItems(),
                        note: widget.isDemo
                            ? '离线演示模式仅展示合成样例，不会向图书馆云打印提交上传或删除。'
                            : '仅上传入队，请到自助文印机刷卡或扫码确认打印计费。',
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.pageInset,
                          vertical: GinkgoSpacing.md,
                        ),
                        child: GinkgoSegmentedControl<CloudPrintTab>(
                          key: const Key('cloud-print-tab-switch'),
                          title: '视图切换',
                          groupValue: _controller.tab,
                          values: CloudPrintTab.values,
                          label: (tab) => switch (tab) {
                            CloudPrintTab.queue => '上传与队列',
                            CloudPrintTab.stations => '打印点状态',
                          },
                          onChanged: _controller.selectTab,
                        ),
                      ),
                    ],
                    if (widget.gateway == null)
                      const AppleStatusSection(
                        title: '当前服务未提供云打印能力',
                        description: '请使用正式学校账号登录，或前往图书馆云打印官网操作。',
                      )
                    else
                      GinkgoStateSwitcher(
                        child: _controller.tab == CloudPrintTab.queue
                            ? KeyedSubtree(
                                key: const ValueKey('cloud-print-tab-queue'),
                                child: splitDesktop
                                    ? Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            flex: 11,
                                            child: uploadSection,
                                          ),
                                          Expanded(
                                            flex: 10,
                                            child: queueSection,
                                          ),
                                        ],
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [uploadSection, queueSection],
                                      ),
                              )
                            : KeyedSubtree(
                                key: const ValueKey('cloud-print-tab-stations'),
                                child: CloudPrintStationsSection(
                                  controller: _controller,
                                  onRetryLoad: () =>
                                      _controller.loadStations(force: true),
                                ),
                              ),
                      ),
                    if (officialUrl.isNotEmpty)
                      AppleSection(
                        header: const Text('官方入口'),
                        children: [
                          AppleListTile(
                            key: const Key('cloud-print-official-link'),
                            leading: const GinkgoIconTile(
                              icon: CupertinoIcons.globe,
                              size: GinkgoIconTokens.md,
                              iconSize: GinkgoIconTokens.glyphMd,
                              color: GinkgoColors.resourceBlue,
                            ),
                            title: const Text('打开图书馆云打印官网'),
                            subtitle: const Text('前往官网 ↗ · 查看扫描文档或打印历史'),
                            trailing: Icon(
                              CupertinoIcons.arrow_up_right_square,
                              size: GinkgoIconTokens.glyphMd,
                              color: CupertinoColors.secondaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                            onTap: _openOfficialPortal,
                          ),
                        ],
                      ),
                    const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
