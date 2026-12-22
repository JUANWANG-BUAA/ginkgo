import 'dart:async';

import 'package:flutter/widgets.dart';

/// Local presentation clock for retained pages. Hidden tabs, covered routes
/// and background apps have no timer. Refreshing data is up to the page.
abstract class SchoolClockState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _nextTick;
  bool _visible = false;
  bool _foreground = true;
  bool get clockActive => _visible && _foreground;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    if (!_visible) _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _timer?.cancel();
    if (mounted && clockActive) onClockChanged(resumed: true);
  }

  void onClockChanged({bool resumed = false}) => setState(() {});

  /// Use the same wall time as the rendered frame. Schedule only one wake-up
  /// at the next minute boundary or an earlier second-precision deadline.
  void watchSchoolClock(
    DateTime now, {
    DateTime? deadline,
    bool enabled = true,
  }) {
    if (!clockActive || !enabled) {
      _timer?.cancel();
      return;
    }
    final minute = now.copyWith(
      minute: now.minute + 1,
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
    final next =
        deadline != null && deadline.isAfter(now) && deadline.isBefore(minute)
        ? deadline
        : minute;
    if (_timer?.isActive == true && _nextTick == next) return;
    _timer?.cancel();
    _nextTick = next;
    _timer = Timer(next.difference(now), () {
      if (mounted && clockActive) onClockChanged();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
