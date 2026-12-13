import 'package:flutter/widgets.dart';

import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;

typedef SessionReauthCallback = Future<void> Function({
  String? reason,
  RouteChoice? targetRoute,
  String? accountHint,
});

/// Non-blocking status of background session restoration when the workspace
/// opened immediately from an account-scoped offline cache.
enum WorkspaceOfflineState { online, syncing, offline }

/// Provides a non-destructive return to the login screen when an upstream
/// school session expires mid-use, keeping the user's remembered Keystore
/// password and auto-restore preference intact (unlike destructive sign-out).
class SessionReauthScope extends InheritedWidget {
  const SessionReauthScope({
    super.key,
    required this.onReauthenticate,
    this.offlineState = WorkspaceOfflineState.online,
    this.offlineMessage,
    this.offlineReauthNeeded = false,
    this.onRetryRestore,
    required super.child,
  });

  final SessionReauthCallback? onReauthenticate;
  final WorkspaceOfflineState offlineState;
  final String? offlineMessage;
  final bool offlineReauthNeeded;
  final Future<void> Function()? onRetryRestore;

  String get restoreLabel => offlineReauthNeeded ? '重新登录' : '重试连接';

  static SessionReauthCallback? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SessionReauthScope>()
      ?.onReauthenticate;

  /// Non-subscribing lookup safe inside event callbacks and async handlers.
  static SessionReauthCallback? read(BuildContext context) => context
      .getInheritedWidgetOfExactType<SessionReauthScope>()
      ?.onReauthenticate;

  static SessionReauthScope? scopeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionReauthScope>();

  @override
  bool updateShouldNotify(SessionReauthScope oldWidget) =>
      oldWidget.onReauthenticate != onReauthenticate ||
      oldWidget.offlineState != offlineState ||
      oldWidget.offlineMessage != offlineMessage ||
      oldWidget.offlineReauthNeeded != offlineReauthNeeded ||
      oldWidget.onRetryRestore != onRetryRestore;
}
