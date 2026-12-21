import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/infrastructure/checkin_qr_saver.dart';
import 'package:ginkgo_mirror/infrastructure/homework_file_io.dart';
import 'package:ginkgo_mirror/infrastructure/learning_file_actions.dart';
import 'package:ginkgo_mirror/infrastructure/local_feature_file_store.dart';
import 'package:ginkgo_mirror/infrastructure/maintenance_service.dart';
import 'package:ginkgo_mirror/platform/android_qr_scanner.dart';
import 'package:ginkgo_mirror/platform/system_settings_service.dart';

const _systemSettings = NativeSystemSettingsService();

/// Production platform-action bindings assembled once for the root app.
final PlatformActions nativePlatformActions = PlatformActions(
  learningFileSaver: saveLearningFile,
  homeworkFilePicker: pickHomeworkFile,
  cloudPrintFilesPicker: pickCloudPrintFiles,
  multiFilesPicker: pickMultipleFiles,
  homeworkFileSave: saveAndOpenSchoolFile,
  bhpanFileSave: saveBhpanFile,
  checkinQrSaver: saveCheckinQrPng,
  galleryImageSaver: saveGalleryImagePng,
  checkinQrHelper: AndroidCheckinQrQuickHelper.shared,
  maintenance: const NativeMaintenanceService(),
  networkStatus: _systemSettings.networkStatus,
  openWifiSettings: _systemSettings.openWifiSettings,
  localFeatureStore: LocalFeatureFileStore.shared,
  qrScanner: defaultTargetPlatform == TargetPlatform.android
      ? scanAndroidQrCode
      : null,
);
