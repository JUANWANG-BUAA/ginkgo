import 'package:flutter/foundation.dart';

/// A [ChangeNotifier] that tracks disposal so late async callbacks and
/// microtasks cannot throw by calling [notifyListeners] after [dispose].
abstract class SafeChangeNotifier extends ChangeNotifier {
  bool _disposed = false;

  /// Whether [dispose] has already been called on this notifier.
  bool get isDisposed => _disposed;

  /// Notifies listeners only when this notifier has not been disposed.
  @protected
  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  @mustCallSuper
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
