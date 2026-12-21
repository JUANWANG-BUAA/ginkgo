import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/application/student_service_links.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/school_links.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

import 'network_account_visuals.dart';

class NetworkAccountPage extends StatefulWidget {
  const NetworkAccountPage({
    super.key,
    this.gateway,
    this.officialLinks,
    this.onOpenBhpan,
  });

  final NetworkAccountGateway? gateway;
  final StudentServiceLinksGateway? officialLinks;
  final VoidCallback? onOpenBhpan;

  @override
  State<NetworkAccountPage> createState() => _NetworkAccountPageState();
}

class _NetworkAccountPageState extends State<NetworkAccountPage> {
  NetworkAccountReport? _data;
  FailureCode? _failure;
  bool _busy = false;
  bool _showBalance = true;
  bool _prefLoaded = false;
  int _selectedProduct = 0;
  int _generation = 0;

  void _resetForGateway() {
    _generation++;
    final gateway = widget.gateway;
    _data = gateway == null
        ? null
        : SessionMemoryCache.shared.readNetworkAccount(gateway);
    _failure = null;
    _busy = false;
    _selectedProduct = 0;
  }

  @override
  void initState() {
    super.initState();
    _resetForGateway();
    if (widget.gateway != null && _data == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _data == null && !_busy) unawaited(_read());
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefLoaded) {
      _prefLoaded = true;
      _showBalance = AppPreferencesScope.of(context).revealSensitiveAmounts;
    }
  }

  @override
  void didUpdateWidget(NetworkAccountPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.gateway, widget.gateway)) {
      _resetForGateway();
      if (widget.gateway != null && _data == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _data == null && !_busy) unawaited(_read());
        });
      }
    }
  }

  Future<void> _read() async {
    final gateway = widget.gateway;
    if (_busy || gateway == null) return;
    final cacheGeneration = SessionMemoryCache.shared.generation;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _failure = null;
    });
    NetworkAccountRead result;
    try {
      result = await gateway.loadNetworkAccount();
    } catch (_) {
      result = const NetworkAccountRead(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      if (cacheGeneration != SessionMemoryCache.shared.generation) return;
      _failure = result.failure;
      if (result.failure == null && result.data != null) {
        _data = result.data;
        SessionMemoryCache.shared.writeNetworkAccount(gateway, result.data!);
        _selectedProduct = 0;
      } else if (result.failure == null) {
        _failure = FailureCode.changedResponse;
      }
    });
  }

  String get _netFeeAmount => formatCnyCompact(_data?.netFeeMinor);

  Future<void> _openGuide() async {
    final url = widget.officialLinks?.studentServiceUrl(
      'official-network-guide',
    );
    if (url == null || url.isEmpty) return;
    var opened = false;
    try {
      opened = await openSchoolLink(context, url);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) await showSchoolLinkError(context);
  }

  void _toggleVisibility() {
    HapticFeedback.selectionClick();
    final next = !_showBalance;
    setState(() => _showBalance = next);
    unawaited(AppPreferencesScope.read(context).setRevealSensitiveAmounts(next));
  }

  Widget? _buildTrailing(bool desktop) {
    if (widget.gateway == null) return null;
    return SensitiveBalanceToolbar(
      desktop: desktop,
      busy: _busy,
      refreshKey: const Key('network-account-read'),
      refreshLabel: '查询网费与流量',
      onRefresh: _read,
      showToggle: _data != null,
      revealed: _showBalance,
      toggleKey: const Key('network-account-toggle'),
      hideLabel: '隐藏网费余额',
      showLabel: '显示网费余额',
      onToggleVisibility: _toggleVisibility,
    );
  }

  List<Widget> _buildChildren(
    BuildContext context,
    NetworkAccountReport? data,
    FailureCode? failure,
  ) {
    final guideUrl = widget.officialLinks?.studentServiceUrl(
      'official-network-guide',
    );
    final labelColor = CupertinoColors.label.resolveFrom(context);

    return [
      if (widget.gateway == null)
        const AppleSection(
          children: [
            AppleEmptyState(
              title: '暂不支持查询',
              description: '当前服务未提供网费与流量查询能力。',
              icon: CupertinoIcons.wifi,
            ),
          ],
        )
      else if (data == null && _busy)
        const AppleSection(
          children: [
            SectionFeedback(
              key: Key('network-account-feedback'),
              loading: true,
              label: '正在读取网费与流量',
              hasData: false,
            ),
          ],
        )
      else if (data == null && failure != null)
        AppleSection(
          children: [
            SectionFeedback(
              key: const Key('network-account-feedback'),
              loading: false,
              label: '网费与流量',
              hasData: false,
              error: failureMessage(failure),
              onRetry: _read,
            ),
          ],
        )
      else if (data == null)
        AppleSection(
          children: [
            AppleEmptyState(
              key: const Key('network-account-unqueried'),
              title: '查询后在此显示',
              description: '点击下方按钮读取网费与流量。',
              icon: CupertinoIcons.wifi,
              action: '读取账户与流量',
              onAction: _read,
            ),
          ],
        )
      else ...[
        DataFreshnessHeader(text: '更新于 ${schoolClockLabel(data.fetchedAt)}'),
        if (failure != null)
          InlineStatusBanner(
            key: const Key('network-account-feedback'),
            message: '${failureMessage(failure)}，正在展示上次记录。',
            onRetry: _busy ? null : _read,
          ),
        NetworkAccountTrafficCard(
          busy: _busy,
          data: data,
          selectedProduct: _selectedProduct,
          onSelectProduct: (idx) => setState(() => _selectedProduct = idx),
          showBalance: _showBalance,
          onRetry: _read,
        ),
        AppleSection(
          header: Row(
            children: [
              const Expanded(child: Text('账户余额')),
              if (!_showBalance)
                const SoftStatusTag(
                  label: '金额已隐藏',
                  icon: CupertinoIcons.lock_fill,
                ),
            ],
          ),
          footer: !_showBalance
              ? const Text('仅隐藏网费与折算流量，免费配额仍显示')
              : null,
          children: [
            if (data.netFeeMinor == null &&
                (data.portalFailure ?? data.netFeeFailure) != null)
              SectionFeedback(
                key: const Key('network-portal-feedback'),
                loading: false,
                label: '网费余额',
                hasData: false,
                error: failureMessage(
                  (data.portalFailure ?? data.netFeeFailure)!,
                ),
                onRetry: _read,
              )
            else if (data.netFeeMinor != null)
              Semantics(
                container: true,
                excludeSemantics: true,
                label: _showBalance
                    ? '当前网费余额 $_netFeeAmount'
                    : '当前网费余额已遮挡',
                child: Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '网费余额',
                          style: GinkgoTypography.callout.copyWith(
                            color: labelColor,
                          ),
                        ),
                      ),
                      Text(
                        formatCnyCompact(
                          data.netFeeMinor,
                          visible: _showBalance,
                        ),
                        key: const Key('network-fee-balance'),
                        style: GinkgoTypography.title2.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: GinkgoTypography.tabularDigits,
                          color: labelColor,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              const AppleEmptyState(
                title: '暂未返回网费余额',
                description: '学校接口未提供网费信息。',
                icon: CupertinoIcons.creditcard,
              ),
          ],
        ),
        if (data.trafficProducts.length > 1)
          AppleSection(
            header: const Text('全部流量产品'),
            children: [
              for (var i = 0; i < data.trafficProducts.length; i++)
                AppleListTile(
                  key: ValueKey('traffic-product-$i'),
                  title: Text(
                    data.trafficProducts[i].productName ?? '网络产品 ${i + 1}',
                  ),
                  subtitle: Text(
                    '已用 ${formatTrafficDisplay(data.trafficProducts[i].usedText)} · '
                    '免费剩余 ${formatTrafficDisplay(data.trafficProducts[i].freeRemainingText)}',
                  ),
                  trailing: i == _selectedProduct
                      ? Icon(
                          CupertinoIcons.checkmark_alt,
                          color: GinkgoColors.accent.resolveFrom(context),
                        )
                      : null,
                  onTap: () => setState(() => _selectedProduct = i),
                ),
            ],
          ),
      ],
      if (guideUrl != null || widget.onOpenBhpan != null)
        AppleSection(
          children: [
            if (widget.onOpenBhpan != null)
              AppleListTile(
                key: const Key('network-account-open-bhpan'),
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.cloud,
                  size: 34,
                  iconSize: 18,
                  color: GinkgoColors.resourceBlue,
                ),
                leadingSize: 34,
                title: const Text('打开北航云盘'),
                subtitle: const Text('浏览个人与共享文档库、搜索文件与打开分享'),
                trailing: const CupertinoListTileChevron(),
                onTap: widget.onOpenBhpan,
              ),
            if (guideUrl != null)
              AppleListTile(
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.globe,
                  size: 34,
                  iconSize: 18,
                  color: GinkgoColors.accent,
                ),
                leadingSize: 34,
                title: const Text('网络服务指南'),
                trailing: const CupertinoListTileChevron(),
                onTap: _openGuide,
              ),
          ],
        ),
      const SizedBox(height: GinkgoSpacing.xxl),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final failure = _failure;
    return AdaptiveGroupedPageScaffold(
      title: '网络账户',
      section: '校园',
      subtitle: '网费余额与校园网流量明细',
      icon: CupertinoIcons.wifi,
      trailingBuilder: _buildTrailing,
      onRefresh: widget.gateway == null ? null : _read,
      children: _buildChildren(context, data, failure),
    );
  }
}
