import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

/// Apple Wallet-inspired interactive campus pass displaying the live balance,
/// crisp vector Ginkgo filigree artwork, and zero-jump privacy masking.
class CampusPassCard extends StatelessWidget {
  const CampusPassCard({
    super.key,
    required this.balanceText,
    required this.revealed,
    required this.lowBalance,
    required this.stale,
    required this.fetchedAtClock,
    required this.semanticLabel,
    required this.onToggleVisibility,
  });

  final String balanceText;
  final bool revealed;
  final bool lowBalance;
  final bool stale;
  final String fetchedAtClock;
  final String semanticLabel;
  final VoidCallback onToggleVisibility;

  static const double _pillIconSize = 12.0;
  static const double _compactTopWidth = 260.0;
  static const double _largeTextThreshold = 1.3;
  static const double _lowBalanceDotSize = 8.0;
  static const Color _lightShadowTint = Color(0x3815803d);
  static const Color _ambientShadow = Color(0x14000000);
  static const Color _warmBadgeTint = Color(0x47F59E0B);
  static const Color _warmBadgeForeground = Color(0xFFFEF3C7);
  static const double _shadowBlur = 20.0;
  static const double _shadowOffsetY = 8.0;
  static const double _ambientBlur = 4.0;
  static const double _ambientOffsetY = 2.0;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final cream = GinkgoColors.walletCardCream;

    final start =
        (revealed
                ? GinkgoColors.walletCardStart
                : GinkgoColors.walletCardMaskedStart)
            .resolveFrom(context);
    final mid =
        (revealed
                ? GinkgoColors.walletCardMid
                : GinkgoColors.walletCardMaskedStart)
            .resolveFrom(context);
    final end =
        (revealed
                ? GinkgoColors.walletCardEnd
                : GinkgoColors.walletCardMaskedEnd)
            .resolveFrom(context);
    final warmGlow = GinkgoColors.walletCardWarmGlow.resolveFrom(context);

    final (
      IconData badgeIcon,
      String badgeLabel,
      Color badgeBg,
      Color badgeFg,
    ) = !revealed
        ? (
            CupertinoIcons.lock_fill,
            '已隐藏',
            CupertinoColors.black.withValues(alpha: 0.24),
            CupertinoColors.white,
          )
        : stale
        ? (
            CupertinoIcons.exclamationmark_triangle_fill,
            '可能过期',
            _warmBadgeTint,
            _warmBadgeForeground,
          )
        : lowBalance
        ? (
            CupertinoIcons.exclamationmark_circle_fill,
            '余额偏低',
            _warmBadgeTint,
            _warmBadgeForeground,
          )
        : (
            CupertinoIcons.checkmark_shield_fill,
            '实时余额',
            CupertinoColors.white.withValues(alpha: 0.16),
            CupertinoColors.white,
          );

    final subtitleText = !revealed
        ? '金额已隐藏 · 轻触卡片或右上角眼睛查看'
        : stale
        ? '上次读取 $fetchedAtClock · 当前余额可能过期'
        : lowBalance
        ? '余额不足 ¥30 · 建议留意及时充值'
        : '当前可用余额正常 · 轻触卡片隐藏';

    final statusPill = DecoratedBox(
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
        border: Border.all(
          color: CupertinoColors.white.withValues(alpha: 0.22),
          width: GinkgoSpacing.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: GinkgoSpacing.sm,
          vertical: GinkgoSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(badgeIcon, size: _pillIconSize, color: badgeFg),
            const SizedBox(width: GinkgoSpacing.xs),
            Text(
              badgeLabel,
              style: GinkgoTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: badgeFg,
              ),
            ),
          ],
        ),
      ),
    );

    final brandBlock = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GinkgoBrandBadge(size: GinkgoLayout.desktopBrandBadgeSize),
        const SizedBox(width: GinkgoSpacing.sm),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '北航校园一卡通',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.headline.copyWith(
                  color: CupertinoColors.white,
                ),
              ),
              Text(
                '实时电子余额',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.caption.copyWith(
                  color: cream.withValues(alpha: 0.84),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final topBar = LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            textScale >= _largeTextThreshold ||
            constraints.maxWidth < _compactTopWidth;
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              brandBlock,
              const SizedBox(height: GinkgoSpacing.sm),
              statusPill,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: brandBlock),
            const SizedBox(width: GinkgoSpacing.sm),
            statusPill,
          ],
        );
      },
    );

    final balanceSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          balanceText,
          style: GinkgoTypography.cardBalance.copyWith(
            color: CupertinoColors.white,
          ),
        ),
        const SizedBox(height: GinkgoSpacing.xs),
        Text(
          subtitleText,
          maxLines: textScale >= _largeTextThreshold ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: GinkgoTypography.footnote.copyWith(
            color: cream.withValues(alpha: 0.90),
          ),
        ),
      ],
    );

    final bottomDivider = ColoredBox(
      color: CupertinoColors.white.withValues(alpha: 0.16),
      child: const SizedBox(
        height: GinkgoSpacing.hairline,
        width: double.infinity,
      ),
    );

    final bottomStrip = Row(
      children: [
        if (lowBalance && revealed) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: warmGlow,
              shape: BoxShape.circle,
            ),
            child: const SizedBox(
              width: _lowBalanceDotSize,
              height: _lowBalanceDotSize,
            ),
          ),
          const SizedBox(width: GinkgoSpacing.small),
        ],
        Expanded(
          child: Text(
            '航财通 · 电子余额凭证',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GinkgoTypography.caption.copyWith(
              color: cream.withValues(alpha: 0.78),
            ),
          ),
        ),
        const SizedBox(width: GinkgoSpacing.sm),
        Text(
          '提醒线 ¥30.00',
          style: GinkgoTypography.caption.copyWith(
            fontWeight: FontWeight.w500,
            fontFeatures: GinkgoTypography.tabularDigits,
            color: cream.withValues(alpha: 0.86),
          ),
        ),
      ],
    );

    final cardSurface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(GinkgoRadii.sheet),
        boxShadow: dark
            ? null
            : const [
                BoxShadow(
                  color: _lightShadowTint,
                  blurRadius: _shadowBlur,
                  offset: Offset(0, _shadowOffsetY),
                ),
                BoxShadow(
                  color: _ambientShadow,
                  blurRadius: _ambientBlur,
                  offset: Offset(0, _ambientOffsetY),
                ),
              ],
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(GinkgoRadii.sheet),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _CampusPassArtPainter(
                    start: start,
                    mid: mid,
                    end: end,
                    cream: cream,
                    warmGlow: warmGlow,
                    dark: dark,
                    revealed: revealed,
                    lowBalance: lowBalance,
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: GinkgoLayout.walletCardMinHeight,
              ),
              child: Padding(
                padding: GinkgoSpacing.edgeInsetsWalletCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    topBar,
                    const SizedBox(height: GinkgoSpacing.xl),
                    balanceSection,
                    const SizedBox(height: GinkgoSpacing.lg),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        bottomDivider,
                        const SizedBox(height: GinkgoSpacing.sm),
                        bottomStrip,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      hint: revealed ? '双击隐藏金额' : '双击显示金额',
      child: ExcludeSemantics(
        child: PressFeedback(
          child: CupertinoButton(
            key: const Key('campus-card-surface'),
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            onPressed: onToggleVisibility,
            child: cardSurface,
          ),
        ),
      ),
    );
  }
}

class _CampusPassArtPainter extends CustomPainter {
  const _CampusPassArtPainter({
    required this.start,
    required this.mid,
    required this.end,
    required this.cream,
    required this.warmGlow,
    required this.dark,
    required this.revealed,
    required this.lowBalance,
  });

  final Color start;
  final Color mid;
  final Color end;
  final Color cream;
  final Color warmGlow;
  final bool dark;
  final bool revealed;
  final bool lowBalance;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, mid, end],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Soft top-left satin highlight.
    final sheenCenter = Offset(size.width * 0.18, size.height * 0.12);
    final sheenRadius = size.width * 0.85;
    final sheenPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          cream.withValues(alpha: dark ? 0.06 : 0.13),
          cream.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: sheenCenter, radius: sheenRadius));
    canvas.drawRect(rect, sheenPaint);

    if (lowBalance && revealed) {
      final glowCenter = Offset(size.width * 0.90, size.height * 0.15);
      final glowRadius = size.width * 0.65;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            warmGlow.withValues(alpha: dark ? 0.18 : 0.22),
            warmGlow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
      canvas.drawRect(rect, glowPaint);
    }

    // Concentric geometric security curves in the lower-right corner.
    final ringCenter = Offset(size.width * 0.84, size.height * 0.80);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = cream.withValues(alpha: revealed ? 0.08 : 0.05);
    for (final radius in const [68.0, 96.0, 126.0]) {
      canvas.drawCircle(ringCenter, radius, ringPaint);
    }

    // Translucent botanical Ginkgo fan-leaf watermark matching app identity.
    canvas.save();
    canvas.translate(size.width * 0.84, size.height * 0.78);
    canvas.rotate(-0.24);
    const leafSpan = 160.0;
    canvas.translate(-leafSpan / 2, -leafSpan / 2);
    canvas.scale(leafSpan / 48.0);

    final leafPath = _ginkgoLeafPath();
    final veinPath = _ginkgoVeinPath();

    final leafFill = Paint()
      ..style = PaintingStyle.fill
      ..color = cream.withValues(alpha: revealed ? 0.08 : 0.05);
    canvas.drawPath(leafPath, leafFill);

    final leafOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = cream.withValues(alpha: revealed ? 0.16 : 0.10);
    canvas.drawPath(leafPath, leafOutline);

    final veinStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round
      ..color = cream.withValues(alpha: revealed ? 0.12 : 0.07);
    canvas.drawPath(veinPath, veinStroke);
    canvas.restore();

    // Directional bevel highlight inside card boundary.
    final bevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = GinkgoLayout.walletCardBorderWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          CupertinoColors.white.withValues(alpha: dark ? 0.18 : 0.28),
          CupertinoColors.white.withValues(alpha: 0.03),
        ],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.4),
        const Radius.circular(GinkgoRadii.sheet),
      ),
      bevelPaint,
    );
  }

  static Path _ginkgoLeafPath() => Path()
    ..moveTo(25, 35)
    ..cubicTo(24, 31, 23, 27, 23, 22)
    ..moveTo(23, 27)
    ..cubicTo(18, 26, 11, 23, 9, 18)
    ..cubicTo(10, 12, 17, 8, 22, 12)
    ..lineTo(24, 19)
    ..lineTo(26, 12)
    ..cubicTo(31, 9, 38, 13, 39, 19)
    ..cubicTo(36, 24, 29, 27, 24, 27);

  static Path _ginkgoVeinPath() => Path()
    ..moveTo(12, 17)
    ..lineTo(23, 26)
    ..moveTo(18, 14)
    ..lineTo(24, 26)
    ..moveTo(30, 17)
    ..lineTo(18, 26)
    ..moveTo(36, 14)
    ..lineTo(30, 26);

  @override
  bool shouldRepaint(covariant _CampusPassArtPainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.mid != mid ||
      oldDelegate.end != end ||
      oldDelegate.dark != dark ||
      oldDelegate.revealed != revealed ||
      oldDelegate.lowBalance != lowBalance;
}
