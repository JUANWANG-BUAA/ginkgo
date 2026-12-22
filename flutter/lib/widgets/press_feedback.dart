import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/tokens.dart';

/// Adds a small touch compression without replacing a control's gestures,
/// focus, keyboard activation or semantics. Scrolling cancels the compression.
class PressFeedback extends StatefulWidget {
  const PressFeedback({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.978,
  });
  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback>
    with PressMotion<PressFeedback> {
  @override
  bool get pressEnabled => widget.enabled;

  @override
  Widget build(BuildContext context) =>
      pressSurface(scale: widget.pressedScale, child: widget.child);
}

/// Visual feedback only. The underlying Cupertino control owns activation.
/// A quick tap finishes compression before the spring returns. Cancellation
/// and scrolling bypass that hold, and no timer can fire on a disposed row.
mixin PressMotion<T extends StatefulWidget> on State<T> {
  bool get pressEnabled;
  bool get isPressed => _pressed;
  int? _pointer;
  Offset? _origin;
  bool _pressed = false;
  bool _compressed = false;
  bool _motion = false;

  void _reset() {
    _pointer = null;
    _origin = null;
    _pressed = false;
    _compressed = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion =
        !GinkgoMotion.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_motion) _reset();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!pressEnabled) _reset();
  }

  Widget pressSurface({required double scale, required Widget child}) =>
      Listener(
        onPointerDown: (event) {
          if (!pressEnabled || !_motion || _pointer != null) return;
          _pointer = event.pointer;
          _origin = event.position;
          if (!_pressed) setState(() => _pressed = true);
        },
        onPointerMove: (event) {
          if (event.pointer == _pointer &&
              (event.position - _origin!).distance > GinkgoSpacing.sm) {
            setState(_reset);
          }
        },
        onPointerCancel: (event) {
          if (event.pointer == _pointer) setState(_reset);
        },
        onPointerUp: (event) {
          if (event.pointer != _pointer) return;
          _pointer = null;
          _origin = null;
          if (_compressed || scale == 1) setState(_reset);
        },
        child: AnimatedScale(
          scale: _pressed ? scale : 1,
          duration: !_motion
              ? Duration.zero
              : _pressed
              ? GinkgoMotion.pressIn
              : GinkgoMotion.release,
          curve: _pressed ? GinkgoMotion.decelerate : GinkgoMotion.pressReturn,
          onEnd: () {
            if (!_pressed) return;
            _compressed = true;
            if (_pointer == null) setState(_reset);
          },
          child: child,
        ),
      );
}
