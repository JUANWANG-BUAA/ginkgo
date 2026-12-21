import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// A small ginkgo fan breathes without suggesting a measured percentage.
/// No ticker runs when motion is reduced or the containing tab is inactive.
class GinkgoActivity extends StatefulWidget {
  const GinkgoActivity({super.key, this.size = 22});
  final double size;

  @override
  State<GinkgoActivity> createState() => _GinkgoActivityState();
}

class _GinkgoActivityState extends State<GinkgoActivity>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.55,
    end: 1.0,
  ).animate(_pulse);
  late final Animation<double> _scale = Tween<double>(
    begin: 0.92,
    end: 1.0,
  ).animate(_pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
      _pulse.value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: ScaleTransition(
          scale: _scale,
          child: Center(
            child: SizedBox.square(
              dimension: widget.size,
              child: CustomPaint(
                size: Size.square(widget.size),
                // The ginkgo leaf is brand identity, not a theme accent: a blue or
                // coral leaf reads as a generic leaf. Page accents stay in controls.
                painter: _GinkgoPainter(AppleDesign.accent.resolveFrom(context)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _GinkgoPainter extends CustomPainter {
  const _GinkgoPainter(this.color);
  final Color color;

  static final Path _leafPath = Path()
    ..moveTo(12, 18)
    ..quadraticBezierTo(4, 17, 2, 7)
    ..quadraticBezierTo(6, 1, 11, 4)
    ..lineTo(12, 7)
    ..lineTo(13, 4)
    ..quadraticBezierTo(18, 1, 22, 7)
    ..quadraticBezierTo(20, 17, 12, 18)
    ..close();

  static final List<Offset> _veinTips = [
    for (final angle in const [-0.85, -0.4, 0.4, 0.85])
      Offset(12 + math.sin(angle) * 10, 17 - math.cos(angle) * 11),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(_leafPath, Paint()..color = color.withValues(alpha: 0.18));
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_leafPath, stroke);
    for (final tip in _veinTips) {
      canvas.drawLine(const Offset(12, 17), tip, stroke);
    }
    canvas.drawLine(const Offset(12, 18), const Offset(10, 23), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GinkgoPainter oldDelegate) => color != oldDelegate.color;
}
