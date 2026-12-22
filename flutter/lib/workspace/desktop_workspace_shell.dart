import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/material.dart' show SelectionArea;
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';
import 'package:ginkgo_mirror/workspace/desktop_command_palette.dart';
import 'package:ginkgo_mirror/workspace/desktop_workspace_sidebar.dart';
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
  final _sidebarScrollController = ScrollController();
  final Set<WorkspaceSection> _collapsedSections = {};
  bool _sidebarCollapsed = false;

  @override
  void dispose() {
    _sidebarScrollController.dispose();
    super.dispose();
  }

  WorkspaceContext _contextFor() => WorkspaceContext(
    service: widget.service,
    platformActions: widget.platformActions,
    mobile: false,
    accountName: widget.accountName,
    accountId: widget.accountId,
    route: widget.route,
    onSignOut: widget.onSignOut,
    // 移动端专属的“预约”聚合页在桌面没有对应目的地，沿用旧行为落到图书馆。
    openFeature: (id) => widget.shell.select(id),
    openSettings: () => widget.shell.select('settings'),
  );

  void _openCommandPalette() {
    showDesktopCommandPalette(context, onSelect: widget.shell.select);
  }

  void _toggleSidebar() {
    setState(() => _sidebarCollapsed = !_sidebarCollapsed);
  }

  void _toggleSection(WorkspaceSection section) {
    setState(() {
      if (!_collapsedSections.add(section)) {
        _collapsedSections.remove(section);
      }
    });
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
    final isMac = defaultTargetPlatform == TargetPlatform.macOS;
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
            ClipRect(
              child: AnimatedSize(
                duration: GinkgoMotion.resolve(context, GinkgoMotion.standard),
                curve: GinkgoMotion.spring,
                alignment: Alignment.centerLeft,
                child: _sidebarCollapsed
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            key: const Key('desktop-sidebar'),
                            width: GinkgoLayout.desktopSidebarWidth,
                            color: CupertinoColors.systemGroupedBackground
                                .resolveFrom(context),
                            child: SafeArea(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (isMac)
                                    const SizedBox(
                                      height: GinkgoSpacing
                                          .desktopTrafficLightInset,
                                    ),
                                  workspaceBrandIdentity(
                                    context,
                                    accountName: widget.accountName,
                                    isDemo: widget.service.isDemo,
                                    onCollapseSidebar: _toggleSidebar,
                                  ),
                                  workspaceSidebarSearchTrigger(
                                    context,
                                    onPressed: _openCommandPalette,
                                  ),
                                  Expanded(
                                    child: CupertinoScrollbar(
                                      controller: _sidebarScrollController,
                                      thumbVisibility: true,
                                      thickness: GinkgoLayout
                                          .desktopScrollbarThickness,
                                      child: ListView(
                                        controller: _sidebarScrollController,
                                        // Mount visible destinations and one row ahead,
                                        // even when a section contains many services.
                                        scrollCacheExtent:
                                            const ScrollCacheExtent.pixels(
                                              GinkgoLayout.desktopRowHeight,
                                            ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: GinkgoSpacing.sm,
                                          vertical: GinkgoSpacing.xs,
                                        ),
                                        children: [
                                          for (final section
                                              in WorkspaceSection.values) ...[
                                            workspaceSidebarSectionHeader(
                                              context,
                                              section: section,
                                              collapsed: _collapsedSections
                                                  .contains(section),
                                              onToggle: () =>
                                                  _toggleSection(section),
                                            ),
                                            for (final destination
                                                in sidebarDestinations(section))
                                              GinkgoDisclosure(
                                                key: ValueKey(destination.id),
                                                expanded:
                                                    selected ==
                                                        destination.id ||
                                                    !_collapsedSections
                                                        .contains(section),
                                                builder: (context) =>
                                                    workspaceSidebarItem(
                                                      context,
                                                      destination: destination,
                                                      selected:
                                                          selected ==
                                                          destination.id,
                                                      onPressed: () =>
                                                          widget.shell.select(
                                                            destination.id,
                                                          ),
                                                    ),
                                              ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  workspaceSidebarFooter(
                                    context,
                                    isSelected: (id) => selected == id,
                                    onSelect: widget.shell.select,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            width: GinkgoSpacing.hairline,
                            color: CupertinoColors.separator.resolveFrom(
                              context,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: CupertinoColors.systemGroupedBackground.resolveFrom(
                  context,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => DesktopContentScope(
                    paneWidth: constraints.maxWidth,
                    sidebarCollapsed: _sidebarCollapsed,
                    onExpandSidebar: _sidebarCollapsed ? _toggleSidebar : null,
                    child: _PaneTransition(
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
                                      maxWidth: _maxWidthForRoute(
                                        context,
                                        destination.id,
                                      ),
                                    ),
                                    child: CupertinoTabView(
                                      key: ValueKey(
                                        'desktop-destination-${destination.id}',
                                      ),
                                      navigatorKey: widget.shell.navigatorFor(
                                        destination.id,
                                      ),
                                      builder: (_) => SelectionArea(
                                        child: WorkspaceConnectionFrame(
                                          destination: destination.id,
                                          child: destination.build(
                                            _contextFor(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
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
        offset: Offset(0, 10 * remaining),
        child: Opacity(opacity: 1 - 0.32 * remaining, child: child),
      );
    },
  );
}
