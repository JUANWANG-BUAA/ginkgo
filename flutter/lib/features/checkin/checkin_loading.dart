import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';

/// Polls local progress only; never sends another authentication/read request.
class CheckInLoading extends StatefulWidget {
  const CheckInLoading({
    super.key,
    required this.isDemo,
    required this.service,
  });
  final bool isDemo;
  final CheckInGateway service;
  @override
  State<CheckInLoading> createState() => _CheckInLoadingState();
}

class _CheckInLoadingState extends State<CheckInLoading> {
  Timer? timer;
  bool reading = false;
  int _generation = 0;
  String label = '正在读取 iClass 课程…';
  int seconds = 0;
  @override
  void initState() {
    super.initState();
    _syncPolling();
  }

  void _syncPolling() {
    timer?.cancel();
    timer = null;
    if (!widget.isDemo) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) => read());
    }
  }

  @override
  void didUpdateWidget(covariant CheckInLoading oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDemo != widget.isDemo ||
        oldWidget.service != widget.service) {
      _generation++;
      reading = false;
      label = '正在读取 iClass 课程…';
      seconds = 0;
      _syncPolling();
    }
  }

  Future<void> read() async {
    if (reading) return;
    final epoch = _generation;
    final service = widget.service;
    reading = true;
    try {
      final telemetry = (await service.checkinProgress()).data;
      if (!mounted || epoch != _generation || telemetry == null) return;
      setState(() {
        label = switch (telemetry.phase) {
          'authenticating' => '正在连接学校认证…',
          'appLogin' => '正在建立 iClass 会话…',
          'courses' => '正在读取当天课程…',
          _ => '正在读取 iClass 课程…',
        };
        seconds = telemetry.elapsedSeconds;
      });
    } catch (_) {
      // Optional local telemetry must not interrupt the actual request.
    } finally {
      if (epoch == _generation) reading = false;
    }
  }

  @override
  void dispose() {
    _generation++;
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppleSection(
    children: [
      GinkgoLoadingView(
        label: label,
        detail: seconds > 0 ? '已等待 $seconds 秒' : null,
        compact: true,
      ),
    ],
  );
}
