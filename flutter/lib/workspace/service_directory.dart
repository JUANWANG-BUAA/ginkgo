import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/workspace/workspace_types.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';

/// Builds the context every feature row is opened with. The rows never
/// construct a page by hand: they go through the catalog so a feature keeps
/// one factory, one title and one icon everywhere.
WorkspaceContext buildDirectoryContext({
  required MirrorService service,
  required PlatformActions platformActions,
  required List<WorkspaceDestination> destinations,
  required Future<void> Function() onSignOut,
  String? accountName,
  String? accountId,
  RouteChoice? route,
  required void Function(String id) openDestination,
}) => WorkspaceContext(
  service: service,
  platformActions: platformActions,
  mobile: true,
  accountName: accountName,
  accountId: accountId,
  route: route,
  onSignOut: onSignOut,
  openFeature: openDestination,
  openSettings: () => openDestination('settings'),
);

/// The grouped feature list of the "更多" surface.
///
/// The tab bar owns the five primary destinations. The caller may promote
/// pinned destinations above this list; those IDs are omitted here so they
/// retain exactly one navigable row on the surface. Grouping is shared with local search.
class ServiceDirectory extends StatelessWidget {
  const ServiceDirectory({
    super.key,
    required this.service,
    required this.platformActions,
    required this.destinations,
    required this.onSignOut,
    this.openFeature,
    this.excludedDestinationIds = const {},
    this.area,
    this.accountName,
    this.accountId,
    this.route,
  });

  final MirrorService service;
  final PlatformActions platformActions;
  final List<WorkspaceDestination> destinations;
  final Future<void> Function() onSignOut;
  final ValueChanged<String>? openFeature;
  final Set<String> excludedDestinationIds;
  final ServiceArea? area;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;

  static bool includes(WorkspaceDestination destination) =>
      destination.mobileTab == null &&
      destination.section != null &&
      destination.sidebar;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(CupertinoPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final groups = <ServiceArea, List<WorkspaceDestination>>{};
    for (final destination in destinations) {
      if (!includes(destination) ||
          excludedDestinationIds.contains(destination.id)) {
        continue;
      }
      final group = serviceArea(destination);
      if (area == null || area == group) {
        (groups[group] ??= []).add(destination);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in ServiceArea.values)
          if (groups[group] case final entries?)
            AppleSection(
              header: Text(group.label),
              compactHeader: area != null,
              animateSize: false,
              children: [
                for (final entry in entries) _destination(context, entry),
              ],
            ),
        const SizedBox(height: GinkgoSpacing.xxl),
      ],
    );
  }

  WorkspaceContext _featureContext(BuildContext context) =>
      buildDirectoryContext(
        service: service,
        platformActions: platformActions,
        destinations: destinations,
        onSignOut: onSignOut,
        accountName: accountName,
        accountId: accountId,
        route: route,
        openDestination: (id) => _openDestination(context, id),
      );

  WorkspaceDestination? _destinationById(String id) {
    for (final destination in destinations) {
      if (destination.id == id) return destination;
    }
    return null;
  }

  void _openDestination(BuildContext context, String id) {
    final handler = openFeature;
    if (handler != null) {
      handler(id);
      return;
    }
    final destination = _destinationById(id);
    if (destination != null) {
      _push(context, destination.build(_featureContext(context)));
    }
  }

  /// Reuse the catalog metadata and factories, including the injected
  /// account context. A row never builds a second, parallel page.
  Widget _destination(BuildContext context, WorkspaceDestination destination) {
    final id = destination.id;
    final badge = id == 'checkin' || id == 'tasks'
        ? ReminderScope.of(context)?.unread(id) ?? 0
        : 0;
    final tint = switch (id) {
      'grades' ||
      'cgyy' ||
      'finance-incomes' ||
      'campus-activities' => GinkgoColors.resourcePurple,
      'academic' ||
      'tasks' ||
      'campus-card' ||
      'notices' => GinkgoColors.accent,
      'teaching-evaluation' ||
      'bykc' ||
      'classroom' ||
      'library-loans' ||
      'network-account' ||
      'exercise' ||
      'shuttle' => GinkgoColors.resourceTeal,
      _ => GinkgoColors.resourceBlue,
    };
    return AppleListTile(
      key: ValueKey('directory-$id'),
      leading: GinkgoIconTile(
        icon: destination.icon,
        size: 34,
        iconSize: 18,
        color: tint,
      ),
      leadingSize: 34,
      title: Text(destination.title),
      trailing: badge > 0
          ? Text(
              '$badge',
              style: TextStyle(
                fontSize: GinkgoTypography.callout.fontSize,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            )
          : Icon(
              CupertinoIcons.chevron_right,
              size: GinkgoIconTokens.chevron,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
      onTap: () => _openDestination(context, id),
    );
  }
}
