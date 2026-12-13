import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;

import 'maintenance.dart';
import 'safe_change_notifier.dart';

/// One best-effort check per root lifetime. No timers, downloads or installation.
class StartupUpdateController extends SafeChangeNotifier {
  StartupUpdateController(
    this.service, {
    this.timeout = const Duration(seconds: 8),
  });

  final MaintenanceService service;
  final Duration timeout;
  bool _started = false, _dismissed = false;
  InstalledVersion? installed;
  UpdateResult? result;
  DateTime? checkedAt;

  bool get visible => !_dismissed && result != null;

  Future<void> checkOnce() async {
    if (_started || isDisposed) return;
    _started = true;
    var expired = false;
    try {
      if (!service.supportsUpdates) return;
      final snapshot =
          await (() async {
            final version = await service.version();
            if (isDisposed || expired) return null;
            final update = await service.checkUpdate(version.version);
            return (version, update);
          })().timeout(
            timeout,
            onTimeout: () {
              expired = true;
              return null;
            },
          );
      if (isDisposed || snapshot == null) return;
      final (version, update) = snapshot;
      if (!update.available ||
          !update.apkAvailable ||
          (update.latest?.trim().isEmpty ?? true)) {
        return;
      }
      installed = version;
      result = update;
      checkedAt = DateTime.now();
      notifyListeners();
    } catch (_) {
      // An optional GitHub check must not block startup or impersonate an error
      // in school services. Late results after timeout are intentionally ignored.
      debugPrint('Startup update check unavailable; continuing normally.');
    }
  }

  void dismiss() {
    if (isDisposed || _dismissed) return;
    _dismissed = true;
    notifyListeners();
  }
}
