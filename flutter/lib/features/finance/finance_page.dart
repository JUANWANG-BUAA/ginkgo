import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/collection_window.dart';
import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/application/finance.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/shared/currency_format.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/collection_toolbar.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/sensitive_balance_chrome.dart';

import 'finance_visuals.dart';

class FinancePage extends StatefulWidget {
  const FinancePage({super.key, this.gateway});

  final FinanceIncomeGateway? gateway;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  FinanceIncomeReport? _data;
  FailureCode? _failure;
  bool _busy = false;
  late bool _showAmounts;
  bool _monthsExpanded = false;
  String? _selectedMonth;
  int _generation = 0;

  final _window = CollectionWindow();
  FinanceSummary? _summary;

  void _setReport(FinanceIncomeReport? report, {bool reset = false}) {
    _data = report;
    _summary = report == null ? null : FinanceSummary(report.entries);
    final month = _selectedMonth;
    final keepFilter =
        !reset &&
        month != null &&
        _summary?.groups.any((group) => group.key == month) == true;
    _selectMonth(
      keepFilter ? month : null,
      reset: reset || (month != null && !keepFilter),
    );
  }

  Iterable<FinanceMonthGroup> get _groups =>
      (_summary?.groups ?? const <FinanceMonthGroup>[]).where(
        (group) => _selectedMonth == null || group.key == _selectedMonth,
      );

  void _selectMonth(String? month, {bool reset = true}) {
    _selectedMonth = month;
    _window.reconcile(
      _groups.expand((group) => group.entries).map((entry) => entry.id),
      reset: reset,
    );
  }

  void _resetForGateway() {
    _generation++;
    final gateway = widget.gateway;
    _setReport(
      gateway == null ? null : SessionMemoryCache.shared.readFinance(gateway),
      reset: true,
    );
    _failure = null;
    _busy = false;
    _monthsExpanded = false;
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
    _showAmounts = AppPreferencesScope.of(context).revealSensitiveAmounts;
  }

  @override
  void didUpdateWidget(FinancePage oldWidget) {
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
    FinanceIncomeRead result;
    try {
      result = await gateway.loadFinanceIncomes();
    } catch (_) {
      result = const FinanceIncomeRead(failure: FailureCode.serviceUnavailable);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      if (cacheGeneration != SessionMemoryCache.shared.generation) return;
      _failure = result.failure;
      if (result.failure == null && result.data != null) {
        _setReport(result.data);
        SessionMemoryCache.shared.writeFinance(gateway, result.data!);
      } else if (result.failure == null) {
        _failure = FailureCode.changedResponse;
      }
    });
  }

  static String _shortDateOf(FinanceIncomeEntry entry) {
    final raw = entry.recordedDate?.trim() ?? '';
    if (raw.length >= 10 && raw[4] == '-' && raw[7] == '-') {
      return raw.substring(5, 10);
    }
    if (raw.isNotEmpty) return raw;
    if (entry.month != null) return '${entry.month!.padLeft(2, '0')}月';
    return '单号 ${entry.id}';
  }

  static String? _deductionLine(
    FinanceIncomeEntry entry, {
    required bool visible,
  }) {
    if (!visible) return null;
    final hasDeduction =
        (entry.taxMinor != null && entry.taxMinor! > 0) ||
        (entry.grossMinor != null && entry.grossMinor != entry.netMinor);
    if (!hasDeduction) return null;
    final parts = <String>[
      if (entry.grossMinor != null) '应发 ${formatCnyCompact(entry.grossMinor)}',
      if (entry.taxMinor != null) '税额 ${formatCnyCompact(entry.taxMinor)}',
      if (entry.taxRate != null && entry.taxRate!.isNotEmpty)
        '税率 ${entry.taxRate}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  void _toggleVisibility() {
    HapticFeedback.selectionClick();
    final prefs = AppPreferencesScope.read(context);
    unawaited(prefs.setRevealSensitiveAmounts(!prefs.revealSensitiveAmounts));
  }

  Widget? _buildTrailing(bool desktop) {
    if (widget.gateway == null) return null;
    final hasEntries = _data != null && _data!.entries.isNotEmpty;
    return SensitiveBalanceToolbar(
      desktop: desktop,
      busy: _busy,
      refreshKey: const Key('finance-read'),
      refreshLabel: '查询财务收入',
      onRefresh: _read,
      showToggle: hasEntries,
      revealed: _showAmounts,
      toggleKey: const Key('finance-toggle'),
      hideLabel: '隐藏收入金额',
      showLabel: '显示收入金额',
      onToggleVisibility: _toggleVisibility,
    );
  }

  Widget _buildEntryRow(BuildContext context, FinanceIncomeEntry entry) {
    final title = cleanFinanceTitle(entry.project);
    final desc = entry.description?.trim() ?? '';
    final dateLabel = _shortDateOf(entry);
    final deduction = _deductionLine(entry, visible: _showAmounts);
    final metaLine = deduction == null ? dateLabel : '$dateLabel · $deduction';
    final amount = formatCnyCompact(
      entry.netMinor,
      empty: '实发待确认',
      visible: _showAmounts,
    );
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final amountColor = _showAmounts && entry.netMinor != null
        ? GinkgoColors.statusSuccess.resolveFrom(context)
        : labelColor;

    return Padding(
      key: ValueKey('finance-entry-${entry.id}'),
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: GinkgoSpacing.md,
            runSpacing: GinkgoSpacing.xs,
            children: [
              Text(
                title,
                style: GinkgoTypography.callout.copyWith(
                  fontWeight: FontWeight.w600,
                  color: labelColor,
                ),
              ),
              Text(
                amount,
                style: GinkgoTypography.callout.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: GinkgoTypography.tabularDigits,
                  color: amountColor,
                ),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              desc,
              style: GinkgoTypography.footnote.copyWith(color: secondary),
            ),
          ],
          const SizedBox(height: GinkgoSpacing.xs),
          Text(
            metaLine,
            style: GinkgoTypography.caption.copyWith(
              fontFeatures: GinkgoTypography.tabularDigits,
              color: secondary,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildChildren(
    BuildContext context,
    FinanceIncomeReport? data,
    FailureCode? failure,
  ) {
    if (widget.gateway == null) {
      return const [
        AppleSection(
          children: [
            AppleEmptyState(
              title: '暂不支持查询',
              description: '当前服务未提供财务收入查询能力。',
              icon: CupertinoIcons.money_yen_circle,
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
              key: Key('finance-feedback'),
              loading: true,
              label: '正在查询财务收入记录',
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
              key: const Key('finance-feedback'),
              loading: false,
              label: '财务收入',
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
              key: const Key('finance-unqueried'),
              title: '查询后在此显示',
              description: '点击下方按钮读取发放记录。',
              icon: CupertinoIcons.money_yen_circle,
              action: '读取收入记录',
              onAction: _read,
            ),
          ],
        ),
      ];
    }

    final retained = failure != null || _busy;
    final clock = schoolClockLabel(data.fetchedAt);
    final freshness = DataFreshnessHeader(
      text: retained ? '上次读取 $clock' : '更新于 $clock',
      isStale: retained,
    );
    if (data.entries.isEmpty) {
      return [
        freshness,
        if (failure != null)
          InlineStatusBanner(
            key: const Key('finance-feedback'),
            message: failureMessage(failure),
            onRetry: _busy ? null : _read,
          ),
        AppleSection(
          header: const Text('收入明细'),
          children: [
            if (retained)
              const AppleEmptyState(
                title: '上次查询没有记录',
                description: '本次查询尚未确认是否有新记录。',
                icon: CupertinoIcons.doc_text,
              )
            else
              const AppleEmptyState(
                key: Key('finance-empty-confirmed'),
                title: '暂无财务收入记录',
                description: '学校财务系统暂未返回发放流水。',
                icon: CupertinoIcons.doc_text,
              ),
          ],
        ),
        const SizedBox(height: GinkgoSpacing.xxl),
      ];
    }

    final summary = _summary!;
    return [
      freshness,
      if (failure != null)
        InlineStatusBanner(
          key: const Key('finance-feedback'),
          message: '${failureMessage(failure)}，正在展示上次记录。',
          onRetry: _busy ? null : _read,
        ),
      FinanceSummaryHeroCard(summary: summary, showAmounts: _showAmounts),
      FinanceMonthlyDistributionCard(
        groups: summary.groups,
        showAmounts: _showAmounts,
        expanded: _monthsExpanded,
        selectedMonth: _selectedMonth,
        onToggleExpanded: () =>
            setState(() => _monthsExpanded = !_monthsExpanded),
        onSelectMonth: (month) => setState(() => _selectMonth(month)),
      ),
      if (_window.pageCount > 1)
        CollectionToolbar(
          window: _window,
          unit: '笔',
          busy: _busy,
          onPageChanged: (page) {
            if (mounted && identical(summary, _summary)) {
              setState(() => _window.select(page));
            }
          },
        ),
      ..._detailSections(context),
      const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
    ];
  }

  // Slice across months. Headings and summary still describe full months,
  // even when one month spans more than one local page.
  Iterable<Widget> _detailSections(BuildContext context) sync* {
    var offset = 0;
    for (final group in _groups) {
      if (offset >= _window.end) break;
      final entries = group.entries;
      final first = (_window.start - offset).clamp(0, entries.length);
      final last = (_window.end - offset).clamp(0, entries.length);
      offset += entries.length;
      if (first >= last) continue;
      final scope = first > 0 || last < entries.length ? '全月 ' : '';
      final count = '$scope${entries.length} 笔';
      yield AppleSection(
        key: ValueKey(group.key),
        header: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: GinkgoSpacing.md,
          children: [
            Text(group.heading),
            Text(
              _showAmounts
                  ? '$count · ${formatCnyCompact(group.totalNet, empty: '实发待确认')}'
                  : count,
              style: GinkgoTypography.footnote.copyWith(
                fontFeatures: GinkgoTypography.tabularDigits,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
        children: [
          for (var i = first; i < last; i++)
            _buildEntryRow(context, entries[i]),
        ],
      );
    }
  }

  Widget? _buildPinnedFilterBar(
    BuildContext context,
    FinanceIncomeReport? data,
  ) {
    final selected = _selectedMonth;
    if (selected == null || data == null || data.entries.isEmpty) return null;
    final groups = _summary!.groups;
    final match = groups.where((g) => g.key == selected);
    if (match.isEmpty) return null;
    final active = match.first;
    final accent = GinkgoColors.accent.resolveFrom(context);
    final bg = CupertinoColors.systemGroupedBackground.resolveFrom(context);
    final wash = GinkgoColors.accentSubtle.resolveFrom(context);
    final divider = GinkgoSurfaceTokens.dividerColor(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final summary = _showAmounts
        ? '已筛选：${active.heading} · ${active.entries.length} 笔 · ${formatCnyCompact(active.totalNet, empty: '实发待确认')}'
        : '已筛选：${active.heading} · ${active.entries.length} 笔';

    return DecoratedBox(
      key: const Key('finance-pinned-filter'),
      decoration: BoxDecoration(
        color: Color.alphaBlend(wash, bg),
        border: Border(
          bottom: BorderSide(color: divider, width: GinkgoSpacing.hairline),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: GinkgoSpacing.pageInset,
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.line_horizontal_3_decrease_circle_fill,
              size: GinkgoTypography.calloutSize,
              color: accent,
            ),
            const SizedBox(width: GinkgoSpacing.sm),
            Expanded(
              child: Text(
                summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.footnote.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: GinkgoTypography.tabularDigits,
                  color: labelColor,
                ),
              ),
            ),
            CupertinoButton(
              key: const Key('finance-month-reset'),
              padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.sm),
              minimumSize: GinkgoButtonTokens.minTarget,
              onPressed: () => setState(() => _selectMonth(null)),
              child: Text(
                '查看全部',
                style: GinkgoTypography.footnote.copyWith(
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final failure = _failure;
    return AdaptiveGroupedPageScaffold(
      title: '财务收入',
      section: '校园',
      subtitle: '个人校内劳务与奖助发放记录',
      icon: CupertinoIcons.money_yen_circle,
      trailingBuilder: _buildTrailing,
      pinnedHeader: _buildPinnedFilterBar(context, data),
      onRefresh: widget.gateway == null ? null : _read,
      children: _buildChildren(context, data, failure),
    );
  }
}
