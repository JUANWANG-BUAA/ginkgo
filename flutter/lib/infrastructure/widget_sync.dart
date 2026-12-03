import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/widget_payload.dart';

const _widgetChannel = MethodChannel('cn.edu.buaa.ginkgo/widget');

/// Pushes the active account's today courses to the Android home-screen widget.
/// Best-effort no-op on non-Android platforms or when no widget is pinned.
Future<void> syncTodayScheduleWidget(TodayResponse value) async {
  if (!Platform.isAndroid) return;
  final payload = buildTodayWidgetPayloadJson(value);
  if (payload == null) return;
  try {
    await _widgetChannel.invokeMethod<void>('syncToday', payload);
  } catch (_) {}
}

/// Pushes the loaded week's per-day courses so the Android widget can roll over
/// to tomorrow's schedule after today's classes finish and across midnight.
Future<void> syncScheduleWeekWidget(ScheduleResponse data) async {
  if (!Platform.isAndroid) return;
  final payload = buildScheduleWeekWidgetPayloadJson(data);
  if (payload == null) return;
  try {
    await _widgetChannel.invokeMethod<void>('syncWeek', payload);
  } catch (_) {}
}

Future<void> clearScheduleWidget() async {
  if (!Platform.isAndroid) return;
  try {
    await _widgetChannel.invokeMethod<void>('clear');
  } catch (_) {}
}
