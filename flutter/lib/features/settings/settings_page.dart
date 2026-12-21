import 'gateway_challenge_page.dart';
import 'settings_route_section.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/features/settings/maintenance_pages.dart';
import 'package:ginkgo_mirror/features/settings/network_diagnostics_page.dart';
import 'package:ginkgo_mirror/shared/query_cache_scope.dart';
import 'package:ginkgo_mirror/application/query_snapshots.dart';
import 'package:ginkgo_mirror/application/service_capabilities.dart';
import 'package:ginkgo_mirror/application/service_health.dart';
import 'package:ginkgo_mirror/application/session_reauth.dart';
import 'package:ginkgo_mirror/features/learning/learning_snapshots_page.dart';
import 'package:ginkgo_mirror/features/settings/preferences_pages.dart';
import 'package:ginkgo_mirror/application/contracts.dart'
    show FailureCode, RouteChoice;

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.service,
    required this.onSignOut,
    this.capabilities,
    this.accountName,
    this.accountId,
    this.route,
    required this.maintenance,
  });
  final MirrorService service;
  final ServiceCapabilities? capabilities;

  /// The self-check and update capability. It is absent when the app was
  /// started without the platform binding, and the entries that need it are
  /// then hidden instead of failing.
  final MaintenanceService? maintenance;
  final Future<void> Function() onSignOut;
  final String? accountName;
  final String? accountId;
  final RouteChoice? route;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool clearingCache = false;
  bool signingOut = false;
  String? notice;
  bool changingRoute = false;
  String? routeNotice;
  RouteChoice? _pendingReauthRoute;
  String versionLabel = '读取中…';
  int routeRevision = 0;
  int _serviceEpoch = 0;
  int _versionEpoch = 0;

  bool get busy => clearingCache || signingOut || changingRoute;

  late ServiceCapabilities capabilities =
      widget.capabilities ?? ServiceCapabilities.resolve(widget.service);
  LearningSnapshotGateway? get snapshotGateway =>
      capabilities.learningSnapshots;

  void _loadVersion() {
    final epoch = ++_versionEpoch;
    widget.maintenance
        ?.version()
        .then((value) {
          if (mounted && epoch == _versionEpoch) {
            setState(() => versionLabel = value.label);
          }
        })
        .catchError((Object _) {
          if (mounted && epoch == _versionEpoch) {
            setState(() => versionLabel = '暂时无法读取');
          }
        });
  }

  @override
  void didUpdateWidget(SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.capabilities != widget.capabilities) {
      _serviceEpoch++;
      capabilities =
          widget.capabilities ?? ServiceCapabilities.resolve(widget.service);
      notice = null;
      routeNotice = null;
      _pendingReauthRoute = null;
      changingRoute = false;
      clearingCache = false;
      signingOut = false;
    }
    if (oldWidget.maintenance != widget.maintenance) {
      versionLabel = '读取中…';
      _loadVersion();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  void _open(Widget page) {
    Navigator.of(context).push(CupertinoPageRoute<void>(builder: (_) => page));
  }

  RouteChoice _routeFrom(AppPreferences preferences) =>
      switch (preferences.routeMode) {
        'direct' => RouteChoice.direct,
        'webVpn' => RouteChoice.webVpn,
        'automatic' => RouteChoice.automatic,
        _ => widget.route ?? RouteChoice.automatic,
      };

  RouteChoice get _route => _routeFrom(AppPreferencesScope.of(context));

  Future<bool> _confirm(
    String title,
    String message, {
    bool destructive = true,
  }) async {
    final value = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: destructive,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('继续'),
          ),
        ],
      ),
    );
    return value ?? false;
  }

  Future<void> _changeRoute(RouteChoice route) async {
    final preferences = AppPreferencesScope.read(context);
    if (busy || route == _routeFrom(preferences)) return;
    final gateway = capabilities.verifiedRoute;
    if (gateway == null) return;
    final epoch = _serviceEpoch;
    final service = widget.service;
    setState(() {
      changingRoute = true;
      routeNotice = null;
      _pendingReauthRoute = null;
    });
    try {
      final failure = await gateway.switchVerifiedRoute(route);
      if (!mounted || epoch != _serviceEpoch || widget.service != service) {
        return;
      }
      if (failure != null) {
        final needsReauth =
            failure == FailureCode.moduleAuthRequired ||
            failure == FailureCode.sessionExpired ||
            failure == FailureCode.captchaRequired;
        setState(() {
          _pendingReauthRoute = needsReauth ? route : null;
          routeNotice = switch (failure) {
            FailureCode.moduleAuthRequired => '目标路线尚未验证，已保留当前路线和登录。',
            _ => failureMessage(failure),
          };
        });
        return;
      }
      await preferences.setRouteMode(route.name);
      if (!mounted || epoch != _serviceEpoch || widget.service != service) {
        return;
      }
      setState(() {
        routeRevision++;
        _pendingReauthRoute = null;
        routeNotice = preferences.writeError ?? '网络路线已更新';
      });
    } catch (_) {
      if (!mounted || epoch != _serviceEpoch || widget.service != service) {
        return;
      }
      setState(() {
        routeNotice = failureMessage(null);
      });
    } finally {
      if (mounted && epoch == _serviceEpoch && widget.service == service) {
        setState(() => changingRoute = false);
      }
    }
  }

  Future<void> _clearCache() async {
    if (clearingCache || signingOut) return;
    final epoch = _serviceEpoch;
    final service = widget.service;
    if (!await _confirm(
      '清除本机查询快照？',
      '清除查询快照与已打开页面的旧结果，然后返回工作台重新读取。账号和本地待办会保留。',
    )) {
      return;
    }
    if (!mounted || epoch != _serviceEpoch || widget.service != service) return;
    setState(() => clearingCache = true);
    try {
      final cleared = await service.clearCache();
      if (!mounted || epoch != _serviceEpoch || widget.service != service) {
        return;
      }
      setState(() {
        clearingCache = false;
        notice = cleared ? '已清除本机查询快照' : failureMessage(null);
      });
      if (cleared) QueryCacheScope.invalidate(context);
    } catch (_) {
      if (!mounted || epoch != _serviceEpoch || widget.service != service) {
        return;
      }
      setState(() {
        clearingCache = false;
        notice = failureMessage(null);
      });
    }
  }

  Future<void> _signOut() async {
    if (signingOut) return;
    final epoch = _serviceEpoch;
    final confirmed = widget.service.isDemo
        ? await _confirm(
            '返回登录页？',
            '将退出离线演示，不会影响已保存的账号密码。',
            destructive: false,
          )
        : await _confirm('退出登录？', '退出后会清除本机会话和已保存的密码。');
    if (!confirmed) return;
    if (!mounted || epoch != _serviceEpoch) return;
    setState(() => signingOut = true);
    try {
      await widget.onSignOut();
    } catch (_) {
      if (mounted && epoch == _serviceEpoch) {
        setState(() => notice = '退出未完成，请重试');
      }
    } finally {
      if (mounted && epoch == _serviceEpoch) setState(() => signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    child: SafeArea(
      child: CustomScrollView(
        key: const Key("settings-scroll"),
        slivers: [
          const ApplePageHeader(
            largeTitle: Text('设置'),
            border: null,
            section: 'Ginkgo',
            subtitle: '管理账号、显示偏好与系统设置',
            icon: CupertinoIcons.gear_alt,
          ),
          SliverList.list(
            children: [
              AppleSection(
                header: const Text('账号'),
                children: [
                  AppleListTile(
                    leading: const GinkgoIconTile(
                      icon: CupertinoIcons.person_fill,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: AppleDesign.accent,
                    ),
                    title: Text(
                      widget.service.isDemo
                          ? '离线演示'
                          : widget.accountName ?? '当前账号',
                    ),
                    subtitle: Text(
                      widget.service.isDemo
                          ? '演示数据不会连接学校账号'
                          : widget.accountId ?? '学校统一身份认证',
                    ),
                  ),
                  if (!widget.service.isDemo &&
                      SessionReauthScope.of(context) != null)
                    AppleListTile(
                      key: const Key('settings-reauthenticate'),
                      title: const Text('重新登录（保留已记住密码）'),
                      subtitle: const Text('会话过期或需要验证码时使用，不删除已保存密码'),
                      trailing: const CupertinoListTileChevron(),
                      onTap: signingOut
                          ? null
                          : () => SessionReauthScope.read(context)?.call(
                              reason: '请核对已保存的账号密码并重新登录。',
                              accountHint: widget.accountId,
                            ),
                    ),
                  AppleListTile(
                    key: const Key('settings-sign-out'),
                    title: Text(
                      widget.service.isDemo ? '返回登录' : '退出登录',
                      style: TextStyle(
                        color:
                            (widget.service.isDemo
                                    ? GinkgoColors.accent
                                    : CupertinoColors.systemRed)
                                .resolveFrom(context),
                      ),
                    ),
                    trailing: signingOut
                        ? const GinkgoActivity(size: 16)
                        : null,
                    onTap: signingOut ? null : _signOut,
                  ),
                ],
              ),
              AppleSection(
                header: const Text('偏好与系统'),
                children: [
                  AppleListTile(
                    leading: const GinkgoIconTile(
                      icon: CupertinoIcons.paintbrush,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: AppleDesign.resourcePurple,
                    ),
                    title: const Text('显示与阅读'),
                    subtitle: Text(
                      AppPreferencesScope.of(context).appearance.label,
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _open(const AppearancePage()),
                  ),
                  AppleListTile(
                    leading: const GinkgoIconTile(
                      icon: CupertinoIcons.bell,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: AppleDesign.resourceBlue,
                    ),
                    title: const Text('通知与后台'),
                    subtitle: Text(
                      defaultTargetPlatform == TargetPlatform.android
                          ? '通知权限、系统启动与电池管理'
                          : '通知偏好与系统设置',
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _open(const SystemPreferencesPage()),
                  ),
                  AppleListTile(
                    leading: const GinkgoIconTile(
                      icon: CupertinoIcons.lock_shield,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: AppleDesign.accent,
                    ),
                    title: const Text('账号与隐私'),
                    subtitle: const Text('自动登录、本机数据与请求去向'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _open(const PrivacyPage()),
                  ),
                ],
              ),
              SettingsRouteSection(
                route: _route,
                routeRevision: routeRevision,
                busy: busy,
                changingRoute: changingRoute,
                routeNotice: routeNotice,
                pendingReauthRoute: _pendingReauthRoute,
                accountId: widget.accountId,
                verifiedRoute: capabilities.verifiedRoute,
                gatewayVerification: capabilities.gatewayVerification,
                onChangeRoute: _changeRoute,
                onOpenGatewayChallenge: (gateway) =>
                    _open(GatewayChallengePage(gateway: gateway)),
              ),
              AppleSection(
                header: const Text('数据与存储'),
                children: [
                  if (!kReleaseMode && snapshotGateway != null)
                    AppleListTile(
                      leading: const GinkgoIconTile(
                        icon: CupertinoIcons.lock_shield,
                        size: GinkgoIconTokens.md,
                        iconSize: GinkgoIconTokens.glyphMd,
                        color: AppleDesign.resourceTeal,
                      ),
                      trailing: const CupertinoListTileChevron(),
                      title: const Text('加密学习快照'),
                      subtitle: const Text('默认关闭 · 仅限 Android 本机保存'),
                      onTap: () => _open(
                        LearningSnapshotsPage(gateway: snapshotGateway!),
                      ),
                    ),
                  AppleListTile(
                    leading: const GinkgoIconTile(
                      icon: CupertinoIcons.trash,
                      size: GinkgoIconTokens.md,
                      iconSize: GinkgoIconTokens.glyphMd,
                      color: CupertinoColors.systemOrange,
                    ),
                    trailing: clearingCache
                        ? const GinkgoActivity(size: 16)
                        : const CupertinoListTileChevron(),
                    title: const Text('清除查询快照'),
                    subtitle: const Text('清除已读取的学校数据，不影响个人待办'),
                    onTap: clearingCache || signingOut ? null : _clearCache,
                  ),
                ],
              ),
              if (notice != null)
                Semantics(
                  liveRegion: true,
                  child: AppleSection(
                    children: [
                      AppleListTile(
                        leading: Icon(
                          CupertinoIcons.info_circle,
                          color: CupertinoTheme.of(context).primaryColor,
                          size: GinkgoIconTokens.glyphLg,
                        ),
                        title: Text(notice!),
                      ),
                    ],
                  ),
                ),
              AppleSection(
                header: const Text('支持与更新'),
                children: [
                  if (widget.maintenance != null)
                    AppleListTile(
                      leading: const GinkgoIconTile(
                        icon: CupertinoIcons.checkmark_shield,
                        size: GinkgoIconTokens.md,
                        iconSize: GinkgoIconTokens.glyphMd,
                        color: AppleDesign.accent,
                      ),
                      title: const Text('运行自检'),
                      subtitle: const Text('组件、存储与公开服务连通性'),
                      trailing: const CupertinoListTileChevron(),
                      onTap: busy
                          ? null
                          : () => _open(
                              DiagnosticsPage(
                                service: widget.maintenance!,
                                mirror: widget.service,
                              ),
                            ),
                    ),
                  ListenableBuilder(
                    listenable: ServiceHealthTracker.shared,
                    builder: (context, _) {
                      final tracker = ServiceHealthTracker.shared;
                      final summary = tracker.observedCount == 0
                          ? '实时查看各业务接口可用性、缓存与响应耗时'
                          : '已观测 ${tracker.healthyCount} 项可用'
                                '${tracker.degradedCount > 0 ? ' · ${tracker.degradedCount} 项异常' : ''}';
                      return AppleListTile(
                        leading: const GinkgoIconTile(
                          icon: CupertinoIcons.timer,
                          size: GinkgoIconTokens.md,
                          iconSize: GinkgoIconTokens.glyphMd,
                          color: AppleDesign.resourceBlue,
                        ),
                        title: const Text('学校接口耗时'),
                        subtitle: Text(summary),
                        trailing: const CupertinoListTileChevron(),
                        onTap: signingOut
                            ? null
                            : () => _open(
                                NetworkDiagnosticsPage(service: widget.service),
                              ),
                      );
                    },
                  ),
                  if (widget.maintenance != null)
                    AppleListTile(
                      leading: const GinkgoIconTile(
                        icon: CupertinoIcons.arrow_down_circle,
                        size: GinkgoIconTokens.md,
                        iconSize: GinkgoIconTokens.glyphMd,
                        color: AppleDesign.accent,
                      ),
                      title: const Text('软件更新'),
                      subtitle: const Text('检查 Android 发布与更新说明'),
                      trailing: const CupertinoListTileChevron(),
                      onTap: busy
                          ? null
                          : () => _open(
                              SoftwareUpdatePage(service: widget.maintenance!),
                            ),
                    ),
                ],
              ),
              AppleSection(
                header: const Text('关于 Ginkgo'),
                footer: const Text('北航校园工作台 · 校园日常，从容有序'),
                children: [
                  AppleListTile(
                    title: const Text('版本'),
                    subtitle: Text(versionLabel),
                  ),
                  AppleListTile(
                    title: const Text('关于与致谢'),
                    subtitle: const Text('UBAA、开源项目与分享 Ginkgo'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _open(const AboutPage()),
                  ),
                ],
              ),
              const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
            ],
          ),
        ],
      ),
    ),
  );
}
