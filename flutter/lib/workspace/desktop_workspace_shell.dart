import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show SelectionArea;
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/workspace/desktop_command_palette.dart';
import 'package:ginkgo_mirror/workspace/desktop_sidebar_panel.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';
import 'package:ginkgo_mirror/workspace/workspace_connection_frame.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell_controller.dart'
    show WorkspaceShellState;

import '../application/contracts.dart' show RouteChoice;
import '../application/platform_actions.dart';
import '../mirror_service.dart';

/// 桌面侧栏壳：侧栏 + IndexedStack 惰性挂载各目的地。选中状态、已访问
/// 集合与导航栈 key 由 [WorkspaceShellState] 持有，与移动壳共享。
class DesktopWorkspaceShell extends StatefulWidget {
  const DesktopWorkspaceShell({
    super.key,
    required this.shell,
    required this.service,
    required this.platformActions,
    this.accountName,
    this.accountId,
    this.route,
    this.onSignOut,
  });

  final WorkspaceShellState shell;
  final MirrorService service;
  final PlatformActions platformActions;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;
  final Future<void> Function()? onSignOut;

  @override
  State<DesktopWorkspaceShell> createState() => _DesktopWorkspaceShellState();
}

class _DesktopWorkspaceShellState extends State<DesktopWorkspaceShell> {
  // One view per visited destination. A sidebar animation only changes the
  // width inherited by its consumers, never the navigator or its route tree.
  final _views = <String, CupertinoTabView>{};
  bool _sidebarCollapsed = false;

  @override
  void didUpdateWidget(DesktopWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shell != widget.shell) _views.clear();
  }

  CupertinoTabView _viewFor(WorkspaceDestination destination) =>
      _views.putIfAbsent(
        destination.id,
        () => CupertinoTabView(
          key: ValueKey('desktop-destination-${destination.id}'),
          navigatorKey: widget.shell.navigatorFor(destination.id),
          builder: (context) {
            final bindings = context
                .dependOnInheritedWidgetOfExactType<_DesktopBindings>()!;
            return SelectionArea(
              child: WorkspaceConnectionFrame(
                destination: destination.id,
                child: destination.build(bindings.workspace),
              ),
            );
          },
        ),
      );

  void _openCommandPalette() {
    showDesktopCommandPalette(context, onSelect: widget.shell.select);
  }

  void _toggleSidebar() {
    setState(() => _sidebarCollapsed = !_sidebarCollapsed);
  }

  void _handleEscape() {
    final nav = widget.shell.navigatorFor(widget.shell.selectedId).currentState;
    if (nav != null && nav.canPop()) {
      nav.maybePop();
    }
  }

  double _maxWidthForRoute(BuildContext context, String id) {
    if (id == 'schedule' || id == 'exams') return double.infinity;
    if (GinkgoLayout.isDesktopPlatform(context) &&
        (id == 'today' ||
            id == 'homework' ||
            id == 'notices' ||
            id == 'grades' ||
            id == 'cloud-print' ||
            id == 'bhpan')) {
      return GinkgoLayout.desktopWideContentMaxWidth;
    }
    return GinkgoLayout.desktopContentMaxWidth;
  }

  @override
  Widget build(BuildContext context) {
    final rawSelected = widget.shell.selectedId;
    final selected = rawSelected == 'more' ? 'today' : rawSelected;
    // Insertion order keeps the existing navigation stacks in their slots.
    final open = [
      for (final id in {...widget.shell.visited, selected})
        if (id != 'more') ?destinationById(id),
    ];
    if (rawSelected == 'more') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.shell.selectedId == 'more') {
          widget.shell.select('today');
        }
      });
    }
    final pages = _PaneTransition(
      selected: selected,
      child: IndexedStack(
        index: open
            .indexWhere((item) => item.id == selected)
            .clamp(0, open.length - 1),
        children: [
          for (final destination in open)
            ExcludeFocus(
              excluding: selected != destination.id,
              child: TickerMode(
                enabled: selected == destination.id,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: _maxWidthForRoute(context, destination.id),
                    ),
                    child: _viewFor(destination),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openCommandPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openCommandPalette,
        const SingleActivator(LogicalKeyboardKey.comma, meta: true): () =>
            widget.shell.select('settings'),
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () =>
            widget.shell.select('settings'),
        const SingleActivator(LogicalKeyboardKey.backslash, meta: true):
            _toggleSidebar,
        const SingleActivator(LogicalKeyboardKey.backslash, control: true):
            _toggleSidebar,
        const SingleActivator(LogicalKeyboardKey.escape): _handleEscape,
      },
      child: Focus(
        autofocus: true,
        child: Row(
          children: [
            DesktopSidebarPanel(
              accountName: widget.accountName,
              isDemo: widget.service.isDemo,
              selected: selected,
              collapsed: _sidebarCollapsed,
              onSelect: widget.shell.select,
              onSearch: _openCommandPalette,
              onCollapse: _toggleSidebar,
            ),
            Expanded(
              child: ColoredBox(
                color: CupertinoColors.systemGroupedBackground.resolveFrom(
                  context,
                ),
                child: _DesktopBindings(
                  owner: widget,
                  child: LayoutBuilder(
                    builder: (context, constraints) => DesktopContentScope(
                      paneWidth: constraints.maxWidth,
                      sidebarCollapsed: _sidebarCollapsed,
                      onExpandSidebar: _sidebarCollapsed
                          ? _toggleSidebar
                          : null,
                      child: pages,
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

// CupertinoTabView retains the first route builder. Subscribe inside that
// builder so even an offstage root receives current service and account data.
class _DesktopBindings extends InheritedWidget {
  const _DesktopBindings({required this.owner, required super.child});
  final DesktopWorkspaceShell owner;

  WorkspaceContext get workspace => WorkspaceContext(
    service: owner.service,
    platformActions: owner.platformActions,
    mobile: false,
    accountName: owner.accountName,
    accountId: owner.accountId,
    route: owner.route,
    onSignOut: owner.onSignOut,
    openFeature: owner.shell.select,
    openSettings: () => owner.shell.select('settings'),
  );

  @override
  bool updateShouldNotify(_DesktopBindings oldWidget) {
    final old = oldWidget.owner;
    return old.shell != owner.shell ||
        !identical(old.service, owner.service) ||
        !identical(old.platformActions, owner.platformActions) ||
        old.accountName != owner.accountName ||
        old.accountId != owner.accountId ||
        old.route != owner.route ||
        old.onSignOut != owner.onSignOut;
  }
}

/// Preserve the IndexedStack (including its navigators) across selections.
/// The first destination is already in place when the window opens.
class _PaneTransition extends StatefulWidget {
  const _PaneTransition({required this.selected, required this.child});
  final String selected;
  final Widget child;
  @override
  State<_PaneTransition> createState() => _PaneTransitionState();
}

class _PaneTransitionState extends State<_PaneTransition>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: GinkgoMotion.pane,
    value: 1,
  );
  bool _enabled = false;
  double _travel = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        !GinkgoMotion.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled) _motion.value = 1;
  }

  @override
  void didUpdateWidget(_PaneTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_enabled && widget.selected != oldWidget.selected) {
      // Follow the order in the sidebar. During rapid switches use the
      // distance already travelled to avoid repeatedly flashing a full fade.
      int rank(String id) =>
          workspaceDestinations.indexWhere((item) => item.id == id);
      final direction = rank(widget.selected) < rank(oldWidget.selected)
          ? -1
          : 1;
      _travel =
          direction *
          GinkgoSpacing.sm *
          GinkgoMotion.glide.transform(_motion.value);
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motion,
    child: RepaintBoundary(child: widget.child),
    builder: (context, child) {
      final remaining = 1 - GinkgoMotion.glide.transform(_motion.value);
      return Transform.translate(
        offset: Offset(0, _travel * remaining),
        child: Opacity(
          opacity: 1 - 0.18 * remaining * _travel.abs() / GinkgoSpacing.sm,
          child: child,
        ),
      );
    },
  );
}
