import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/campus_card.dart';
import 'package:ginkgo_mirror/application/contracts.dart'
    show CampusCardBalanceResponse, FailureCode;
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

import 'campus_pass_card.dart';

class CampusCardPage extends StatefulWidget {
  const CampusCardPage({super.key, this.gateway});
  final CampusCardGateway? gateway;

  @override
  State<CampusCardPage> createState() => _CampusCardPageState();
}

class _CampusCardPageState extends State<CampusCardPage> {
  CampusCardBalanceResponse? _data;
  FailureCode? _failure;
  bool _busy = false;
  bool _showBalance = true;
  bool _prefLoaded = false;
  int _generation = 0;

  void _resetForGateway() {
    _generation++;
    final gateway = widget.gateway;
    _data = gateway == null
        ? null
        : SessionMemoryCache.shared.readCampusCard(gateway);
    _failure = null;
    _busy = false;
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
  void didUpdateWidget(CampusCardPage oldWidget) {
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
    CampusCardBalanceResponse result;
    try {
      result = await gateway.campusCardBalance();
    } catch (_) {
      result = const CampusCardBalanceResponse(
        failure: FailureCode.serviceUnavailable,
      );
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      if (cacheGeneration != SessionMemoryCache.shared.generation) return;
      _failure = result.failure;
      if (result.failure == null && result.balanceMinor != null) {
        _data = result;
        SessionMemoryCache.shared.writeCampusCard(gateway, result);
      } else if (result.failure == null) {
        _failure = FailureCode.changedResponse;
      }
    });
  }

  String get _amount => formatCnyCompact(_data?.balanceMinor, empty: '');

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
      refreshKey: const Key('campus-card-read'),
      refreshLabel: '查询余额',
      onRefresh: _read,
      showToggle: _data != null,
      revealed: _showBalance,
      toggleKey: const Key('campus-card-toggle'),
      hideLabel: '隐藏校园卡余额',
      showLabel: '显示校园卡余额',
      onToggleVisibility: _toggleVisibility,
    );
  }

  List<Widget> _buildBody(
    CampusCardBalanceResponse? data,
    FailureCode? failure,
  ) {
    if (widget.gateway == null) {
      return const [
        AppleSection(
          children: [
            AppleEmptyState(
              title: '暂不支持查询',
              description: '当前模式未提供校园卡余额查询。',
              icon: CupertinoIcons.creditcard,
            ),
          ],
        ),
      ];
    }

    if (data == null && _busy) {
      return const [
        AppleSection(
          children: [
            SectionFeedback(
              key: Key('campus-card-feedback'),
              loading: true,
              label: '正在查询校园卡余额',
              hasData: false,
            ),
          ],
        ),
      ];
    }

    if (data == null && failure != null) {
      return [
        AppleSection(
          children: [
            SectionFeedback(
              key: const Key('campus-card-feedback'),
              loading: false,
              label: '校园卡余额',
              hasData: false,
              error: failureMessage(failure),
              onRetry: _read,
            ),
          ],
        ),
      ];
    }

    if (data == null) {
      return [
        AppleSection(
          children: [
            AppleEmptyState(
              key: const Key('campus-card-unqueried'),
              title: '查询后在此显示',
              description: '点击下方按钮读取当前余额。',
              icon: CupertinoIcons.creditcard,
              action: '读取当前余额',
              onAction: _read,
            ),
          ],
        ),
      ];
    }

    final minor = data.balanceMinor;
    final lowBalance = _showBalance && minor != null && minor < 3000;
    final displayText = formatCnyCompact(
      minor,
      visible: _showBalance,
      empty: '',
    );
    final clock = schoolClockLabel(data.fetchedAt);
    final desktop = AppleDesign.desktop(context);

    final passCard = CampusPassCard(
      balanceText: displayText,
      revealed: _showBalance,
      lowBalance: lowBalance,
      stale: failure != null,
      fetchedAtClock: clock,
      semanticLabel: _showBalance ? '当前校园卡余额 $_amount' : '当前校园卡余额已遮挡',
      onToggleVisibility: _toggleVisibility,
    );

    final detailsSection = AppleSection(
      header: const Text('卡片信息与隐私'),
      footer: const Text('余额仅保存在本次会话；轻触卡面切换遮挡'),
      children: [
        AppleListTile(
          leading: const GinkgoIconTile(
            icon: CupertinoIcons.lock_shield,
            size: 34,
            iconSize: 18,
            color: GinkgoColors.accent,
          ),
          leadingSize: 34,
          title: const Text('隐藏敏感金额'),
          subtitle: const Text('同步隐藏校园卡、网费与财务收入'),
          trailing: CupertinoSwitch(
            key: const Key('campus-card-privacy-switch'),
            value: !_showBalance,
            onChanged: (_) => _toggleVisibility(),
          ),
          onTap: _toggleVisibility,
        ),
        AppleListTile(
          leading: GinkgoIconTile(
            icon: CupertinoIcons.exclamationmark_circle,
            size: 34,
            iconSize: 18,
            color: lowBalance
                ? GinkgoColors.statusPending
                : GinkgoColors.statusUncertain,
          ),
          leadingSize: 34,
          title: const Text('低余额提示线'),
          subtitle: const Text('低于此金额时在卡面标记「余额偏低」'),
          additionalInfo: Text(
            '¥30.00',
            style: GinkgoTypography.callout.copyWith(
              fontFeatures: GinkgoTypography.tabularDigits,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ),
        const AppleListTile(
          leading: GinkgoIconTile(
            icon: CupertinoIcons.doc_text_search,
            size: 34,
            iconSize: 18,
            color: GinkgoColors.statusUncertain,
          ),
          leadingSize: 34,
          title: Text('仅支持实时余额查询'),
          subtitle: Text('充值、挂失与消费明细请前往学校官方渠道'),
        ),
      ],
    );

    return [
      DataFreshnessHeader(
        text: failure != null ? '上次读取 $clock；当前余额可能过期。' : '更新于 $clock',
        isStale: failure != null,
      ),
      if (failure != null)
        InlineStatusBanner(
          key: const Key('campus-card-feedback'),
          message: '${failureMessage(failure)}，当前余额可能过期。',
          onRetry: _busy ? null : _read,
        ),
      if (desktop)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: GinkgoLayout.walletCardDesktopMaxWidth,
              child: Padding(
                padding: GinkgoSpacing.edgeInsetsPage,
                child: passCard,
              ),
            ),
            Expanded(child: detailsSection),
          ],
        )
      else ...[
        Padding(padding: GinkgoSpacing.edgeInsetsPage, child: passCard),
        detailsSection,
      ],
      const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
    ];
  }

  @override
  Widget build(BuildContext context) => AdaptiveGroupedPageScaffold(
    title: '校园卡',
    section: '校园',
    subtitle: '校园一卡通实时余额查询',
    icon: CupertinoIcons.creditcard,
    trailingBuilder: _buildTrailing,
    onRefresh: widget.gateway == null ? null : _read,
    children: _buildBody(_data, _failure),
  );
}
