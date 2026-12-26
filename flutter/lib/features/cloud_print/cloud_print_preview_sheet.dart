import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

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
  enableBodySwipeDismiss: false,
  desktopMaxWidth: 720,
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
  final TransformationController _transform = TransformationController();
  int _page = 1;
  int _pageDirection = 1;
  bool _loading = false;
  Uint8List? _pngBytes;
  FailureCode? _failure;
  bool _imagePreviewUnsupported = false;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    if (widget.job.pages == null || widget.job.pages! > 0) {
      unawaited(_loadPage(1));
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _setZoom(double scale) {
    final clamped = scale.clamp(1.0, 4.0);
    _transform.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
  }

  double get _currentZoom => _transform.value.getMaxScaleOnAxis();

  Future<void> _loadPage(int page) async {
    final total = widget.job.pages;
    if (page < 1 || (total != null && page > total)) return;
    final token = ++_token;
    final nextDirection = page < _page ? -1 : 1;
    _transform.value = Matrix4.identity();
    setState(() {
      _pageDirection = nextDirection;
      _page = page;
      _loading = true;
      _pngBytes = null;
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
    final desktop = GinkgoLayout.isDesktopPlatform(context);
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final canvasFill = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final totalKnown = widget.job.pages;
    final hasPrev = _page > 1 && !_loading;
    final hasNext = (totalKnown == null || _page < totalKnown) && !_loading;
    final showPager = totalKnown == null || totalKnown > 1;
    final subtitleParts = <String>[
      if (totalKnown == null)
        '第 $_page 页'
      else if (totalKnown > 0)
        '第 $_page / $totalKnown 页',
      '${widget.job.copies} 份',
      if (_pngBytes != null) desktop ? '可用按钮或方向键翻页缩放' : '双指可缩放',
    ];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          if (hasPrev) unawaited(_loadPage(_page - 1));
        },
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          if (hasNext) unawaited(_loadPage(_page + 1));
        },
      },
      child: Focus(
        autofocus: desktop,
        child: ConstrainedBox(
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
                              subtitleParts.join(' · '),
                              style: GinkgoTypography.footnote.copyWith(
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (desktop && _pngBytes != null) ...[
                        GinkgoIconButton(
                          icon: CupertinoIcons.zoom_out,
                          label: '缩小预览',
                          variant: GinkgoIconButtonVariant.tonal,
                          onPressed: _currentZoom > 1.01
                              ? () => setState(
                                  () => _setZoom(_currentZoom - 0.5),
                                )
                              : null,
                        ),
                        GinkgoIconButton(
                          icon: CupertinoIcons.zoom_in,
                          label: '放大预览',
                          variant: GinkgoIconButtonVariant.tonal,
                          onPressed: _currentZoom < 3.99
                              ? () => setState(
                                  () => _setZoom(_currentZoom + 0.5),
                                )
                              : null,
                        ),
                      ],
                      GinkgoActionButton(
                        buttonKey: const Key('cloud-print-preview-close'),
                        label: '关闭',
                        variant: GinkgoButtonVariant.ghost,
                        onPressed: () => Navigator.of(context).pop(),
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
                        child: GinkgoDirectionalSlide(
                          direction: _pageDirection,
                          child: KeyedSubtree(
                            key: ValueKey(
                              'preview-$_page-${_loading ? 'loading' : (_pngBytes != null ? 'img' : 'state')}',
                            ),
                            child: _buildPreviewBody(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (showPager)
                  Padding(
                    padding: GinkgoSpacing.edgeInsetsCard,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        GinkgoActionButton(
                          key: const Key('cloud-print-preview-prev'),
                          label: '上一页',
                          icon: CupertinoIcons.chevron_left,
                          variant: hasPrev
                              ? GinkgoButtonVariant.tinted
                              : GinkgoButtonVariant.subtle,
                          onPressed: hasPrev ? () => _loadPage(_page - 1) : null,
                        ),
                        Text(
                          totalKnown != null
                              ? '$_page / $totalKnown'
                              : '第 $_page 页',
                          style: GinkgoTypography.callout.copyWith(
                            color: label,
                            fontFeatures: GinkgoTypography.tabularDigits,
                          ),
                        ),
                        GinkgoActionButton(
                          key: const Key('cloud-print-preview-next'),
                          label: '下一页',
                          icon: CupertinoIcons.chevron_right,
                          iconAfterLabel: true,
                          variant: hasNext
                              ? GinkgoButtonVariant.tinted
                              : GinkgoButtonVariant.subtle,
                          onPressed: hasNext ? () => _loadPage(_page + 1) : null,
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: GinkgoSpacing.base),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewBody() {
    if (_loading) {
      return const Center(
        child: GinkgoLoadingView(label: '正在加载页面预览…', compact: true),
      );
    }
    if (_imagePreviewUnsupported) {
      return const Center(
        child: SingleChildScrollView(
          child: AppleEmptyState(
            title: '原格式图片暂不支持预览',
            description: '打印站无法预览原格式图片；开启「JPEG 自动封装为 PDF」后重新上传即可预览。',
            icon: CupertinoIcons.photo,
          ),
        ),
      );
    }
    if (_failure != null) {
      return Center(
        child: SingleChildScrollView(
          child: AppleEmptyState(
            title: '页面预览读取失败',
            description: cloudPrintFailureMessage(_failure!),
            error: true,
            action: '重试',
            onAction: () => _loadPage(_page),
          ),
        ),
      );
    }
    final bytes = _pngBytes;
    if (bytes == null) {
      return const Center(
        child: SingleChildScrollView(
          child: AppleEmptyState(
            title: '暂无可预览页面',
            description: '该文档尚未生成可预览的页码信息。',
            icon: CupertinoIcons.doc_text,
          ),
        ),
      );
    }
    return InteractiveViewer(
      transformationController: _transform,
      minScale: 1.0,
      maxScale: 4.0,
      child: Center(
        child: Padding(
          padding: GinkgoSpacing.edgeInsetsCard,
          child: _PreviewImage(
            bytes: bytes,
            label: '${widget.job.name} 第 $_page 页预览',
          ),
        ),
      ),
    );
  }
}

/// The switcher keeps the outgoing page alive until its exit animation ends.
/// Release that page's decoded pixels only once its Image has unmounted.
class _PreviewImage extends StatefulWidget {
  _PreviewImage({required Uint8List bytes, required this.label})
    : image = MemoryImage(bytes),
      super(key: ObjectKey(bytes));

  final MemoryImage image;
  final String label;

  @override
  State<_PreviewImage> createState() => _PreviewImageState();
}

class _PreviewImageState extends State<_PreviewImage> {
  @override
  void dispose() {
    final cache = PaintingBinding.instance.imageCache;
    final status = cache.statusForKey(widget.image);
    // A new page or another widget may be displaying the same bytes.
    // Pending decodes have a cache listener of their own. Removing it keeps
    // them from repopulating the cache without detaching live consumers.
    if (!status.live || status.pending) {
      cache.evict(widget.image, includeLive: false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Image(
    image: widget.image,
    fit: BoxFit.contain,
    semanticLabel: widget.label,
  );
}
