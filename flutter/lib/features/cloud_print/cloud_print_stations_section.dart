import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/cloud_print.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/cloud_print/cloud_print_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_hero_card.dart';

class CloudPrintStationsSection extends StatelessWidget {
  const CloudPrintStationsSection({
    super.key,
    required this.controller,
    required this.onRetryLoad,
  });

  final CloudPrintController controller;
  final VoidCallback onRetryLoad;

  @override
  Widget build(BuildContext context) {
    final stations = controller.stations;
    final failure = controller.stationsFailure;

    if (controller.loadingStations && stations == null) {
      return const AppleSection(
        header: Text('自助打印点'),
        children: [
          GinkgoLoadingView(label: '正在读取打印点状态…', compact: true),
        ],
      );
    }

    if (failure != null && stations == null) {
      return AppleStatusSection(
        title: '打印点列表读取失败',
        description: cloudPrintFailureMessage(failure),
        action: '重试',
        onAction: onRetryLoad,
        error: true,
      );
    }

    if (stations == null || stations.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (failure != null)
            InlineStatusBanner(
              message:
                  '${cloudPrintFailureMessage(failure)}（以下保留上次状态快照）',
              isError: true,
              onRetry: onRetryLoad,
            ),
          const AppleSection(
            header: Text('自助打印点'),
            children: [
              AppleEmptyState(
                title: '暂无打印点数据',
                description: '当前未返回自助文印机状态信息。',
                icon: CupertinoIcons.printer,
              ),
            ],
          ),
        ],
      );
    }

    final grouped = <String, List<CloudPrintStation>>{};
    for (final station in stations) {
      final group = (station.group ?? '').trim().isEmpty
          ? '图书馆打印点'
          : station.group!;
      grouped.putIfAbsent(group, () => []).add(station);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failure != null)
          InlineStatusBanner(
            message:
                '${cloudPrintFailureMessage(failure)}（以下保留上次状态快照）',
            isError: true,
            onRetry: onRetryLoad,
          ),
        for (final entry in grouped.entries)
          AppleSection(
            header: Text(entry.key),
            children: [
              for (final station in entry.value)
                _StationRow(station: station),
            ],
          ),
      ],
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({required this.station});

  final CloudPrintStation station;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (station.papers.isNotEmpty) '纸型：${station.papers.join(' / ')}',
      if (station.capabilities.isNotEmpty) station.capabilities.join(' · '),
    ];
    return AppleListTile(
      leading: const GinkgoIconTile(
        icon: CupertinoIcons.printer,
        size: GinkgoIconTokens.md,
        iconSize: GinkgoIconTokens.glyphMd,
        color: GinkgoColors.resourceTeal,
      ),
      title: Text(station.name),
      subtitle: details.isEmpty ? null : Text(details.join('  ')),
      trailing: _StationStateBadge(state: station.state),
    );
  }
}

class _StationStateBadge extends StatelessWidget {
  const _StationStateBadge({required this.state});

  final CloudPrintStationState state;

  @override
  Widget build(BuildContext context) => switch (state) {
    CloudPrintStationState.idle => const GinkgoBadge(
      label: '空闲',
      icon: CupertinoIcons.checkmark_circle_fill,
      color: GinkgoColors.statusSuccess,
      compact: true,
    ),
    CloudPrintStationState.busy => const GinkgoBadge(
      label: '忙碌',
      icon: CupertinoIcons.clock_fill,
      color: GinkgoColors.statusPending,
      compact: true,
    ),
    CloudPrintStationState.unavailable => const GinkgoBadge(
      label: '不可用',
      icon: CupertinoIcons.exclamationmark_triangle_fill,
      color: GinkgoColors.statusDanger,
      compact: true,
    ),
    CloudPrintStationState.closed => const GinkgoBadge(
      label: '未开放',
      icon: CupertinoIcons.moon_fill,
      color: GinkgoColors.statusInactive,
      compact: true,
    ),
  };
}
