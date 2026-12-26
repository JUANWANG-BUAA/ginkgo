import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

import '../application/contracts.dart' show RouteChoice;
import '../application/platform_actions.dart';
import '../mirror_service.dart';

import 'package:ginkgo_mirror/widgets/reminder_badge.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/workspace/workspace_back_guard.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';
import 'package:ginkgo_mirror/workspace/workspace_connection_frame.dart';
import 'package:ginkgo_mirror/workspace/workspace_shell_controller.dart'
    show WorkspaceShellState;
import 'package:ginkgo_mirror/workspace/workspace_tab_transition.dart';

/// 移动标签壳：底部导航 + 每个目的地一个常驻导航栈。选中状态与导航栈
/// key 由 [WorkspaceShellState] 持有，跨断点旋转时随共享壳层保留。
class MobileWorkspaceShell extends StatefulWidget {
  const MobileWorkspaceShell({
    super.key,
    required this.shell,
    required this.service,
    required this.platformActions,
    this.accountName,
    this.accountId,
    this.route,
    this.onSignOut,
    this.externalDestinations,
    this.takeInitialDestination,
  });
  final WorkspaceShellState shell;
  final MirrorService service;
  final PlatformActions platformActions;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;
  final Future<void> Function()? onSignOut;
  final Stream<String>? externalDestinations;
  final Future<String?> Function()? takeInitialDestination;
  @override
  State<MobileWorkspaceShell> createState() => _MobileWorkspaceShellState();
}

class _MobileWorkspaceShellState extends State<MobileWorkspaceShell> {
  late final tabs = CupertinoTabController(
    initialIndex: widget.shell.mobileIndex,
  );
  final back = WorkspaceBackController();
  StreamSubscription<String>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    // Whatever tab this shell actually starts on becomes the selection, so a
    // desktop-only destination does not survive an impossible mobile state.
    widget.shell.onMobileTab(tabs.index);
    tabs.addListener(back.disarm);
    tabs.addListener(_readActive);
    _linkSubscription = widget.externalDestinations?.listen(_openExternal);
    final initial = widget.takeInitialDestination;
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final target = await initial();
        if (mounted && target != null) _openExternal(target);
      });
    }
  }

  @override
  void didUpdateWidget(covariant MobileWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalDestinations != widget.externalDestinations) {
      unawaited(_linkSubscription?.cancel());
      _linkSubscription = widget.externalDestinations?.listen(_openExternal);
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    tabs.removeListener(back.disarm);
    tabs.removeListener(_readActive);
    back.dispose();
    tabs.dispose();
    super.dispose();
  }

  void _openExternal(String id) {
    if (!mounted) return;
    final tabIndex = mobileDestinations.indexWhere(
      (destination) => destination.id == id,
    );
    if (tabIndex >= 0) {
      tabs.index = tabIndex;
      widget.shell.navigatorFor(id).currentState?.popUntil((r) => r.isFirst);
      return;
    }
    final destination = destinationById(id);
    if (destination == null) return;
    final activeId = mobileDestinations[tabs.index].id;
    final nav = widget.shell.navigatorFor(activeId).currentState;
    if (nav == null) return;
    nav.popUntil((r) => r.isFirst);
    nav.push(
      CupertinoPageRoute<void>(
        builder: (detailContext) =>
            destination.build(_contextFor(detailContext)),
      ),
    );
  }

  void _readActive() {
    widget.shell.onMobileTab(tabs.index, persist: true);
    ReminderScope.read(context)?.setActive(mobileDestinations[tabs.index].id);
  }

  WorkspaceContext _contextFor(BuildContext navigatorContext) =>
      WorkspaceContext(
        service: widget.service,
        platformActions: widget.platformActions,
        mobile: true,
        accountName: widget.accountName,
        accountId: widget.accountId,
        route: widget.route,
        onSignOut: widget.onSignOut,
        openFeature: (id) {
          final index = mobileDestinations.indexWhere(
            (destination) => destination.id == id,
          );
          if (!mounted || !navigatorContext.mounted) return;
          if (index >= 0) {
            tabs.index = index;
            return;
          }
          final destination = destinationById(id);
          if (destination == null) return;
          Navigator.of(navigatorContext).push(
            CupertinoPageRoute<void>(
              builder: (detailContext) =>
                  destination.build(_contextFor(detailContext)),
            ),
          );
        },
        openSettings: () {
          if (!mounted || !navigatorContext.mounted) return;
          Navigator.of(navigatorContext).push(
            CupertinoPageRoute<void>(
              builder: (detailContext) =>
                  destinationById('settings')!
                      .build(_contextFor(detailContext)),
            ),
          );
        },
      );

  Widget _buildRoot(BuildContext context, WorkspaceDestination destination) =>
      guardWorkspaceBack(
        onBack: () => back.back(
          atWorkspace: tabs.index == 0,
          goToWorkspace: () => tabs.index = 0,
        ),
        child: WorkspaceConnectionFrame(
          destination: destination.id,
          child: destination.build(_contextFor(context)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final destinations = mobileDestinations;
    final media = MediaQuery.of(context);
    final needsMacTrafficLightInset =
        defaultTargetPlatform == TargetPlatform.macOS &&
        media.padding.top < GinkgoSpacing.desktopTrafficLightInset;
    final body = guardWorkspaceBack(
      // Keep Android back delivery in Flutter while a newly selected tab's
      // navigator is mounting. Its own first-route guard handles the action.
      onBack: () {},
      child: Stack(
        children: [
          WorkspaceTabMotion(
            controller: tabs,
            child: WorkspaceTabScaffold(
              controller: tabs,
              tabBar: CupertinoTabBar(
                items: [
                  for (final destination in destinations)
                    BottomNavigationBarItem(
                      icon: _tabIcon(
                        context,
                        destination.id,
                        destination.icon,
                        false,
                      ),
                      activeIcon: _tabIcon(
                        context,
                        destination.id,
                        destination.icon,
                        true,
                      ),
                      label: destination.mobileLabel ?? destination.title,
                    ),
                ],
              ),
              tabBuilder: (tabContext, index) => CupertinoTabView(
                navigatorKey: widget.shell.navigatorFor(destinations[index].id),
                navigatorObservers: [_DisarmExitOnNavigation(back)],
                builder: WorkspacePageScope.builderFor(destinations[index]),
              ),
            ),
          ),
          WorkspaceBackHint(controller: back),
        ],
      ),
    );
    final scoped = WorkspacePageScope(
      configuration: widget.shell.widget,
      buildRoot: _buildRoot,
      child: body,
    );
    if (!needsMacTrafficLightInset) return scoped;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          top: GinkgoSpacing.desktopTrafficLightInset,
        ),
      ),
      child: scoped,
    );
  }
}

class _DisarmExitOnNavigation extends NavigatorObserver {
  _DisarmExitOnNavigation(this.back);
  final WorkspaceBackController back;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    back.disarm();
  }
}

Widget _tabIcon(BuildContext context, String id, IconData icon, bool active) =>
    AnimatedScale(
      scale: active ? 1.04 : 0.95,
      duration: GinkgoMotion.resolve(
        context,
        active ? GinkgoMotion.release : GinkgoMotion.normal,
      ),
      curve: active ? GinkgoMotion.rebound : GinkgoMotion.decelerate,
      child: ReminderBadge(
        count: ReminderScope.of(context)?.unread(id) ?? 0,
        child: Icon(icon),
      ),
    );
