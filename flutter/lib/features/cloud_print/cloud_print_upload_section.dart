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
    required this.onPickFiles,
    required this.onRequestUpload,
  });

  final CloudPrintController controller;
  final bool canPickFiles;
  final VoidCallback onPickFiles;
  final VoidCallback onRequestUpload;

  @override
  State<CloudPrintUploadSection> createState() =>
      _CloudPrintUploadSectionState();
}

class _CloudPrintUploadSectionState extends State<CloudPrintUploadSection> {
  bool _customRange = false;
  bool _optionsExpanded = false;
  late final TextEditingController _fromCtrl = TextEditingController();
  late final TextEditingController _toCtrl = TextEditingController();

  @override
  void didUpdateWidget(CloudPrintUploadSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _customRange = false;
      _optionsExpanded = false;
      _fromCtrl.clear();
      _toCtrl.clear();
    }
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final options = c.options;
    final files = c.selectedFiles;
    final validFiles = c.validSelectedFiles;
    final validationError = c.optionsValidationError;
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final showOptionsBody = files.isNotEmpty || _optionsExpanded;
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
            if (files.isEmpty)
              AppleListTile(
                key: const Key('cloud-print-pick-files'),
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.arrow_up_doc_fill,
                  size: GinkgoIconTokens.md,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: GinkgoColors.accent,
                ),
                title: const Text('选择要打印的文件'),
                subtitle: Text(
                  widget.canPickFiles
                      ? '可一次选择最多 $kCloudPrintMaxBatchFiles 个文件，选好后再确认上传'
                      : '当前环境未配置文件选择器，请通过云打印官网上传',
                ),
                trailing: widget.canPickFiles
                    ? const CupertinoListTileChevron()
                    : null,
                onTap: c.uploading || !widget.canPickFiles
                    ? null
                    : widget.onPickFiles,
              )
            else ...[
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Wrap(
                  spacing: GinkgoSpacing.sm,
                  runSpacing: GinkgoSpacing.sm,
                  children: [
                    GinkgoActionButton(
                      key: const Key('cloud-print-pick-files'),
                      label: '继续添加文件',
                      icon: CupertinoIcons.folder_badge_plus,
                      variant: GinkgoButtonVariant.tinted,
                      onPressed: c.uploading || !widget.canPickFiles
                          ? null
                          : widget.onPickFiles,
                    ),
                    GinkgoActionButton(
                      key: const Key('cloud-print-clear-files'),
                      label: '清空已选',
                      icon: CupertinoIcons.trash,
                      variant: GinkgoButtonVariant.subtle,
                      onPressed: c.uploading ? null : c.clearSelectedFiles,
                    ),
                  ],
                ),
              ),
              for (final file in files)
                CloudPrintSelectedFileRow(file: file, controller: c),
            ],
            if (c.selectionNotice != null)
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Text(
                  c.selectionNotice!,
                  style: GinkgoTypography.footnote.copyWith(
                    color: GinkgoColors.statusPending.resolveFrom(context),
                  ),
                ),
              ),
            if (c.hasSelectedTxt)
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Text(
                  '提示：打印站处理纯文本（.txt）时部分编码可能出现排版差异，建议优先转为 PDF。',
                  style: GinkgoTypography.footnote.copyWith(
                    color: GinkgoColors.statusPending.resolveFrom(context),
                  ),
                ),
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
        if (showOptionsBody)
          AppleSection(
            header: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('打印参数'),
                if (files.isEmpty)
                  CupertinoButton(
                    key: const Key('cloud-print-collapse-options'),
                    padding: EdgeInsets.zero,
                    minimumSize: GinkgoButtonTokens.minTarget,
                    onPressed: () => setState(() => _optionsExpanded = false),
                    child: const Text('收起'),
                  ),
              ],
            ),
            children: [
              CloudPrintOptionRow(
                label: '色彩',
                child: CupertinoSlidingSegmentedControl<CloudPrintColor>(
                  groupValue: options.color,
                  children: {
                    for (final v in CloudPrintColor.values) v: Text(v.label),
                  },
                  onValueChanged: c.uploading
                      ? (_) {}
                      : (v) {
                          if (v != null) c.setColor(v);
                        },
                ),
              ),
              CloudPrintOptionRow(
                label: '纸型',
                note:
                    c.anyDisablesAutoPaper &&
                        options.paper == CloudPrintPaper.auto
                    ? '所选图片或纯文本将自动按 A4 提交'
                    : null,
                child: CupertinoSlidingSegmentedControl<CloudPrintPaper>(
                  groupValue: options.paper,
                  children: {
                    for (final v in CloudPrintPaper.values) v: Text(v.label),
                  },
                  onValueChanged: c.uploading
                      ? (_) {}
                      : (v) {
                          if (v != null) c.setPaper(v);
                        },
                ),
              ),
              CloudPrintOptionRow(
                label: '单双面',
                child: CupertinoSlidingSegmentedControl<CloudPrintDuplex>(
                  groupValue: options.duplex,
                  children: {
                    for (final v in CloudPrintDuplex.values) v: Text(v.label),
                  },
                  onValueChanged: c.uploading
                      ? (_) {}
                      : (v) {
                          if (v != null) c.setDuplex(v);
                        },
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
                child: CupertinoSlidingSegmentedControl<bool>(
                  groupValue: c.allSelectedImages ? false : _customRange,
                  children: const {false: Text('全部页'), true: Text('指定页码')},
                  onValueChanged: c.uploading || c.allSelectedImages
                      ? (_) {}
                      : (custom) {
                          if (custom == null) return;
                          setState(() => _customRange = custom);
                          _syncRange();
                        },
                ),
              ),
              if (_customRange && !c.allSelectedImages)
                Padding(
                  padding: GinkgoSpacing.edgeInsetsListTile,
                  child: Row(
                    children: [
                      Expanded(
                        child: CloudPrintPageNumberField(
                          fieldKey: const Key('cloud-print-page-from'),
                          controller: _fromCtrl,
                          enabled: !c.uploading,
                          placeholder: '起始页',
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
                          fieldKey: const Key('cloud-print-page-to'),
                          controller: _toCtrl,
                          enabled: !c.uploading,
                          placeholder: '结束页',
                          onChanged: _syncRange,
                        ),
                      ),
                    ],
                  ),
                ),
              AppleListTile(
                title: const Text('JPEG 自动封装为 PDF'),
                subtitle: const Text('便于在待打印队列中直接预览图片页面'),
                trailing: CupertinoSwitch(
                  key: const Key('cloud-print-jpeg-pdf-switch'),
                  value: options.convertJpegToPdf,
                  onChanged: c.uploading ? null : c.setConvertJpegToPdf,
                ),
              ),
              if (validationError != null)
                Padding(
                  padding: GinkgoSpacing.edgeInsetsListTile,
                  child: Text(
                    validationError,
                    style: GinkgoTypography.footnote.copyWith(
                      color: GinkgoColors.statusDanger.resolveFrom(context),
                    ),
                  ),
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
                      CupertinoButton.filled(
                        key: const Key('cloud-print-submit-upload'),
                        minimumSize: GinkgoButtonTokens.minTarget,
                        onPressed: c.canSubmitUpload
                            ? widget.onRequestUpload
                            : null,
                        child: Text(
                          c.uploading
                              ? '正在上传…'
                              : validFiles.isEmpty
                              ? '所选文件均不支持上传'
                              : '上传 ${validFiles.length} 个文件至待打印队列',
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (c.uploadRecords.isNotEmpty)
          AppleSection(
            header: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('本次上传结果'),
                CupertinoButton(
                  key: const Key('cloud-print-dismiss-upload-records'),
                  padding: EdgeInsets.zero,
                  minimumSize: GinkgoButtonTokens.minTarget,
                  onPressed: c.clearUploadRecords,
                  child: const Text('清除'),
                ),
              ],
            ),
            children: [
              for (final record in c.uploadRecords)
                AppleListTile(
                  title: Text(record.fileName),
                  subtitle: Text(record.message),
                  trailing: CloudPrintUploadOutcomeBadge(state: record.state),
                ),
            ],
          ),
      ],
    );
  }
}
