import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Displays whitelisted images extracted from BYKC `courseDesc` HTML with
/// fullscreen zoom preview and optional save-to-gallery support.
class BykcDetailImagesSection extends StatelessWidget {
  const BykcDetailImagesSection({
    super.key,
    required this.courseId,
    required this.images,
    this.imageSaver,
  });

  final int courseId;
  final List<String> images;
  final GalleryImageSaver? imageSaver;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    return AppleSection(
      header: const Text('课程附件图片'),
      children: [
        Padding(
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Wrap(
            spacing: GinkgoSpacing.md,
            runSpacing: GinkgoSpacing.md,
            children: [
              for (var i = 0; i < images.length; i++)
                _BykcImageThumb(
                  key: ValueKey('bykc-detail-image-$i'),
                  source: images[i],
                  index: i,
                  onTap: () => _openPreview(context, images[i], i),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _openPreview(BuildContext context, String source, int index) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _BykcImagePreviewPage(
          source: source,
          title: '课程图片 ${index + 1}',
          fileName: 'ginkgo_bykc_${courseId}_${index + 1}.png',
          imageSaver: imageSaver,
        ),
      ),
    );
  }
}

class _BykcImageThumb extends StatelessWidget {
  const _BykcImageThumb({
    super.key,
    required this.source,
    required this.index,
    required this.onTap,
  });

  final String source;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final provider = _resolveProvider(source);
    final surface = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final thumbExtent = GinkgoLayout.rowHeight * 2.5;
    final cachePx = (thumbExtent * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 512);
    final thumbProvider = provider == null
        ? null
        : ResizeImage.resizeIfNeeded(cachePx, null, provider);
    return Semantics(
      button: true,
      label: '课程简介图片 ${index + 1}，轻点查看大图',
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GinkgoRadii.panel),
          child: Container(
            width: thumbExtent,
            height: thumbExtent,
            color: surface,
            child: thumbProvider == null
                ? Center(
                    child: Icon(
                      CupertinoIcons.photo,
                      color: secondary,
                    ),
                  )
                : Image(
                    image: thumbProvider,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(GinkgoSpacing.sm),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle,
                              color: secondary,
                            ),
                            const SizedBox(height: GinkgoSpacing.sm),
                            Text(
                              '加载失败',
                              style: AppleDesign.caption.copyWith(
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _BykcImagePreviewPage extends StatefulWidget {
  const _BykcImagePreviewPage({
    required this.source,
    required this.title,
    required this.fileName,
    this.imageSaver,
  });

  final String source;
  final String title;
  final String fileName;
  final GalleryImageSaver? imageSaver;

  @override
  State<_BykcImagePreviewPage> createState() => _BykcImagePreviewPageState();
}

class _BykcImagePreviewPageState extends State<_BykcImagePreviewPage> {
  bool _saving = false;
  String? _feedback;

  Future<void> _saveImage() async {
    final saver = widget.imageSaver;
    if (saver == null || _saving) return;
    setState(() {
      _saving = true;
      _feedback = null;
    });
    try {
      final pngBytes = await _loadPngBytes(widget.source);
      if (!mounted) return;
      if (pngBytes == null || pngBytes.isEmpty) {
        setState(() => _feedback = '图片尚未加载完成，暂不能保存。');
        return;
      }
      final status = await saver(
        pngBytes,
        fileName: widget.fileName,
        isCurrent: () => mounted,
      );
      if (!mounted) return;
      setState(() {
        _feedback = switch (status) {
          GalleryImageSaveStatus.savedToGallery => '已保存到系统相册',
          GalleryImageSaveStatus.savedToFile => '已保存图片文件',
          GalleryImageSaveStatus.cancelled => '已取消保存',
          GalleryImageSaveStatus.stale => null,
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _feedback = '保存失败，请检查相册权限后重试。');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _resolveProvider(widget.source);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.title),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
        trailing: widget.imageSaver == null
            ? null
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _saving ? null : _saveImage,
                child: _saving
                    ? const CupertinoActivityIndicator()
                    : const Text('保存'),
              ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (_feedback != null)
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Text(
                  _feedback!,
                  style: AppleDesign.footnote.copyWith(color: labelColor),
                ),
              ),
            Expanded(
              child: provider == null
                  ? Center(
                      child: Text(
                        '图片格式暂不支持预览',
                        style: AppleDesign.subheadline.copyWith(
                          color: secondary,
                        ),
                      ),
                    )
                  : InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Center(
                        child: Image(
                          image: provider,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stack) => Center(
                            child: Text(
                              '图片加载失败，请检查校园网或 WebVPN 连接',
                              style: AppleDesign.subheadline.copyWith(
                                color: secondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

const int _maxCachedImageProviders = 24;
final Map<String, ImageProvider> _providerCache = <String, ImageProvider>{};

ImageProvider? _resolveProvider(String source) {
  final cached = _providerCache.remove(source);
  if (cached != null) {
    _providerCache[source] = cached;
    return cached;
  }
  ImageProvider? resolved;
  final inlineBytes = decodeInlineImageBytes(source);
  if (inlineBytes != null) {
    resolved = MemoryImage(inlineBytes);
  } else {
    final uri = Uri.tryParse(source);
    if (uri != null && uri.scheme == 'https') {
      resolved = NetworkImage(source);
    }
  }
  if (resolved != null) {
    if (_providerCache.length >= _maxCachedImageProviders) {
      _providerCache.remove(_providerCache.keys.first);
    }
    _providerCache[source] = resolved;
  }
  return resolved;
}

/// Decodes a whitelisted `data:image/...;base64,...` inline image string.
Uint8List? decodeInlineImageBytes(String source) {
  final lower = source.toLowerCase();
  if (!lower.startsWith('data:image/')) return null;
  final comma = source.indexOf(',');
  if (comma <= 0) return null;
  final header = lower.substring(0, comma);
  if (!header.endsWith(';base64')) return null;
  try {
    return base64Decode(source.substring(comma + 1));
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> _loadPngBytes(String source) async {
  final lower = source.toLowerCase();
  if (lower.startsWith('data:image/png;base64,')) {
    return decodeInlineImageBytes(source);
  }
  final provider = _resolveProvider(source);
  if (provider == null) return null;
  final completer = Completer<ui.Image?>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) {
        completer.complete(info.image.clone());
      }
    },
    onError: (_, _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(null);
    },
  );
  stream.addListener(listener);
  final image = await completer.future.timeout(
    const Duration(seconds: 10),
    onTimeout: () {
      stream.removeListener(listener);
      return null;
    },
  );
  if (image == null) return null;
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
