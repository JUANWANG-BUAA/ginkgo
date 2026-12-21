import 'package:flutter/cupertino.dart';

/// Motion tokens respecting system accessibility reduce-motion settings.
abstract final class GinkgoMotion {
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
  static const Curve pressReturn = swiftSpring;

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
