import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';

/// Branded hero mark, title, and tagline shown at the top of the sign-in form.
class LoginBrandHeader extends StatelessWidget {
  const LoginBrandHeader({super.key, required this.tallViewport});

  final bool tallViewport;

  static const double _badgeSize = 84.0;
  static const double _markSize = 52.0;
  static const double _compactMarkSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final desktopCompact = AppleDesign.desktop(context) && !tallViewport;
    final badgeSize = desktopCompact
        ? GinkgoLayout.desktopLoginCompactBadgeSize
        : _badgeSize;
    final markSize = desktopCompact ? _compactMarkSize : _markSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: tallViewport
              ? GinkgoSpacing.touchTarget
              : (desktopCompact
                    ? GinkgoSpacing.xs
                    : GinkgoSpacing.sm),
        ),
        Center(
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: GinkgoColors.accent.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(GinkgoRadii.sheet),
            ),
            child: Center(
              child: GinkgoMark(
                key: const Key('login-mark'),
                size: markSize,
                color: GinkgoColors.accent,
                veinColor: GinkgoColors.accentSubtle,
              ),
            ),
          ),
        ),
        SizedBox(
          height: desktopCompact ? GinkgoSpacing.md : GinkgoSpacing.xl,
        ),
        const Text(
          'Ginkgo',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: GinkgoTypography.metricProminentSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: GinkgoSpacing.sm),
        Text(
          '让校园生活井然有序',
          textAlign: TextAlign.center,
          style: GinkgoTypography.bodyCondensed.copyWith(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
        ),
        SizedBox(
          height: desktopCompact ? GinkgoSpacing.lg : GinkgoSpacing.xxl,
        ),
      ],
    );
  }
}
