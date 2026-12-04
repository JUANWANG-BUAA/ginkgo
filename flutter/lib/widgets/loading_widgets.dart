import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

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

/// Unified first-load feedback: a branded leaf plus one stable live-region
/// announcement. It never implies a measured percentage or fake progress.
class GinkgoLoadingView extends StatelessWidget {
  const GinkgoLoadingView({
    super.key,
    required this.label,
    this.detail,
    this.compact = false,
  });

  final String label;
  final String? detail;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: detail == null ? label : '$label，$detail',
    excludeSemantics: true,
    child: Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? GinkgoSpacing.base : GinkgoSpacing.xxl,
        horizontal: GinkgoSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GinkgoActivity(size: compact ? 24 : 36),
          SizedBox(height: compact ? GinkgoSpacing.sm : GinkgoSpacing.md),
          Text(
            label,
            textAlign: TextAlign.center,
            style: (compact
                    ? GinkgoTypography.subheadline
                    : GinkgoTypography.callout)
                .copyWith(
                  fontWeight: FontWeight.w500,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
          ),
          if (detail != null) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: GinkgoTypography.footnote.copyWith(
                color: AppleDesign.statusInactive.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Stable, inline status: stale content stays in place during refresh/failure.
class SectionFeedback extends StatelessWidget {
  const SectionFeedback({
    super.key,
    required this.loading,
    required this.label,
    required this.hasData,
    this.error,
    this.onRetry,
    this.retryKey,
    this.quietWhenRefreshing = false,
  });
  final bool loading, hasData;
  final String label;
  final String? error;
  final VoidCallback? onRetry;
  final Key? retryKey;
  final bool quietWhenRefreshing;

  @override
  Widget build(BuildContext context) {
    if ((!loading && error == null) ||
        (loading && hasData && quietWhenRefreshing)) {
      return const SizedBox.shrink();
    }
    final message = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(loading ? label : error!),
        if (hasData) ...[
          const SizedBox(height: GinkgoSpacing.xs),
          Text(
            '保留上次结果',
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ],
    );
    final indicator = loading
        ? const GinkgoActivity()
        : const Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 22,
            color: CupertinoColors.systemOrange,
          );
    final retry = !loading && onRetry != null
        ? CupertinoButton(
            key: retryKey,
            onPressed: onRetry,
            child: const Text('重试'),
          )
        : null;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsFocusRow,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(17) > 22;
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  indicator,
                  const SizedBox(height: GinkgoSpacing.sm),
                  message,
                  if (retry != null)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: retry,
                    ),
                ],
              );
            }
            return Row(
              children: [
                indicator,
                const SizedBox(width: GinkgoSpacing.md),
                Expanded(child: message),
                ?retry,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fade only on first insertion; later refreshes keep layout and content steady.
class SectionReveal extends StatelessWidget {
  const SectionReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: AppleDesign.duration(context, 180),
    builder: (context, value, child) => Opacity(opacity: value, child: child),
    child: child,
  );
}

/// Desktop refresh lives in the focused page, including its search fields.
class PageRefreshShortcut extends StatelessWidget {
  const PageRefreshShortcut({super.key, required this.child, this.onRefresh});
  final Widget child;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (!AppleDesign.desktop(context)) return child;
    void refresh() => onRefresh?.call();
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): refresh,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): refresh,
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
