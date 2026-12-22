import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// Transition preset for [GinkgoStateSwitcher].
enum GinkgoSwitchStyle { fadeLift, scaleFade, fade }

/// Smooth state/tab content switcher with Apple-grade decelerate curves,
/// reduce-motion support, and exiting-child semantics/pointer isolation.
class GinkgoStateSwitcher extends StatelessWidget {
  const GinkgoStateSwitcher({
    super.key,
    required this.child,
    this.duration = GinkgoMotion.standard,
    this.style = GinkgoSwitchStyle.fadeLift,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final GinkgoSwitchStyle style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final resolved = GinkgoMotion.resolve(context, duration);
    if (resolved == Duration.zero) return child;
    return AnimatedSwitcher(
      duration: resolved,
      reverseDuration: GinkgoMotion.micro,
      switchInCurve: GinkgoMotion.glide,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: alignment,
        children: [
          for (final prev in previousChildren)
            ExcludeFocus(
              child: IgnorePointer(child: ExcludeSemantics(child: prev)),
            ),
          ?currentChild,
        ],
      ),
      transitionBuilder: (widget, animation) {
        final fade = FadeTransition(opacity: animation, child: widget);
        return switch (style) {
          GinkgoSwitchStyle.fade => fade,
          GinkgoSwitchStyle.scaleFade => ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
            child: fade,
          ),
          GinkgoSwitchStyle.fadeLift => AnimatedBuilder(
            animation: animation,
            child: fade,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, (1 - animation.value) * 8),
              child: child,
            ),
          ),
        };
      },
      child: child,
    );
  }
}

/// Directional horizontal slide + fade transition for directory drill-in/back
/// and paged previews. Positive [direction] slides forward; negative slides back.
class GinkgoDirectionalSlide extends StatelessWidget {
  const GinkgoDirectionalSlide({
    super.key,
    required this.child,
    this.direction = 1,
    this.duration = GinkgoMotion.standard,
  });

  final Widget child;
  final int direction;
  final Duration duration;

  static const double _slideFraction = 0.045;

  @override
  Widget build(BuildContext context) {
    final resolved = GinkgoMotion.resolve(context, duration);
    if (resolved == Duration.zero) return child;
    final sign = direction >= 0 ? 1.0 : -1.0;
    return RepaintBoundary(
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: resolved,
          reverseDuration: GinkgoMotion.micro,
          switchInCurve: GinkgoMotion.glide,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.topCenter,
            children: [
              for (final prev in previousChildren)
                ExcludeFocus(
                  child: IgnorePointer(child: ExcludeSemantics(child: prev)),
                ),
              ?currentChild,
            ],
          ),
          transitionBuilder: (widget, animation) {
            final isIncoming = widget.key == child.key;
            final beginOffset = Offset(
              isIncoming ? sign * _slideFraction : -sign * _slideFraction * 0.6,
              0,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: beginOffset,
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(opacity: animation, child: widget),
            );
          },
          child: child,
        ),
      ),
    );
  }
}

/// Smooth expand/collapse + fade container for banners, disclosures, toasts,
/// and collapsible panels. Collapses cleanly to zero height when hidden.
class GinkgoReveal extends StatelessWidget {
  const GinkgoReveal({
    super.key,
    required this.visible,
    required this.child,
    this.duration = GinkgoMotion.standard,
    this.alignment = Alignment.topCenter,
  });

  final bool visible;
  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final resolved = GinkgoMotion.resolve(context, duration);
    if (resolved == Duration.zero) {
      return visible ? child : const SizedBox.shrink();
    }
    return ClipRect(
      child: AnimatedSize(
        duration: resolved,
        curve: GinkgoMotion.spring,
        alignment: alignment,
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: GinkgoMotion.micro,
          curve: GinkgoMotion.decelerate,
          child: visible ? child : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Keep the current rows painted until the disclosure has folded shut.
/// Build from the latest data throughout, without retaining a stale subtree.
class GinkgoDisclosure extends StatelessWidget {
  const GinkgoDisclosure({
    super.key,
    required this.expanded,
    required this.builder,
  });

  final bool expanded;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final target = expanded ? 1.0 : 0.0;
    if (GinkgoMotion.isReducedMotion(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return expanded ? Builder(builder: builder) : const SizedBox.shrink();
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: expanded ? GinkgoMotion.tab : GinkgoMotion.smooth,
      curve: GinkgoMotion.disclosure,
      child: Builder(builder: builder),
      builder: (context, t, child) {
        if (t == 0 && !expanded) return const SizedBox.shrink();
        return ExcludeFocus(
          excluding: !expanded,
          child: ExcludeSemantics(
            excluding: !expanded,
            child: IgnorePointer(
              ignoring: !expanded,
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: t,
                  child: Opacity(
                    opacity: Curves.easeOut.transform(t),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Animated chevron / directional icon rotation for expandable sections and
/// sort indicators.
class GinkgoRotateChevron extends StatelessWidget {
  const GinkgoRotateChevron({
    super.key,
    required this.rotated,
    this.icon = CupertinoIcons.chevron_right,
    this.rotatedTurns = 0.25,
    this.restTurns = 0.0,
    this.size = GinkgoIconTokens.glyphXs,
    this.color,
  });

  final bool rotated;
  final IconData icon;
  final double rotatedTurns;
  final double restTurns;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ?? CupertinoColors.tertiaryLabel.resolveFrom(context);
    return AnimatedRotation(
      turns: rotated ? rotatedTurns : restTurns,
      duration: GinkgoMotion.resolve(context, GinkgoMotion.standard),
      curve: GinkgoMotion.glide,
      child: Icon(icon, size: size, color: resolvedColor),
    );
  }
}

/// Shows a desktop modal dialog with a crisp native-style scale + fade curve
/// (`0.96 -> 1.0`, 180ms) while respecting reduced motion and Escape dismissal.
Future<T?> showGinkgoDesktopDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String? barrierLabel,
}) {
  final reduced = GinkgoMotion.isReducedMotion(context);
  final duration = reduced ? Duration.zero : GinkgoMotion.smooth;
  return Navigator.of(context, rootNavigator: true).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel ?? '关闭对话框',
      barrierColor: CupertinoDynamicColor.resolve(
        kCupertinoModalBarrierColor,
        context,
      ),
      transitionDuration: duration,
      reverseTransitionDuration: reduced ? Duration.zero : GinkgoMotion.micro,
      pageBuilder: (dialogContext, _, _) => builder(dialogContext),
      transitionsBuilder: (dialogContext, animation, _, child) {
        if (GinkgoMotion.isReducedMotion(dialogContext)) return child;
        final curved = animation.drive(CurveTween(curve: GinkgoMotion.glide));
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}
