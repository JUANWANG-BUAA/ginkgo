import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/qr_scanner.dart';
import 'package:ginkgo_mirror/features/library/library_books_page.dart';
import 'package:ginkgo_mirror/features/library/library_controller.dart';
import 'package:ginkgo_mirror/features/library/library_scan_sheet.dart';
import 'package:ginkgo_mirror/features/library/library_seat_page.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Orchestrates scanning a library QR or ISBN barcode, resolving it via Rust,
/// and routing safely while preserving controller generation guards.
Future<void> startLibraryScanFlow({
  required BuildContext context,
  required LibraryGateway service,
  required LibraryController controller,
  required LibraryController Function() currentController,
  required QrScanner? qrScanner,
}) async {
  if (qrScanner == null) return;
  final pageNavigator = Navigator.of(context);
  final rootNavigator = Navigator.of(context, rootNavigator: true);
  final raw = await qrScanner(context, mode: QrScanMode.library);
  if (!context.mounted ||
      !identical(currentController(), controller) ||
      raw == null ||
      raw.trim().isEmpty) {
    return;
  }

  final loadingRoute = CupertinoDialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: CupertinoAlertDialog(
        content: GinkgoLoadingView(label: '正在解析二维码…', compact: true),
      ),
    ),
  );
  unawaited(rootNavigator.push(loadingRoute));

  LibraryQrResolutionResponse? resolved;
  try {
    resolved = await service.resolveLibraryQr(raw);
  } catch (_) {
    resolved = null;
  } finally {
    if (rootNavigator.mounted && loadingRoute.isActive) {
      rootNavigator.removeRoute(loadingRoute);
    }
  }

  if (!context.mounted || !identical(currentController(), controller)) return;

  if (resolved == null || resolved.failure != null) {
    final text = resolved == null
        ? '二维码解析失败，请稍后重试。'
        : resolved.failureDetail == 'library_qr_invalid'
        ? '该座位二维码无效或已停用，请确认后重试或手动选座。'
        : failureMessage(resolved.failure, detail: resolved.failureDetail);
    await _showNotice(context, title: '无法解析', message: text);
    return;
  }

  switch (resolved.kind) {
    case LibraryQrKind.bookIsbn:
      final isbn = resolved.isbn;
      if (isbn == null || isbn.isEmpty) {
        await _showNotice(
          context,
          title: '未识别图书条码',
          message: '请对准图书背面的 13 位 ISBN 条码重试。',
        );
        return;
      }
      await pageNavigator.push(
        CupertinoPageRoute<void>(
          builder: (_) => LibraryBooksPage(
            service: service,
            initialQuery: isbn,
            qrScanner: qrScanner,
          ),
        ),
      );
    case LibraryQrKind.unsupported:
      await _showNotice(
        context,
        title: '暂不支持该二维码',
        message: '目前仅支持北航图书馆座位二维码与图书背面 13 位 ISBN 条码。',
      );
    case LibraryQrKind.librarySeat:
      final areaId = resolved.areaId;
      final seatId = resolved.seatId;
      if (areaId == null || seatId == null) {
        await _showNotice(
          context,
          title: '无法识别座位',
          message: '座位二维码信息不完整，请重试或手动选座。',
        );
        return;
      }
      final areaName = resolved.areaName?.trim().isNotEmpty == true
          ? resolved.areaName!.trim()
          : '区域 $areaId';
      await showGinkgoModalSheet<void>(
        context: context,
        builder: (_) => LibraryScanSheet(
          service: service,
          controller: controller,
          currentController: currentController,
          resolution: resolved!,
          onOpenAreaSeats: (slot) {
            if (!pageNavigator.mounted ||
                !identical(currentController(), controller)) {
              return;
            }
            pageNavigator.push(
              CupertinoPageRoute<void>(
                builder: (sheetCtx) => LibrarySeatPage(
                  service: service,
                  area: LibraryArea(
                    id: areaId,
                    name: areaName,
                    free: 0,
                    total: 0,
                  ),
                  slot: slot,
                  onReservationChanged: controller.reservationChanged,
                  onViewReservations: () =>
                      Navigator.of(sheetCtx).popUntil((route) => route.isFirst),
                ),
              ),
            );
          },
        ),
      );
  }
}

Future<void> _showNotice(
  BuildContext context, {
  required String title,
  required String message,
}) => showCupertinoDialog<void>(
  context: context,
  builder: (dialogContext) => CupertinoAlertDialog(
    title: Text(title),
    content: Text(message),
    actions: [
      CupertinoDialogAction(
        isDefaultAction: true,
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: const Text('知道了'),
      ),
    ],
  ),
);
