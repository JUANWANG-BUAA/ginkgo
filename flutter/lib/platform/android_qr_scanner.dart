import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/qr_scanner.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/platform/system_settings_service.dart';
import 'package:ginkgo_mirror/shared/isbn.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Launches the Android Cupertino QR/barcode scanner route and returns the
/// raw scanned string, or null when cancelled.
Future<String?> scanAndroidQrCode(
  BuildContext context, {
  QrScanMode mode = QrScanMode.library,
}) => Navigator.of(context, rootNavigator: true).push<String?>(
  CupertinoPageRoute<String?>(
    fullscreenDialog: true,
    builder: (_) => _AndroidQrScannerPage(mode: mode),
  ),
);

class _AndroidQrScannerPage extends StatefulWidget {
  const _AndroidQrScannerPage({required this.mode});

  final QrScanMode mode;

  @override
  State<_AndroidQrScannerPage> createState() => _AndroidQrScannerPageState();
}

class _AndroidQrScannerPageState extends State<_AndroidQrScannerPage>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _handled = false;
  int _unmatchedFrames = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      cameraResolution: const Size(1280, 720),
      detectionSpeed: DetectionSpeed.normal,
      formats: widget.mode == QrScanMode.isbn
          ? const [BarcodeFormat.ean13]
          : const [BarcodeFormat.qrCode, BarcodeFormat.ean13],
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_handled || !mounted) return;
    if (state == AppLifecycleState.resumed) {
      if (!_controller.value.isRunning) {
        unawaited(_restartCamera());
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_controller.value.isRunning) {
        unawaited(_pauseCamera());
      }
    }
  }

  Future<void> _restartCamera() async {
    if (_handled || !mounted) return;
    try {
      await _controller.start();
    } catch (_) {}
  }

  Future<void> _pauseCamera() async {
    try {
      await _controller.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _close([String? value]) async {
    if (_handled) return;
    _handled = true;
    try {
      await _controller.stop();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pop(value);
  }

  bool _isHttpsUri(String raw) {
    final uri = Uri.tryParse(raw);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    String? firstNonEmpty;
    String? httpsCandidate;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      firstNonEmpty ??= raw;
      // ISBN-13 has a checksum, so prefer it over incidental URLs (e.g. a
      // publisher QR printed beside a book's ISBN barcode).
      if (normalizeIsbn13(raw) != null) {
        _unmatchedFrames = 0;
        unawaited(_close(raw));
        return;
      }
      if (widget.mode == QrScanMode.library &&
          httpsCandidate == null &&
          _isHttpsUri(raw)) {
        httpsCandidate = raw;
      }
    }
    if (httpsCandidate != null) {
      _unmatchedFrames = 0;
      unawaited(_close(httpsCandidate));
      return;
    }
    if (firstNonEmpty != null) {
      _unmatchedFrames++;
      if (_unmatchedFrames >= 3) {
        unawaited(_close(firstNonEmpty));
      }
    }
  }

  String get _title =>
      widget.mode == QrScanMode.isbn ? '扫描图书 ISBN' : '扫一扫';

  String get _hint => widget.mode == QrScanMode.isbn
      ? '对准图书背面的 13 位 ISBN 条码'
      : '对准图书馆座位二维码或图书背面 ISBN 条码';

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_close());
        }
      },
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.black,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: CupertinoColors.black.withValues(alpha: 0.72),
          border: null,
          leading: Semantics(
            button: true,
            label: '关闭扫码',
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(
                GinkgoSpacing.touchTarget,
                GinkgoSpacing.touchTarget,
              ),
              onPressed: () => unawaited(_close()),
              child: const Icon(
                CupertinoIcons.xmark,
                color: CupertinoColors.white,
              ),
            ),
          ),
          middle: Text(
            _title,
            style: GinkgoTypography.headline.copyWith(
              color: CupertinoColors.white,
            ),
          ),
          trailing: ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final on = state.torchState == TorchState.on;
              return Semantics(
                button: true,
                label: on ? '关闭手电筒' : '打开手电筒',
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(
                    GinkgoSpacing.touchTarget,
                    GinkgoSpacing.touchTarget,
                  ),
                  onPressed: () => unawaited(_controller.toggleTorch()),
                  child: Icon(
                    on
                        ? CupertinoIcons.bolt_fill
                        : CupertinoIcons.bolt_slash,
                    color: on
                        ? CupertinoColors.systemYellow
                        : CupertinoColors.white,
                  ),
                ),
              );
            },
          ),
        ),
        child: MobileScanner(
          controller: _controller,
          tapToFocus: true,
          onDetect: _onDetect,
          placeholderBuilder: (context) => const Center(
            child: GinkgoLoadingView(label: '正在启动相机…', compact: true),
          ),
          errorBuilder: (context, error) => _ScannerErrorView(
            error: error,
            onRetry: () => unawaited(_restartCamera()),
            onClose: () => unawaited(_close()),
          ),
          overlayBuilder: (context, _) => IgnorePointer(
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    margin: const EdgeInsets.all(GinkgoSpacing.xl),
                    padding: GinkgoSpacing.edgeInsetsListTile,
                    decoration: BoxDecoration(
                      color: CupertinoColors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(GinkgoRadii.panel),
                    ),
                    child: Text(
                      _hint,
                      textAlign: TextAlign.center,
                      style: GinkgoTypography.callout.copyWith(
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerErrorView extends StatelessWidget {
  const _ScannerErrorView({
    required this.error,
    required this.onRetry,
    required this.onClose,
  });

  final MobileScannerException error;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final permissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    final message = permissionDenied
        ? '未获得相机权限，无法扫描二维码或图书条码。请在系统设置中开启相机权限后重试。'
        : '相机暂时无法打开，请检查设备相机是否被占用。';
    return ColoredBox(
      color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(GinkgoSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.camera,
                size: GinkgoIconTokens.lg,
                color: GinkgoColors.secondaryLabel,
              ),
              const SizedBox(height: GinkgoSpacing.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GinkgoTypography.body.copyWith(
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.base),
              if (permissionDenied) ...[
                CupertinoButton.filled(
                  onPressed: () {
                    unawaited(const NativeSystemSettingsService().openAppSettings());
                  },
                  child: const Text('前往系统设置'),
                ),
                const SizedBox(height: GinkgoSpacing.sm),
              ],
              CupertinoButton(
                onPressed: onRetry,
                child: const Text('重试'),
              ),
              CupertinoButton(
                onPressed: onClose,
                child: const Text('返回'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
