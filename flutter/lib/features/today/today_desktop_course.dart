import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/tokens.dart';
import 'package:ginkgo_mirror/widgets/desktop_feedback.dart';

class TodayDesktopCourse extends StatelessWidget {
  const TodayDesktopCourse({
    super.key,
    required this.title,
    required this.status,
    required this.time,
    required this.place,
    required this.interactive,
    this.progress,
    this.badge,
  });

  final String title, status, time, place;
  final bool interactive;
  final double? progress;
  final Widget? badge;

  Widget _fact(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        color: GinkgoColors.courseMint,
        size: GinkgoIconTokens.glyphSm,
      ),
      const SizedBox(width: GinkgoSpacing.small),
      Flexible(
        child: Text(
          text,
          style: GinkgoTypography.desktopBody.copyWith(
            color: CupertinoColors.white,
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final wide = constraints.maxWidth >= 450 * scale;
      final facts = Padding(
        padding: GinkgoSpacing.desktopCourse(
          wide ? constraints.maxWidth * .32 : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: GinkgoSpacing.sm,
              runSpacing: GinkgoSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (progress != null) ...[
                      const Icon(
                        CupertinoIcons.circle_fill,
                        size: GinkgoSpacing.sm,
                        color: GinkgoColors.courseGold,
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        status,
                        style: GinkgoTypography.footnote.copyWith(
                          color: GinkgoColors.courseMint,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (badge != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: CupertinoColors.systemBackground.resolveFrom(
                        context,
                      ),
                      borderRadius: BorderRadius.circular(GinkgoRadii.badge),
                    ),
                    child: badge,
                  ),
              ],
            ),
            const SizedBox(height: GinkgoSpacing.sm),
            Text(
              title,
              maxLines: scale > 1.4 ? null : 2,
              overflow: scale > 1.4 ? TextOverflow.clip : TextOverflow.ellipsis,
              style: (wide ? GinkgoTypography.title : GinkgoTypography.title2)
                  .copyWith(color: CupertinoColors.white, height: 1.25),
            ),
            const SizedBox(height: GinkgoSpacing.md),
            Wrap(
              spacing: GinkgoSpacing.base,
              runSpacing: GinkgoSpacing.small,
              children: [
                _fact(CupertinoIcons.clock, time),
                _fact(CupertinoIcons.location_solid, place),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: GinkgoSpacing.base),
              SizedBox(
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(GinkgoRadii.bar),
                  child: ColoredBox(
                    color: CupertinoColors.white.withValues(alpha: .19),
                    child: FractionallySizedBox(
                      key: const Key('desktop-course-progress'),
                      widthFactor: progress!.clamp(0, 1),
                      alignment: Alignment.centerLeft,
                      child: const ColoredBox(
                        color: GinkgoColors.courseGold,
                        child: SizedBox(height: GinkgoRadii.bar),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
      Widget surface(double t, Widget content) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (wide)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: .32,
                    heightFactor: 1,
                    child: ClipRect(
                      child: Transform.rotate(
                        alignment: Alignment.bottomCenter,
                        angle: -.075 * t,
                        child: const RepaintBoundary(
                          child: CustomPaint(
                            painter: _GinkgoPainter(),
                            child: SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(width: double.infinity, child: content),
        ],
      );
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              GinkgoColors.courseForest.resolveFrom(context),
              GinkgoColors.courseJade.resolveFrom(context),
            ],
          ),
        ),
        child: wide && interactive
            ? DesktopFeedback(
                duration: GinkgoMotion.emphasize,
                builder: (context, t, child) => surface(t, child),
                child: facts,
              )
            : surface(0, facts),
      );
    },
  );
}

/// Two lobes with a shallow cleft and veins diverging from the petiole.
/// Draw once at the target size, then rotate the composited layer on hover.
class _GinkgoPainter extends CustomPainter {
  const _GinkgoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width / 190, size.height / 148);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(unit);
    void leaf(
      double x,
      double y,
      double radius,
      double tilt,
      Color ink,
      double opacity,
    ) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tilt);
      canvas.scale(radius);
      final edge = <Offset>[];
      for (var i = -60; i <= 60; i++) {
        final u = i / 60;
        final angle = u * 1.18;
        final reach =
            1 -
            .16 * math.pow(u, 4) -
            .21 * math.exp(-u.abs() * 22) +
            .017 * math.sin(u * 31) +
            .012 * math.cos(u * 62);
        edge.add(Offset(math.sin(angle), -math.cos(angle)) * reach);
      }
      final blade = Path()
        ..moveTo(0, 0)
        ..cubicTo(-.26, -.38, -.56, -.18, edge.first.dx, edge.first.dy);
      for (final point in edge) {
        blade.lineTo(point.dx, point.dy);
      }
      blade.cubicTo(.56, -.18, .26, -.38, 0, 0);
      blade.close();
      final paint = Paint()..color = ink.withValues(alpha: opacity * .24);
      canvas.drawPath(blade, paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = .011
        ..color = ink.withValues(alpha: opacity);
      canvas.drawPath(blade, paint);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(.16, .46, -.17, 1.12),
        paint,
      );
      final ribs = Path();
      for (var i = 2; i < edge.length; i += 3) {
        final p = edge[i];
        ribs
          ..moveTo(0, 0)
          ..quadraticBezierTo(p.dx * .36, p.dy * .4 - .09, p.dx, p.dy);
      }
      paint
        ..strokeWidth = .006
        ..color = ink.withValues(alpha: opacity * .82);
      canvas.drawPath(ribs, paint);
      canvas.restore();
    }

    leaf(43, -8, 98, .58, GinkgoColors.courseMint, .44);
    leaf(57, 68, 66, 1.15, GinkgoColors.courseMint, .38);
    leaf(4, 43, 84, -.48, GinkgoColors.courseGold, .94);
  }

  @override
  bool shouldRepaint(_GinkgoPainter oldDelegate) => false;
}
