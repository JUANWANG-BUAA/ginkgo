import 'package:flutter/cupertino.dart';

/// Motion tokens respecting system accessibility reduce-motion settings.
abstract final class GinkgoMotion {
  // Touch feedback finishes the short downstroke even on a same-frame tap.
  static const Duration pressIn = Duration(milliseconds: 80);
  static const Duration release = Duration(milliseconds: 270);
  static const Duration tab = Duration(milliseconds: 280);
  static const Duration pane = Duration(milliseconds: 260);
  static const Curve disclosure = Cubic(0.32, 0.02, 0.18, 1);
  static const Curve glide = Cubic(0.22, 0.72, 0.24, 1);
  static const Curve rebound = Cubic(0.22, 1.38, 0.36, 1);

  // Semantic duration tiers
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration emphasize = Duration(milliseconds: 320);

  // Legacy duration aliases (kept for compatibility across existing callers)
  static const Duration snappy = micro;
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration smooth = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 300);

  // Curves - matching Apple HIG / native Spring & Decelerate feel
  static const Curve decelerate = Curves.easeOutCubic;
  static const Curve standardCurve = Cubic(0.25, 0.1, 0.25, 1.0);

  /// Crisp Apple ease-out spring curve with zero overshoot on layout/size.
  static const Curve spring = Cubic(0.22, 1.0, 0.36, 1.0);

  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve easeIn = Curves.easeIn;

  /// Soft tactile scale rebound with a small overshoot (scale-only, never size).
  static const Curve swiftSpring = Cubic(0.2, 0.9, 0.3, 1.08);
  static const Curve pressReturn = rebound;

  /// Monotonic easing for content resizing.
  static const Curve gentleSpring = Curves.decelerate;

  static Duration resolve(BuildContext context, Duration base) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;

  static Duration duration(BuildContext context, int milliseconds) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: milliseconds);

  static bool isReducedMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Returns animation with reduce motion awareness
  static Animation<T> withAccessibility<T>(
    BuildContext context,
    Animation<T> animation,
  ) {
    if (isReducedMotion(context)) {
      return AlwaysStoppedAnimation(animation.value);
    }
    return animation;
  }
}
