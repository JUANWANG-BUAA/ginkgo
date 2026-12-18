import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

/// Standard test viewport presets matching mobile, narrow-accessibility, and desktop breakpoints.
abstract final class GinkgoTestViewports {
  static const Size compactPhone = Size(320, 760);
  static const Size standardPhone = Size(390, 844);
  static const Size largePhone = Size(430, 932);
  static const Size desktop = Size(1280, 900);
}

/// Configures the test window size and pixel ratio with automatic teardown restoration.
void configureTestViewport(
  WidgetTester tester, {
  Size size = GinkgoTestViewports.standardPhone,
  double devicePixelRatio = 1.0,
}) {
  tester.view.physicalSize = Size(
    size.width * devicePixelRatio,
    size.height * devicePixelRatio,
  );
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Mounts a page inside [ginkgoApp] with configurable theme, text scale, and reduced motion.
Future<AppPreferences> pumpGinkgoPage(
  WidgetTester tester, {
  required Widget home,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  bool reduceMotion = false,
  Size viewport = GinkgoTestViewports.standardPhone,
  double devicePixelRatio = 1.0,
}) async {
  configureTestViewport(
    tester,
    size: viewport,
    devicePixelRatio: devicePixelRatio,
  );
  final preferences = AppPreferences(writer: (_) async {});
  addTearDown(preferences.dispose);
  if (textScale != 1.0 || reduceMotion) {
    await preferences.update(textSize: textScale, reduceMotion: reduceMotion);
  }
  await tester.pumpWidget(
    ginkgoApp(
      brightness: brightness,
      preferences: preferences,
      home: home,
    ),
  );
  return preferences;
}

double _relativeLuminance(Color color) {
  double linearize(double channel) => channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  final r = linearize(color.r);
  final g = linearize(color.g);
  final b = linearize(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Walks every rendered [RichText] in the widget tree and verifies that dark-mode
/// pages do not leak unresolved [CupertinoDynamicColor] or black-on-dark-surface text.
///
/// Catches regressions where a `GinkgoTypography.*` TextStyle (`inherit: false`)
/// is passed directly to `Text(...)` without `.copyWith(color: ...resolveFrom(context))`.
/// Note: `CupertinoDynamicColor.resolveFrom(context)` returns a `CupertinoDynamicColor`
/// whose effective RGB channels hold the resolved dark color (`resolved by: <widget>`),
/// whereas an unresolved label keeps light-mode black (`r=0, g=0, b=0`, `resolved by: UNRESOLVED`).
void expectDarkModeTextResolved(WidgetTester tester, {required String page}) {
  final offenders = <String>[];
  void inspectSpan(InlineSpan span, TextStyle? inherited) {
    if (span is TextSpan) {
      final effective = inherited?.merge(span.style) ?? span.style;
      final text = span.text?.trim() ?? '';
      if (text.isNotEmpty) {
        final color = effective?.color;
        if (color != null && color.a > 0.2) {
          final lum = _relativeLuminance(color);
          if (color is CupertinoDynamicColor) {
            final isUnresolved = color.toString().contains(
              'resolved by: UNRESOLVED',
            );
            if (isUnresolved && lum < 0.05) {
              offenders.add(
                'unresolved dark-mode CupertinoDynamicColor (lum=${lum.toStringAsFixed(4)}) on "$text" ($color)',
              );
            }
          } else if (color.a > 0.5 && lum < 0.015) {
            offenders.add(
              'hardcoded near-black text in dark mode (lum=${lum.toStringAsFixed(4)}) on "$text" ($color)',
            );
          }
        }
      }
      final children = span.children;
      if (children != null) {
        for (final child in children) {
          inspectSpan(child, effective);
        }
      }
    }
  }

  for (final element in find.byType(RichText).evaluate()) {
    final rich = element.widget as RichText;
    // Skip icon-font glyphs (CupertinoIcons) which use private-use code points.
    final plain = rich.text.toPlainText().trim();
    if (plain.isEmpty ||
        plain.runes.every((r) => r >= 0xE000 && r <= 0xF8FF)) {
      continue;
    }
    inspectSpan(rich.text, null);
  }

  expect(
    offenders,
    isEmpty,
    reason: 'Dark mode text resolution failed on $page:\n${offenders.join('\n')}',
  );
}

/// Runs Flutter's official accessibility guidelines on the currently mounted tree.
Future<void> expectMeetsFlutterAccessibilityGuidelines(
  WidgetTester tester, {
  bool checkTapTargets = true,
  bool checkLabeledTapTargets = true,
}) async {
  final handle = tester.ensureSemantics();
  try {
    if (checkTapTargets) {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    if (checkLabeledTapTargets) {
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
  } finally {
    handle.dispose();
  }
}
