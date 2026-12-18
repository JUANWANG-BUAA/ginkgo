import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

Future<void> showCloudPrintPreviewSheet({
  required BuildContext context,
  required CloudPrintGateway gateway,
  required CloudPrintJob job,
}) => showGinkgoModalSheet<void>(
  context: context,
  builder: (sheetContext) => _CloudPrintPreviewSheet(
    gateway: gateway,
    job: job,
  ),
);

class _CloudPrintPreviewSheet extends StatefulWidget {
  const _CloudPrintPreviewSheet({required this.gateway, required this.job});

  final CloudPrintGateway gateway;
  final CloudPrintJob job;

  @override
  State<_CloudPrintPreviewSheet> createState() =>
      _CloudPrintPreviewSheetState();
}

class _CloudPrintPreviewSheetState extends State<_CloudPrintPreviewSheet> {
  int _page = 1;
  bool _loading = false;
  Uint8List? _pngBytes;
  FailureCode? _failure;
  bool _imagePreviewUnsupported = false;
  int _token = 0;

  int get _totalPages => widget.job.pages ?? 1;

  @override
  void initState() {
    super.initState();
    if (widget.job.pages == null || widget.job.pages! > 0) {
      unawaited(_loadPage(1));
    }
  }

  Future<void> _loadPage(int page) async {
    final total = widget.job.pages;
    if (page < 1 || (total != null && page > total)) return;
    final token = ++_token;
    setState(() {
      _page = page;
      _loading = true;
      _failure = null;
      _imagePreviewUnsupported = false;
    });
    CloudPrintPreviewRead result;
    try {
      result = await widget.gateway.loadCloudPrintPreview(
        jobId: widget.job.id,
        rawCreateTime: widget.job.rawCreateTime,
        page: page,
      );
    } catch (_) {
      result = const CloudPrintPreviewRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (!mounted || token != _token) return;
    setState(() {
      _loading = false;
      if (result.failure == null && result.pngBytes != null) {
        _pngBytes = result.pngBytes;
        _failure = null;
        _imagePreviewUnsupported = false;
      } else {
        _pngBytes = null;
        _failure = result.failure ?? FailureCode.changedResponse;
        _imagePreviewUnsupported =
            widget.job.isRawImage && result.isImagePreviewUnsupported;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = (MediaQuery.sizeOf(context).height * 0.78).clamp(
      340.0,
      720.0,
    );
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final canvasFill = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final totalKnown = widget.job.pages;
    final hasPrev = _page > 1 && !_loading;
    final hasNext = totalKnown != null && _page < totalKnown && !_loading;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: sheetHeight),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.job.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GinkgoTypography.headline.copyWith(
                            color: label,
                          ),
                        ),
                        const SizedBox(height: GinkgoSpacing.xs),
                        Text(
                          totalKnown != null
                              ? '第 $_page / $totalKnown 页 · ${widget.job.copies} 份 · 双指可缩放'
                              : '第 $_page 页 · ${widget.job.copies} 份 · 双指可缩放',
                          style: GinkgoTypography.footnote.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    key: const Key('cloud-print-preview-close'),
                    padding: EdgeInsets.zero,
                    minimumSize: GinkgoButtonTokens.minTarget,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('关闭'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: GinkgoSpacing.edgeInsetsPage,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: canvasFill,
                    borderRadius: BorderRadius.circular(
                      GinkgoSurfaceTokens.cardRadius(context),
                    ),
                    border: Border.all(
                      color: GinkgoSurfaceTokens.borderColor(context),
                      width: GinkgoSurfaceTokens.borderWidth,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      GinkgoSurfaceTokens.cardRadius(context),
                    ),
                    child: _buildPreviewBody(),
                  ),
                ),
              ),
            ),
            if (totalKnown != null && totalKnown > 1)
              Padding(
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Opacity(
                      opacity: hasPrev ? 1.0 : 0.4,
                      child: GinkgoActionButton(
                        key: const Key('cloud-print-preview-prev'),
                        label: '上一页',
                        icon: CupertinoIcons.chevron_left,
                        variant: hasPrev
                            ? GinkgoButtonVariant.tinted
                            : GinkgoButtonVariant.subtle,
                        onPressed: hasPrev ? () => _loadPage(_page - 1) : null,
                      ),
                    ),
                    Text(
                      '$_page / $_totalPages',
                      style: GinkgoTypography.callout.copyWith(
                        color: label,
                        fontFeatures: GinkgoTypography.tabularDigits,
                      ),
                    ),
                    Opacity(
                      opacity: hasNext ? 1.0 : 0.4,
                      child: GinkgoActionButton(
                        key: const Key('cloud-print-preview-next'),
                        label: '下一页',
                        icon: CupertinoIcons.chevron_right,
                        variant: hasNext
                            ? GinkgoButtonVariant.tinted
                            : GinkgoButtonVariant.subtle,
                        onPressed: hasNext ? () => _loadPage(_page + 1) : null,
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: GinkgoSpacing.base),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewBody() {
    if (_loading) {
      return const Center(child: GinkgoActivity(size: GinkgoIconTokens.glyphLg));
    }
    if (_imagePreviewUnsupported) {
      return const Center(
        child: AppleEmptyState(
          title: '原格式图片暂不支持预览',
          description: '打印站无法预览原格式图片；开启「JPEG 自动封装为 PDF」后重新上传即可预览。',
          icon: CupertinoIcons.photo,
        ),
      );
    }
    if (_failure != null) {
      return Center(
        child: AppleEmptyState(
          title: '页面预览读取失败',
          description: cloudPrintFailureMessage(_failure!),
          error: true,
          action: '重试',
          onAction: () => _loadPage(_page),
        ),
      );
    }
    final bytes = _pngBytes;
    if (bytes == null) {
      return const Center(
        child: AppleEmptyState(
          title: '暂无可预览页面',
          description: '该文档尚未生成可预览的页码信息。',
          icon: CupertinoIcons.doc_text,
        ),
      );
    }
    return InteractiveViewer(
      minScale: 1.0,
      maxScale: 4.0,
      child: Center(
        child: Padding(
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            semanticLabel: '${widget.job.name} 第 $_page 页预览',
          ),
        ),
      ),
    );
  }
}
