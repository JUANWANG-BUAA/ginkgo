import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/network_account.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

final _trafficBytesPattern = RegExp(r'^(\d+(?:\.\d+)?)([a-zA-Z]*)$');

/// Pure presentation parser converting human traffic text (e.g. `12.5G`, `512M`, `0`)
/// into 1024-based bytes for ratio and display normalization; returns `null` when unknown.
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

String _stripTrailingZero(String fixed) {
  if (!fixed.contains('.')) return fixed;
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Formats bytes into clean human-readable `GB` / `MB` / `KB` text without
/// noisy `.000` trailing decimals.
String formatTrafficBytes(double bytes) {
  if (bytes <= 0) return '0 GB';
  const gb = 1024.0 * 1024.0 * 1024.0;
  const mb = 1024.0 * 1024.0;
  if (bytes >= gb) {
    final g = bytes / gb;
    if (g >= 100) {
      return '${_stripTrailingZero(g.toStringAsFixed(1))} GB';
    }
    return '${_stripTrailingZero(g.toStringAsFixed(2))} GB';
  }
  if (bytes >= mb) {
    final m = bytes / mb;
    if (m < 10) {
      return '${_stripTrailingZero(m.toStringAsFixed(1))} MB';
    }
    return '${m.round()} MB';
  }
  return '${(bytes / 1024.0).round()} KB';
}

/// Normalizes raw upstream traffic strings (`159.406G` -> `159.4 GB`, `137.000G` -> `137 GB`).
String formatTrafficDisplay(String raw) {
  final bytes = parseTrafficBytesForChart(raw);
  if (bytes == null) return raw.trim();
  return formatTrafficBytes(bytes);
}

/// Splits a formatted traffic label (`159.4 GB`) into `(value, unit)`.
(String, String?) splitTrafficDisplayValue(String formatted) {
  final trimmed = formatted.trim();
  final idx = trimmed.lastIndexOf(' ');
  if (idx <= 0 || idx >= trimmed.length - 1) return (trimmed, null);
  return (trimmed.substring(0, idx), trimmed.substring(idx + 1));
}

/// Pure presentation projection for one campus network product.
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

/// Top traffic card for [NetworkAccountPage] using a single "remaining quota"
/// direction, normalized units, and integrated product switcher.
class NetworkAccountTrafficCard extends StatelessWidget {
  const NetworkAccountTrafficCard({
    super.key,
    required this.busy,
    required this.data,
    required this.selectedProduct,
    required this.onSelectProduct,
    required this.showBalance,
    required this.onRetry,
  });

  final bool busy;
  final NetworkAccountReport data;
  final int selectedProduct;
  final ValueChanged<int> onSelectProduct;
  final bool showBalance;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final hasPartialIssue =
        data.portalFailure != null ||
        data.trafficFailure != null ||
        data.netFeeFailure != null;

    if (data.trafficFailure != null) {
      return AppleSection(
        header: const Text('校园网流量'),
        children: [
          SectionFeedback(
            key: const Key('network-traffic-feedback'),
            loading: false,
            label: '校园网流量',
            hasData: false,
            error: failureMessage(data.trafficFailure!),
            onRetry: busy ? null : onRetry,
          ),
        ],
      );
    }

    final products = data.trafficProducts;
    if (products.isEmpty) {
      return const AppleSection(
        header: Text('校园网流量'),
        children: [
          AppleEmptyState(
            title: '暂无流量产品记录',
            description: '当前未返回在用流量产品。',
            icon: CupertinoIcons.wifi_slash,
          ),
        ],
      );
    }

    final safeIdx = selectedProduct.clamp(0, products.length - 1);
    final active = products[safeIdx];
    final projection = NetworkTrafficProjection.fromProduct(active);
    final poolBytes = projection?.poolBytes;
    final remRatio = projection?.remainingRatio;
    final inPaidStage = projection?.inPaidStage ?? false;
    final hasValidPool = poolBytes != null && remRatio != null;
    final remPct = remRatio == null ? null : (remRatio * 100).round();
    final tightQuota =
        inPaidStage || (remRatio != null && remRatio <= 0.20);
    final exhausted = hasValidPool && remRatio <= 0;

    final productName = active.productName?.trim().isNotEmpty == true
        ? active.productName!.trim()
        : '产品 ${safeIdx + 1}';
    final eyebrow = products.length == 1
        ? '校园网流量 · $productName'
        : '校园网流量';

    final SoftStatusTag? trailingTag;
    if (hasPartialIssue) {
      trailingTag = const SoftStatusTag(
        label: '部分可用',
        tone: StatusTone.pending,
      );
    } else if (exhausted) {
      trailingTag = const SoftStatusTag(
        label: '流量已用尽',
        tone: StatusTone.danger,
      );
    } else if (inPaidStage) {
      trailingTag = const SoftStatusTag(
        label: '已进入计费',
        tone: StatusTone.pending,
      );
    } else if (active.packageCount > 0) {
      trailingTag = SoftStatusTag(
        label: '含 ${active.packageCount} 个套餐',
        tone: StatusTone.neutral,
      );
    } else {
      trailingTag = null;
    }

    final (heroValue, heroUnit) = inPaidStage
        ? (showBalance
              ? splitTrafficDisplayValue(
                  formatTrafficDisplay(active.paidRemainingText),
                )
              : ('••••', 'GB'))
        : splitTrafficDisplayValue(
            formatTrafficDisplay(active.freeRemainingText),
          );

    final packageSuffix =
        (hasPartialIssue || inPaidStage || exhausted) && active.packageCount > 0
        ? ' · 含 ${active.packageCount} 个套餐'
        : '';
    final subtitle = exhausted
        ? '本月可用流量已用尽$packageSuffix'
        : inPaidStage
        ? '免费配额已用尽 · 当前使用网费折算流量$packageSuffix'
        : remRatio == null
        ? '已用 ${formatTrafficDisplay(active.usedText)}$packageSuffix'
        : '本月免费剩余 · ${tightQuota ? '偏紧' : '充裕'}$packageSuffix';

    final barColor = exhausted
        ? (dark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
        : tightQuota
        ? (dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706))
        : GinkgoColors.accent.resolveFrom(context);

    final segmented = products.length > 1
        ? CupertinoSlidingSegmentedControl<int>(
            groupValue: safeIdx,
            children: {
              for (var i = 0; i < products.length; i++)
                i: Text(
                  products[i].productName ?? '产品 ${i + 1}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            },
            onValueChanged: (value) {
              if (value != null) onSelectProduct(value);
            },
          )
        : null;
    final headerExtension = segmented == null
        ? null
        : SizedBox(width: double.infinity, child: segmented);

    final showBar = hasValidPool && (!inPaidStage || showBalance);

    return MetricHeroCard(
      eyebrow: eyebrow,
      trailing: trailingTag,
      headerExtension: headerExtension,
      primaryValue: heroValue,
      primaryUnit: heroUnit,
      subtitle: subtitle,
      visual: showBar
          ? SemanticProgressBar(
              ratio: remRatio,
              fillColor: barColor,
              semanticLabel: inPaidStage ? '计费流量剩余比例' : '免费流量剩余比例',
              semanticValue: '$remPct%',
            )
          : null,
      visualLeadingCaption: showBar
          ? (inPaidStage ? '计费剩余 $remPct%' : '免费剩余 $remPct%')
          : null,
      visualTrailingCaption: showBar
          ? '${inPaidStage ? '折算总额' : '免费总额'} ${formatTrafficBytes(poolBytes)}'
          : null,
      breakdown: [
        MetricBreakdownItem(
          label: '本月已用',
          value: formatTrafficDisplay(active.usedText),
        ),
        if (inPaidStage)
          MetricBreakdownItem(
            label: '免费剩余',
            value: formatTrafficDisplay(active.freeRemainingText),
          )
        else
          MetricBreakdownItem(
            label: '余额可折算',
            value: showBalance
                ? formatTrafficDisplay(active.paidRemainingText)
                : '•••• GB',
          ),
      ],
    );
  }
}
