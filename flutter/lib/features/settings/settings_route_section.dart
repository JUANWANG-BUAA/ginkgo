import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/auth_challenge.dart';
import 'package:ginkgo_mirror/application/contracts.dart' show RouteChoice;
import 'package:ginkgo_mirror/application/mirror_service.dart'
    show VerifiedRouteGateway;
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/verified_route_label.dart';

/// Displays verified school route status, WebVPN challenge entry, route
/// preference selector, and one-tap re-authentication when a route switch
/// requires fresh verification.
class SettingsRouteSection extends StatelessWidget {
  const SettingsRouteSection({
    super.key,
    required this.route,
    required this.routeRevision,
    required this.busy,
    required this.changingRoute,
    required this.routeNotice,
    required this.pendingReauthRoute,
    required this.accountId,
    required this.verifiedRoute,
    required this.gatewayVerification,
    required this.onChangeRoute,
    required this.onOpenGatewayChallenge,
  });

  final RouteChoice route;
  final int routeRevision;
  final bool busy;
  final bool changingRoute;
  final String? routeNotice;
  final RouteChoice? pendingReauthRoute;
  final String? accountId;
  final VerifiedRouteGateway? verifiedRoute;
  final GatewayVerificationGateway? gatewayVerification;
  final ValueChanged<RouteChoice> onChangeRoute;
  final ValueChanged<GatewayVerificationGateway> onOpenGatewayChallenge;

  static String routeLabel(RouteChoice route) => switch (route) {
    RouteChoice.automatic => '自动（直连优先，必要时 WebVPN）',
    RouteChoice.direct => '仅直连',
    RouteChoice.webVpn => '仅 WebVPN',
  };

  static String shortRouteLabel(RouteChoice route) => switch (route) {
    RouteChoice.automatic => '自动路线',
    RouteChoice.direct => '仅直连',
    RouteChoice.webVpn => '仅 WebVPN',
  };

  @override
  Widget build(BuildContext context) {
    final reauth = SessionReauthScope.of(context);
    return AppleSection(
      header: const Text('网络路线'),
      children: [
        if (verifiedRoute case final gateway?)
          AppleListTile(
            title: const Text('学校会话路线'),
            subtitle: VerifiedRouteLabel(
              gateway: gateway,
              revision: routeRevision,
            ),
          ),
        if (gatewayVerification case final gateway?)
          AppleListTile(
            title: const Text('WebVPN 验证'),
            subtitle: const Text('查看并完成学校网关的验证码'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => onOpenGatewayChallenge(gateway),
          ),
        ApplePickerTile<RouteChoice>(
          title: '路线',
          value: route,
          values: RouteChoice.values,
          label: routeLabel,
          enabled: !busy && verifiedRoute != null,
          onSelected: onChangeRoute,
        ),
        if (changingRoute || routeNotice != null)
          AppleListTile(
            leading: changingRoute
                ? const GinkgoActivity(size: 16)
                : const Icon(CupertinoIcons.info_circle, size: 20),
            title: Semantics(
              liveRegion: true,
              child: Text(
                changingRoute ? '正在验证目标路线，当前登录会保留…' : routeNotice!,
              ),
            ),
          ),
        if (!changingRoute && pendingReauthRoute != null && reauth != null)
          AppleListTile(
            key: const Key('settings-switch-route-reauth'),
            leading: Icon(
              CupertinoIcons.arrow_right_arrow_left_circle_fill,
              color: CupertinoTheme.of(context).primaryColor,
            ),
            title: Text(
              '切至「${shortRouteLabel(pendingReauthRoute!)}」并重新验证',
              style: TextStyle(
                color: CupertinoTheme.of(context).primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: const CupertinoListTileChevron(),
            onTap: () {
              final target = pendingReauthRoute;
              if (target == null) return;
              SessionReauthScope.read(context)?.call(
                targetRoute: target,
                accountHint: accountId,
                reason:
                    '已切至${shortRouteLabel(target)}，已保留记住的账号密码，轻点登录即可完成切换。',
              );
            },
          ),
      ],
    );
  }
}
