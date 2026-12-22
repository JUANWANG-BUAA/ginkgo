import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

/// Shared navigation state above the mobile/desktop breakpoint. The concrete
/// shells are injected so this controller never imports their implementations.
class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    super.key,
    required this.service,
    required this.platformActions,
    required this.mobileBuilder,
    required this.desktopBuilder,
    this.accountName,
    this.accountId,
    this.route,
    this.onSignOut,
  });

  final MirrorService service;
  final PlatformActions platformActions;
  final Widget Function(WorkspaceShellState shell) mobileBuilder;
  final Widget Function(WorkspaceShellState shell) desktopBuilder;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;
  final Future<void> Function()? onSignOut;

  @override
  State<WorkspaceShell> createState() => WorkspaceShellState();
}

class WorkspaceShellState extends State<WorkspaceShell>
    with WidgetsBindingObserver {
  String selectedId = mobileDestinations.first.id;
  final navigators = <String, GlobalKey<NavigatorState>>{};
  final Set<String> visited = {};
  bool _restoredTab = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didHaveMemoryPressure() {
    SessionMemoryCache.shared.releaseSnapshots();
    if (widget.service case final DiscardableCacheOwner owner) {
      unawaited(owner.releaseCachedData());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restoredTab) return;
    _restoredTab = true;
    final prefs = AppPreferencesScope.of(context);
    final saved = prefs.hasBackingStore ? prefs.lastMobileTab : null;
    if (saved != null &&
        mobileDestinations.any((destination) => destination.id == saved)) {
      selectedId = saved;
    }
    // Restore exactly one destination. Adding Today before preferences are
    // resolved would eagerly start its queries behind the restored page.
    visited.add(selectedId);
  }

  int get mobileIndex {
    final index = mobileDestinations.indexWhere(
      (destination) => destination.id == selectedId,
    );
    return index < 0 ? 0 : index;
  }

  GlobalKey<NavigatorState> navigatorFor(String id) =>
      navigators.putIfAbsent(id, () => GlobalKey<NavigatorState>());

  void onMobileTab(int index, {bool persist = false}) {
    final id = mobileDestinations[index].id;
    selectedId = id;
    visited.add(id);
    if (persist && mounted) {
      unawaited(AppPreferencesScope.read(context).setLastMobileTab(id));
    }
  }

  void select(String id) {
    ReminderScope.read(context)?.setActive(id);
    if (selectedId == id) {
      navigators[id]?.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      selectedId = id;
      visited.add(id);
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        constraints.maxWidth >= GinkgoLayout.desktopBreakpoint
        ? widget.desktopBuilder(this)
        : widget.mobileBuilder(this),
  );
}
