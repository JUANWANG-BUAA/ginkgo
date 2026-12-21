import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_upload_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

class CloudPrintUploadSection extends StatefulWidget {
  const CloudPrintUploadSection({
    super.key,
    required this.controller,
    required this.canPickFiles,
    this.picking = false,
    required this.onPickFiles,
    this.onOpenBhpan,
    required this.onRequestUpload,
  });

  final CloudPrintController controller;
  final bool canPickFiles;
  final bool picking;
  final VoidCallback onPickFiles;
  final VoidCallback? onOpenBhpan;
  final VoidCallback onRequestUpload;

  @override
  State<CloudPrintUploadSection> createState() =>
      _CloudPrintUploadSectionState();
}

class _CloudPrintUploadSectionState extends State<CloudPrintUploadSection> {
  bool _customRange = false;
  bool _optionsExpanded = false;
  bool _wasUploading = false;
  late final TextEditingController _fromCtrl = TextEditingController();
  late final TextEditingController _toCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _wasUploading = widget.controller.uploading;
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(CloudPrintUploadSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _customRange = false;
      _optionsExpanded = false;
      _wasUploading = widget.controller.uploading;
      _fromCtrl.clear();
      _toCtrl.clear();
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    final c = widget.controller;
    if (_wasUploading &&
        !c.uploading &&
        c.options.pageFrom == null &&
        c.options.pageTo == null &&
        _customRange) {
      _fromCtrl.clear();
      _toCtrl.clear();
      if (mounted) setState(() => _customRange = false);
    }
    _wasUploading = c.uploading;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _fromCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  void _syncRange() {
    if (!_customRange) {
      widget.controller.setPageRange(clear: true);
      return;
    }
    final from = int.tryParse(_fromCtrl.text.trim());
    final to = int.tryParse(_toCtrl.text.trim());
    widget.controller.setPageRange(from: from, to: to);
  }

  Widget _inlineNotice(
    BuildContext context, {
    required String message,
    required Color color,
    required IconData icon,
  }) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: GinkgoSpacing.edgeInsetsListTile,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: GinkgoIconTokens.glyphSm, color: color),
          const SizedBox(width: GinkgoSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: GinkgoTypography.footnote.copyWith(color: color),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final options = c.options;
    final files = c.selectedFiles;
    final validFiles = c.validSelectedFiles;
    final validationError = c.optionsValidationError;
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final showOptionsBody = validFiles.isNotEmpty || _optionsExpanded;
    final atBatchLimit = files.length >= kCloudPrintMaxBatchFiles;
    final optionsSummary = options.summaryLine(
      allDisablesAutoPaper: c.allDisablesAutoPaper,
      anyDisablesAutoPaper: c.anyDisablesAutoPaper,
      isImage: c.allSelectedImages,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: const Text('上传文档'),
          footer: const Text('支持 PDF、Office、图片与 TXT，单文件上限 32 MiB。'),
          children: [
            if (files.isEmpty) ...[
              AppleListTile(
                key: const Key('cloud-print-pick-files'),
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.arrow_up_doc_fill,
                  size: GinkgoIconTokens.md,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: GinkgoColors.accent,
                ),
                title: Text(widget.picking ? '正在读取所选文件…' : '选择要打印的文件'),
                subtitle: Text(
                  widget.canPickFiles
                      ? '可一次选择最多 $kCloudPrintMaxBatchFiles 个文件，选好后再确认上传'
                      : '当前环境未配置文件选择器，请通过云打印官网上传',
                ),
                trailing: widget.picking
                    ? const GinkgoActivity(size: GinkgoIconTokens.glyphMd)
                    : widget.canPickFiles
                    ? const CupertinoListTileChevron()
                    : null,
                onTap: c.uploading || widget.picking || !widget.canPickFiles
                    ? null
                    : widget.onPickFiles,
              ),
              if (widget.onOpenBhpan != null)
                AppleListTile(
                  key: const Key('cloud-print-from-bhpan'),
                  leading: const GinkgoIconTile(
                    icon: CupertinoIcons.cloud,
                    size: GinkgoIconTokens.md,
                    iconSize: GinkgoIconTokens.glyphMd,
                    color: GinkgoColors.resourceBlue,
                  ),
                  title: const Text('从北航云盘选择文件'),
                  subtitle: const Text('在云盘中选中支持打印的文档后可直接发送到此处'),
                  trailing: const CupertinoListTileChevron(),
                  onTap: c.uploading ? null : widget.onOpenBhpan,
                ),
            ] else ...[
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Wrap(
                  spacing: GinkgoSpacing.sm,
                  runSpacing: GinkgoSpacing.sm,
                  children: [
                    GinkgoActionButton(
                      key: const Key('cloud-print-pick-files'),
                      label: widget.picking
                          ? '读取中…'
                          : atBatchLimit
                          ? '已达上限（$kCloudPrintMaxBatchFiles）'
                          : '继续添加文件',
                      icon: CupertinoIcons.folder_badge_plus,
                      variant: GinkgoButtonVariant.tinted,
                      onPressed:
                          c.uploading ||
                              widget.picking ||
                              atBatchLimit ||
                              !widget.canPickFiles
                          ? null
                          : widget.onPickFiles,
                    ),
                    GinkgoActionButton(
                      key: const Key('cloud-print-clear-files'),
                      label: '清空已选',
                      icon: CupertinoIcons.trash,
                      variant: GinkgoButtonVariant.destructive,
                      onPressed: c.uploading || widget.picking
                          ? null
                          : c.clearSelectedFiles,
                    ),
                  ],
                ),
              ),
              for (final file in files)
                CloudPrintSelectedFileRow(file: file, controller: c),
            ],
            if (c.selectionNotice != null)
              _inlineNotice(
                context,
                message: c.selectionNotice!,
                color: GinkgoColors.statusPending.resolveFrom(context),
                icon: CupertinoIcons.exclamationmark_triangle_fill,
              ),
            if (c.hasSelectedTxt)
              _inlineNotice(
                context,
                message: '提示：打印站处理纯文本（.txt）时部分编码可能出现排版差异，建议优先转为 PDF。',
                color: GinkgoColors.statusPending.resolveFrom(context),
                icon: CupertinoIcons.info_circle_fill,
              ),
            if (!showOptionsBody)
              AppleListTile(
                key: const Key('cloud-print-expand-options'),
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.slider_horizontal_3,
                  size: GinkgoIconTokens.md,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: GinkgoColors.resourceTeal,
                ),
                title: const Text('打印参数'),
                subtitle: Text(optionsSummary),
                trailing: Text(
                  '修改',
                  style: GinkgoTypography.footnote.copyWith(
                    color: CupertinoTheme.of(context).primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => setState(() => _optionsExpanded = true),
              ),
          ],
        ),
        GinkgoReveal(
          visible: showOptionsBody,
          child: showOptionsBody
              ? AppleSection(
                  header: Row(
                    children: [
                      const Expanded(child: Text('打印参数')),
                      if (validFiles.isEmpty)
                        GinkgoActionButton(
                          buttonKey: const Key('cloud-print-collapse-options'),
                          label: '收起',
                          icon: CupertinoIcons.chevron_up,
                          variant: GinkgoButtonVariant.ghost,
                          onPressed: () =>
                              setState(() => _optionsExpanded = false),
                        ),
                    ],
                  ),
                  children: [
                    CloudPrintOptionRow(
                      label: '色彩',
                      child: GinkgoSegmentedControl<CloudPrintColor>(
                        title: '色彩',
                        groupValue: options.color,
                        values: CloudPrintColor.values,
                        label: (v) => v.label,
                        enabled: !c.uploading,
                        onChanged: c.setColor,
                      ),
                    ),
                    CloudPrintOptionRow(
                      label: '纸型',
                      note:
                          c.anyDisablesAutoPaper &&
                              options.paper == CloudPrintPaper.auto
                          ? '所选图片或纯文本将自动按 A4 提交'
                          : null,
                      child: GinkgoSegmentedControl<CloudPrintPaper>(
                        title: '纸型',
                        groupValue: options.paper,
                        values: CloudPrintPaper.values,
                        label: (v) => v.label,
                        enabled: !c.uploading,
                        onChanged: c.setPaper,
                      ),
                    ),
                    CloudPrintOptionRow(
                      label: '单双面',
                      child: GinkgoSegmentedControl<CloudPrintDuplex>(
                        title: '单双面',
                        groupValue: options.duplex,
                        values: CloudPrintDuplex.values,
                        label: (v) => v.label,
                        enabled: !c.uploading,
                        onChanged: c.setDuplex,
                      ),
                    ),
                    CloudPrintCopiesRow(
                      copies: options.copies,
                      disabled: c.uploading,
                      onChanged: c.setCopies,
                    ),
                    CloudPrintOptionRow(
                      label: '页码范围',
                      note: c.allSelectedImages
                          ? '图片固定按整页提交，不区分页码范围'
                          : (_customRange &&
                                options.pageFrom == null &&
                                options.pageTo == null)
                          ? '留空将打印全部页，或输入起止页码'
                          : null,
                      child: GinkgoSegmentedControl<bool>(
                        title: '页码范围',
                        groupValue: c.allSelectedImages ? false : _customRange,
                        values: const [false, true],
                        label: (custom) => custom ? '指定页码' : '全部页',
                        enabled: !c.uploading && !c.allSelectedImages,
                        onChanged: (custom) {
                          setState(() => _customRange = custom);
                          _syncRange();
                        },
                      ),
                    ),
                    GinkgoReveal(
                      visible: _customRange && !c.allSelectedImages,
                      child: _customRange && !c.allSelectedImages
                          ? Padding(
                              padding: GinkgoSpacing.edgeInsetsListTile,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: CloudPrintPageNumberField(
                                      fieldKey: const Key(
                                        'cloud-print-page-from',
                                      ),
                                      controller: _fromCtrl,
                                      enabled: !c.uploading,
                                      placeholder: '起始页',
                                      textInputAction: TextInputAction.next,
                                      onChanged: _syncRange,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: GinkgoSpacing.sm,
                                    ),
                                    child: Text(
                                      '至',
                                      style: GinkgoTypography.callout.copyWith(
                                        color: secondary,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: CloudPrintPageNumberField(
                                      fieldKey: const Key(
                                        'cloud-print-page-to',
                                      ),
                                      controller: _toCtrl,
                                      enabled: !c.uploading,
                                      placeholder: '结束页',
                                      textInputAction: TextInputAction.done,
                                      onChanged: _syncRange,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    AppleListTile(
                      title: const Text('JPEG 自动封装为 PDF'),
                      subtitle: const Text('便于在待打印队列中直接预览图片页面'),
                      onTap: c.uploading
                          ? null
                          : () =>
                                c.setConvertJpegToPdf(!options.convertJpegToPdf),
                      trailing: Semantics(
                        label: 'JPEG 自动封装为 PDF',
                        child: CupertinoSwitch(
                          key: const Key('cloud-print-jpeg-pdf-switch'),
                          value: options.convertJpegToPdf,
                          onChanged:
                              c.uploading ? null : c.setConvertJpegToPdf,
                        ),
                      ),
                    ),
                    if (validationError != null)
                      _inlineNotice(
                        context,
                        message: validationError,
                        color: GinkgoColors.statusDanger.resolveFrom(context),
                        icon: CupertinoIcons.exclamationmark_circle_fill,
                      ),
                    if (files.isNotEmpty)
                      Padding(
                        padding: GinkgoSpacing.edgeInsetsCard,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (c.uploading) ...[
                              Row(
                                children: [
                                  const GinkgoActivity(
                                    size: GinkgoIconTokens.glyphMd,
                                  ),
                                  const SizedBox(width: GinkgoSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '正在上传（${c.uploadingIndex}/${c.uploadingTotal}）：${c.uploadingFileName ?? ''}',
                                      style: GinkgoTypography.callout.copyWith(
                                        color: label,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: GinkgoSpacing.md),
                            ],
                            GinkgoActionButton(
                              buttonKey: const Key('cloud-print-submit-upload'),
                              label: c.uploading
                                  ? '正在上传…'
                                  : widget.picking
                                  ? '正在读取文件…'
                                  : validFiles.isEmpty
                                  ? '所选文件均不支持上传'
                                  : '上传 ${validFiles.length} 个文件至待打印队列',
                              icon: CupertinoIcons.printer_fill,
                              variant: GinkgoButtonVariant.primary,
                              compact: false,
                              expanded: true,
                              busy: c.uploading,
                              onPressed: c.canSubmitUpload && !widget.picking
                                  ? widget.onRequestUpload
                                  : null,
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        GinkgoReveal(
          visible: c.uploadRecords.isNotEmpty,
          child: c.uploadRecords.isNotEmpty
              ? Semantics(
                  liveRegion: true,
                  child: AppleSection(
                    header: Row(
                      children: [
                        const Expanded(child: Text('本次上传结果')),
                        GinkgoActionButton(
                          buttonKey: const Key(
                            'cloud-print-dismiss-upload-records',
                          ),
                          label: '清除',
                          variant: GinkgoButtonVariant.ghost,
                          onPressed: c.clearUploadRecords,
                        ),
                      ],
                    ),
                    children: [
                      for (final record in c.uploadRecords)
                        AppleListTile(
                          title: Text(record.fileName),
                          subtitle: Text(record.message),
                          trailing: CloudPrintUploadOutcomeBadge(
                            state: record.state,
                          ),
                        ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
