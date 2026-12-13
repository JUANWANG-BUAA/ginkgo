import 'package:flutter/widgets.dart';

/// Camera barcode/QR scanning mode requested by a feature page.
enum QrScanMode { library, isbn }

/// Platform-bound QR/barcode prompt port; null on platforms without camera UI.
typedef QrScanner = Future<String?> Function(
  BuildContext context, {
  QrScanMode mode,
});
