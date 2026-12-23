import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/filter_choices.dart';
import 'package:ginkgo_mirror/workspace/more_hub_cards.dart';
import 'package:ginkgo_mirror/workspace/service_directory.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_shortcut_preferences.dart';
import 'package:ginkgo_mirror/workspace/workspace_shortcuts.dart';
import 'package:ginkgo_mirror/workspace/workspace_types.dart';

/// The "更多" surface: the five primary destinations live in the tab bar,
/// everything else lives here.
///
/// Pinned services are promoted to the top of this list and removed from their
/// normal group below, so every service has one navigable row on this surface.
class MorePage extends StatefulWidget {
  const MorePage({
    super.key,
    required this.service,
    required this.platformActions,
    required this.destinations,
    required this.onSignOut,
    required this.openFeature,
    this.accountName,
    this.accountId,
    this.route,
  });

  final MirrorService service;
  final PlatformActions platformActions;
  final List<WorkspaceDestination> destinations;
  final Future<void> Function() onSignOut;
  final ValueChanged<String> openFeature;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  late Set<String> _pinnedIds;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  ServiceArea? _area;
  bool _editingShortcuts = false;

  @override
  void initState() {
    super.initState();
    _pinnedIds = _defaultPinnedIds();
  }

  @override
  void didUpdateWidget(covariant MorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.service != widget.service ||
        oldWidget.destinations != widget.destinations) {
      _pinnedIds = _defaultPinnedIds();
      _area = null;
      _editingShortcuts = false;
      _searchQuery = '';
      _searchController.clear();
    }
  }

  Set<String> _defaultPinnedIds() => WorkspaceShortcutPreferences.defaultIds
      .where(
        (id) => widget.destinations.any(
          (destination) =>
              destination.id == id && ServiceDirectory.includes(destination),
        ),
      )
      .toSet();

  void _updatePinnedIds(Set<String> ids) {
    if (_pinnedIds.length == ids.length && _pinnedIds.containsAll(ids)) return;
    setState(() => _pinnedIds = Set.of(ids));
  }

  WorkspaceContext _workspaceContext(BuildContext context) =>
      buildDirectoryContext(
        service: widget.service,
        platformActions: widget.platformActions,
        destinations: widget.destinations,
        onSignOut: widget.onSignOut,
        accountName: widget.accountName,
        accountId: widget.accountId,
        route: widget.route,
        openDestination: widget.openFeature,
      );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final browsing = _searchQuery.trim().isEmpty;
    final showOverview = browsing && _area == null;
    final showDirectory = browsing && (_area != null || !_editingShortcuts);
    final areas = widget.destinations
        .where(ServiceDirectory.includes)
        .map(serviceArea)
        .toSet();
    final choices = [
      for (final destination in widget.destinations)
        if (ServiceDirectory.includes(destination) ||
            destination.id == 'settings')
          WorkspaceShortcut(
            id: destination.id,
            title: destination.title,
            icon: destination.icon,
          ),
    ];
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: CustomScrollView(
        key: const Key('more-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          ApplePageHeader(
            largeTitle: const Text('更多'),
            section: '工作台',
            subtitle: '全部功能与服务入口',
            icon: CupertinoIcons.ellipsis_circle_fill,
            border: null,
          ),
          SliverToBoxAdapter(
            child: ServiceSearchContent(
              workspace: _workspaceContext(context),
              destinations: widget.destinations,
              controller: _searchController,
              query: _searchQuery,
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          if (browsing && areas.length > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: GinkgoSpacing.edgeInsetsPage,
                child: FilterChoices<ServiceArea?>(
                  values: [null, ...ServiceArea.values.where(areas.contains)],
                  label: (area) => area?.shortLabel ?? '全部',
                  selected: _area,
                  itemKey: (area) =>
                      ValueKey('service-area-${area?.name ?? "all"}'),
                  onChanged: (area) {
                    FocusScope.of(context).unfocus();
                    setState(() => _area = area);
                  },
                ),
              ),
            ),
          if (showOverview)
            SliverToBoxAdapter(
              child: MoreControlHub(
                demo: widget.service.isDemo,
                accountName: widget.accountName,
                accountId: widget.accountId,
                onOpenSettings: () => widget.openFeature('settings'),
                onOpenDiagnostics: () =>
                    widget.openFeature('network-diagnostics'),
              ),
            ),
          // Preserve draft and memory-only pins while searching or changing categories.
          SliverToBoxAdapter(
            key: const Key('more-shortcuts-slot'),
            child: Visibility(
              visible: showOverview,
              maintainState: true,
              child: WorkspaceShortcuts(
                key: ValueKey((widget.service, widget.destinations)),
                accountId: widget.accountId,
                demo: widget.service.isDemo,
                choices: choices,
                onOpen: widget.openFeature,
                onSelectedIdsChanged: _updatePinnedIds,
                onEditingChanged: (editing) =>
                    setState(() => _editingShortcuts = editing),
              ),
            ),
          ),
          if (showDirectory)
            SliverToBoxAdapter(
              child: ServiceDirectory(
                area: _area,
                service: widget.service,
                platformActions: widget.platformActions,
                destinations: widget.destinations,
                excludedDestinationIds: showOverview ? _pinnedIds : const {},
                onSignOut: widget.onSignOut,
                openFeature: widget.openFeature,
                accountName: widget.accountName,
                accountId: widget.accountId,
                route: widget.route,
              ),
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: GinkgoSpacing.bottomScrollClearance),
          ),
        ],
      ),
    );
  }
}
