import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/failure_code.dart';
import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/widgets/liquid_vial_gauge.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';
import 'package:ginkgo_mirror/widgets/telemetry_instrument_card.dart';

final _trafficBytesPattern = RegExp(r'^(\d+(?:\.\d+)?)([a-zA-Z]*)$');

/// Pure presentation parser converting human traffic text (e.g. `12.5G`, `512M`, `0`)
/// into 1024-based bytes for ratio and tick visualization; returns `null` when unknown.
double? parseTrafficBytesForChart(String raw) {
  final compact = raw.replaceAll(' ', '').replaceAll(',', '');
  if (compact.isEmpty || compact.startsWith('-')) return null;
  final match = _trafficBytesPattern.firstMatch(compact);
  if (match == null) return null;
  final value = double.tryParse(match.group(1)!);
  if (value == null || !value.isFinite) return null;
  final unit = (match.group(2) ?? '').toLowerCase();
  if (unit.isEmpty) return value == 0 ? 0.0 : null;
  final scale = switch (unit) {
    'b' || 'byte' || 'bytes' => 1.0,
    'k' || 'kb' || 'kib' => 1024.0,
    'm' || 'mb' || 'mib' => 1024.0 * 1024.0,
    'g' || 'gb' || 'gib' => 1024.0 * 1024.0 * 1024.0,
    't' || 'tb' || 'tib' => 1024.0 * 1024.0 * 1024.0 * 1024.0,
    _ => -1.0,
  };
  return scale < 0 ? null : value * scale;
}

String formatTrafficScaleTick(double bytes) {
  const gb = 1024.0 * 1024.0 * 1024.0;
  const mb = 1024.0 * 1024.0;
  if (bytes >= gb) {
    final g = bytes / gb;
    final text = g >= 10 || (g - g.roundToDouble()).abs() < 0.05
        ? g.round().toString()
        : g.toStringAsFixed(1);
    return '- ${text}G';
  }
  if (bytes >= mb) {
    final m = (bytes / mb).round();
    return '- ${m}M';
  }
  return '- ${(bytes / 1024.0).round()}K';
}

String formatTrafficTotal(double bytes) {
  const gb = 1024.0 * 1024.0 * 1024.0;
  const mb = 1024.0 * 1024.0;
  if (bytes >= gb) {
    final g = bytes / gb;
    return '${g.toStringAsFixed(1)}G';
  }
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(0)}M';
  }
  return '${(bytes / 1024.0).toStringAsFixed(0)}K';
}

/// Pure presentation projection for one campus network product.
///
/// BUAA campus traffic separates the monthly **free quota** (`used + free`)
/// from **pay-as-you-go balance allowance** (`paid`, derived from net fee).
/// Combining free + paid into one denominator distorts free-quota percentages,
/// and stacking `used` + `paidRemaining` in one bar misrepresents usage.
class NetworkTrafficProjection {
  const NetworkTrafficProjection({
    required this.inPaidStage,
    required this.poolBytes,
    required this.remainingRatio,
    required this.usedRatio,
    required this.paidBytes,
  });

  final bool inPaidStage;
  final double? poolBytes;
  final double? remainingRatio;
  final double? usedRatio;
  final double? paidBytes;

  static NetworkTrafficProjection? fromProduct(NetworkTrafficProduct? active) {
    if (active == null) return null;
    final used = parseTrafficBytesForChart(active.usedText);
    final free = parseTrafficBytesForChart(active.freeRemainingText);
    final paid = parseTrafficBytesForChart(active.paidRemainingText);

    if (used != null && free != null && free > 0) {
      final freePool = used + free;
      if (freePool > 0) {
        return NetworkTrafficProjection(
          inPaidStage: false,
          poolBytes: freePool,
          remainingRatio: (free / freePool).clamp(0.0, 1.0),
          usedRatio: (used / freePool).clamp(0.0, 1.0),
          paidBytes: paid,
        );
      }
    }

    if (used != null && paid != null && (used + paid) > 0) {
      final paidPool = used + paid;
      return NetworkTrafficProjection(
        inPaidStage: true,
        poolBytes: paidPool,
        remainingRatio: (paid / paidPool).clamp(0.0, 1.0),
        usedRatio: (used / paidPool).clamp(0.0, 1.0),
        paidBytes: paid,
      );
    }

    return NetworkTrafficProjection(
      inPaidStage: false,
      poolBytes: null,
      remainingRatio: null,
      usedRatio: null,
      paidBytes: paid,
    );
  }
}

/// Top instrument panel for [NetworkAccountPage]: renders a 3D glass liquid
/// vial of remaining free-quota (or paid-stage) traffic alongside an honest
/// single-semantics usage bar and separated quota meters.
class NetworkAccountInstrumentPanel extends StatelessWidget {
  const NetworkAccountInstrumentPanel({
    super.key,
    required this.supported,
    required this.busy,
    required this.data,
    required this.failure,
    required this.selectedProduct,
    required this.onSelectProduct,
  });

  final bool supported;
  final bool busy;
  final NetworkAccountReport? data;
  final FailureCode? failure;
  final int selectedProduct;
  final ValueChanged<int> onSelectProduct;

  @override
  Widget build(BuildContext context) {
    final report = data;
    final hasPartialIssue =
        report != null &&
        (report.portalFailure != null ||
            report.trafficFailure != null ||
            report.netFeeFailure != null);

    final (statusLabel, statusTone) = !supported
        ? ('暂不支持', StatusTone.uncertain)
        : busy
        ? ('查询中', StatusTone.pending)
        : failure != null
        ? ('读取失败', StatusTone.danger)
        : hasPartialIssue
        ? ('部分可用', StatusTone.pending)
        : report != null
        ? ('已同步', StatusTone.success)
        : ('待同步', StatusTone.uncertain);

    final products = report?.trafficProducts ?? const [];
    final safeIdx = products.isEmpty
        ? 0
        : selectedProduct.clamp(0, products.length - 1);
    final active = products.isEmpty ? null : products[safeIdx];
    final projection = NetworkTrafficProjection.fromProduct(active);

    final poolBytes = projection?.poolBytes;
    final remRatio = projection?.remainingRatio;
    final usedRatio = projection?.usedRatio;
    final inPaidStage = projection?.inPaidStage ?? false;
    final hasValidPool = poolBytes != null && remRatio != null && usedRatio != null;

    final remPct = remRatio == null ? null : (remRatio * 100).round();
    final usedPct = remPct == null ? null : (100 - remPct).clamp(0, 100);
    final tightQuota =
        inPaidStage || (remRatio != null && remRatio <= 0.20);

    final scaleTicks = hasValidPool
        ? [
            formatTrafficScaleTick(poolBytes * 0.75),
            formatTrafficScaleTick(poolBytes * 0.50),
            formatTrafficScaleTick(poolBytes * 0.25),
          ]
        : const ['- 75%', '- 50%', '- 25%'];

    final vial = LiquidVialWell(
      code: 'NET',
      readout: remPct != null ? '$remPct%' : '--',
      fillRatio: remRatio,
      palette: tightQuota ? LiquidPalette.amber : LiquidPalette.cobalt,
      scaleTicks: scaleTicks,
      footer: active == null
          ? '流量'
          : inPaidStage
          ? '计费余 ${active.paidRemainingText}'
          : '免费余 ${active.freeRemainingText}',
      semanticLabel: inPaidStage ? '校园网计费流量剩余比例' : '校园网免费流量剩余比例',
    );

    if (report == null) {
      return TelemetryInstrumentCard(
        vial: vial,
        title: '校园网流量',
        statusLabel: statusLabel,
        statusTone: statusTone,
        headline: busy
            ? '正在读取流量…'
            : failure != null
            ? '本次读取未成功'
            : '正在准备数据',
        subheadline: '',
        meters: const [],
      );
    }

    final headline = hasValidPool && active != null
        ? (inPaidStage
              ? '免费已用尽 · 计费余 ${active.paidRemainingText}'
              : '免费余 $remPct% · 已用 $usedPct%')
        : active != null
        ? '已用 ${active.usedText}'
        : report.trafficFailure != null
        ? '流量暂不可用'
        : '暂无在用流量产品';

    final subheadline = hasValidPool && active != null
        ? (inPaidStage
              ? '本月已用 ${active.usedText} · 计费可折算 ${active.paidRemainingText}'
              : '本月免费配额 ${formatTrafficTotal(poolBytes)}（已用 ${active.usedText}）')
        : active != null
        ? '免费剩余 ${active.freeRemainingText} · 计费剩余 ${active.paidRemainingText}'
        : '';

    final paidBytes = projection?.paidBytes;
    final hasPaidAllowance =
        active != null && (paidBytes == null || paidBytes > 0);

    return TelemetryInstrumentCard(
      vial: vial,
      title: '校园网流量',
      statusLabel: statusLabel,
      statusTone: statusTone,
      headline: headline,
      subheadline: subheadline,
      segments: hasValidPool
          ? [
              BarSegment(
                fraction: usedRatio,
                startColor: inPaidStage
                    ? const Color(0xFFD97706)
                    : const Color(0xFF1D4ED8),
                endColor: inPaidStage
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFF0EA5E9),
              ),
            ]
          : const [],
      barLeadingCaption: active == null ? null : '本月已用 ${active.usedText}',
      barTrailingCaption: active == null
          ? null
          : inPaidStage
          ? '计费余 ${active.paidRemainingText}'
          : '免费余 ${active.freeRemainingText}',
      sectionTitle: active != null ? '流量配额' : null,
      sectionBadge: remRatio == null
          ? null
          : inPaidStage
          ? '计费中'
          : tightQuota
          ? '偏紧'
          : '充裕',
      sectionBadgeTone: tightQuota ? StatusTone.pending : StatusTone.success,
      switcher: products.length > 1
          ? TelemetryModeSwitcher(
              labels: [
                for (var i = 0; i < products.length; i++)
                  products[i].productName ?? '产品${i + 1}',
              ],
              selectedIndex: safeIdx,
              onSelected: onSelectProduct,
            )
          : null,
      meters: [
        if (active != null && !inPaidStage && remRatio != null)
          TelemetryMeterData(
            label: '免费剩余',
            ratio: remRatio,
            trailing: '$remPct% · ${active.freeRemainingText}',
            startColor: const Color(0xFF0B68F5),
            endColor: const Color(0xFF38BDF8),
          ),
        if (active != null && inPaidStage && remRatio != null)
          TelemetryMeterData(
            label: '计费剩余',
            ratio: remRatio,
            trailing: '$remPct% · ${active.paidRemainingText}',
            startColor: const Color(0xFFD97706),
            endColor: const Color(0xFFFBBF24),
          ),
        if (!inPaidStage && hasPaidAllowance)
          TelemetryMeterData(
            label: '余额折算',
            trailing: active.paidRemainingText,
          ),
      ],
    );
  }
}
