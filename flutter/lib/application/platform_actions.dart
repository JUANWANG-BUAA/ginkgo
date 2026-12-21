import 'package:ginkgo_mirror/application/checkin_qr.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/qr_scanner.dart';

/// The platform actions the presentation layer needs.
///
/// The composition root binds the real implementations once, above the
/// pages. A page receives what it needs through the page context instead of
/// naming an adapter, so the page and the workspace always share one
/// capability.
class PlatformActions {
  const PlatformActions({
    this.learningFileSaver,
    this.homeworkFilePicker,
    this.cloudPrintFilesPicker,
    this.multiFilesPicker,
    this.homeworkFileSave,
    this.bhpanFileSave,
    this.checkinQrSaver,
    this.galleryImageSaver,
    this.checkinQrHelper,
    this.maintenance,
    this.networkStatus,
    this.openWifiSettings,
    this.localFeatureStore,
    this.qrScanner,
  });

  /// Saves a learning resource locally and offers to open it.
  final LearningFileSaver? learningFileSaver;

  /// Asks the user for a file.
  final HomeworkFilePicker? homeworkFilePicker;

  /// Asks the user for one or more files for library cloud print.
  final CloudPrintFilesPicker? cloudPrintFilesPicker;

  /// Asks the user for one or more general local files (e.g. cloud drive).
  final CloudPrintFilesPicker? multiFilesPicker;

  /// Saves the chosen file and reports what happened.
  final HomeworkFileSave? homeworkFileSave;

  /// Saves a cloud-drive file locally (with the cloud-drive size ceiling).
  final HomeworkFileSave? bhpanFileSave;

  /// Writes a single overwritten check-in QR image to the album or chosen file.
  final CheckinQrSaver? checkinQrSaver;

  /// Writes a distinct user-saved PNG (e.g. BYKC poster/QR) without touching
  /// the overwritten check-in QR slot.
  final GalleryImageSaver? galleryImageSaver;

  /// Optional Android quick-jump and notification-shade refresh helper.
  final CheckinQrQuickHelper? checkinQrHelper;

  /// The update and self-check capability.
  final MaintenanceService? maintenance;

  /// Checks Android network capability (e.g. `captivePortal`, `offline`, `validated`).
  final Future<String> Function()? networkStatus;

  /// Opens system Wi-Fi settings so the user can complete campus portal login.
  final Future<bool> Function()? openWifiSettings;

  /// Account-isolated local store for non-credential client features (BYKC
  /// filters, grade simulation presets, custom courses, grade baselines).
  final LocalFeatureStore? localFeatureStore;

  /// Optional camera QR/barcode scanner for Android.
  final QrScanner? qrScanner;
}
