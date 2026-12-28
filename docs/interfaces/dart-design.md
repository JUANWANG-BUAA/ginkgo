# 设计系统（flutter/lib/design）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
token 层与视觉常量。

## 目录

- [design/apple_design.dart](#designappledesigndart) (1)
- [design/ginkgo_theme.dart](#designginkgothemedart) (1)
- [design/tokens/buttons.dart](#designtokensbuttonsdart) (4)
- [design/tokens/colors.dart](#designtokenscolorsdart) (1)
- [design/tokens/components.dart](#designtokenscomponentsdart) (4)
- [design/tokens/elevation.dart](#designtokenselevationdart) (1)
- [design/tokens/layout.dart](#designtokenslayoutdart) (1)
- [design/tokens/motion.dart](#designtokensmotiondart) (1)
- [design/tokens/opacity.dart](#designtokensopacitydart) (1)
- [design/tokens/radii.dart](#designtokensradiidart) (1)
- [design/tokens/spacing.dart](#designtokensspacingdart) (1)
- [design/tokens/typography.dart](#designtokenstypographydart) (1)

## design/apple_design.dart

- `abstract final class AppleDesign` — Product values measured against the repository's iOS 27 reference capture.
  <sub>class · design/apple_design.dart:14</sub>
    - `static const groupRadius = GinkgoRadii.group;`  <sub>:15</sub>
    - `static const rowHeight = GinkgoLayout.rowHeight;`  <sub>:16</sub>
    - `static const pageInset = GinkgoSpacing.pageInset;`  <sub>:17</sub>
    - `static bool desktop(BuildContext context) => …`  <sub>:19</sub>
    - `static double panelRadius(BuildContext context) => …`  <sub>:21</sub>
    - `static const accent = GinkgoColors.accent;`  <sub>:24</sub>
    - `static const resourceBlue = GinkgoColors.resourceBlue;`  <sub>:25</sub>
    - `static const resourcePurple = GinkgoColors.resourcePurple;`  <sub>:26</sub>
    - `static const resourceTeal = GinkgoColors.resourceTeal;`  <sub>:27</sub>
    - `static const statusSuccess = GinkgoColors.statusSuccess;`  <sub>:31</sub>
    - `static const statusPending = GinkgoColors.statusPending;`  <sub>:32</sub>
    - `static const statusUncertain = GinkgoColors.statusUncertain;`  <sub>:33</sub>
    - `static const statusDanger = GinkgoColors.statusDanger;`  <sub>:34</sub>
    - `static const statusInactive = GinkgoColors.statusInactive;`  <sub>:35</sub>
    - `static const font = GinkgoTypography.font;`  <sub>:37</sub>
    - `static const fallback = GinkgoTypography.fallback;`  <sub>:38</sub>
    - `static const body = GinkgoTypography.body;`  <sub>:39</sub>
    - `static const bodyCondensedSize = GinkgoTypography.bodyCondensedSize;`  <sub>:40</sub>
    - `static const calloutSize = GinkgoTypography.calloutSize;`  <sub>:41</sub>
    - `static const bodyCondensed = GinkgoTypography.bodyCondensed;`  <sub>:42</sub>
    - `static const callout = GinkgoTypography.callout;`  <sub>:43</sub>
    - `static const subheadline = GinkgoTypography.subheadline;`  <sub>:44</sub>
    - `static const footnote = GinkgoTypography.footnote;`  <sub>:45</sub>
    - `static const caption = GinkgoTypography.caption;`  <sub>:46</sub>
    - `static const caption2 = GinkgoTypography.caption2;`  <sub>:47</sub>
    - `static const largeTitle = GinkgoTypography.largeTitle;`  <sub>:50</sub>
    - `static const title = GinkgoTypography.title;`  <sub>:51</sub>
    - `static const title2 = GinkgoTypography.title2;`  <sub>:52</sub>
    - `static const headline = GinkgoTypography.headline;`  <sub>:53</sub>
    - `static Duration duration(BuildContext context, int milliseconds) => …`  <sub>:55</sub>

## design/ginkgo_theme.dart

- `CupertinoThemeData ginkgoTheme([ Brightness? brightness, Color accent = GinkgoColors.accent, ]) => …`
  <sub>function · design/ginkgo_theme.dart:18</sub>

## design/tokens/buttons.dart

- `enum GinkgoButtonVariant { primary, tinted, subtle, ghost, destructive }` — Visual prominence levels for [GinkgoActionButton].
  <sub>enum · design/tokens/buttons.dart:10</sub>
- `enum GinkgoIconButtonVariant { tonal, ghost }` — Visual styles for [GinkgoIconButton].
  <sub>enum · design/tokens/buttons.dart:13</sub>
- `class GinkgoButtonStyleSpec` — Resolved visual decoration and foreground for an interactive button state.
  <sub>class · design/tokens/buttons.dart:16</sub>
    - `const GinkgoButtonStyleSpec({ required this.decoration, required this.foreground, required this.useLightSpinner, this.focusRingColor, });`  <sub>:17</sub>
- `abstract final class GinkgoButtonRecipes` — Calibrated button surface, specular gradient, hairline border, shadow,
  <sub>class · design/tokens/buttons.dart:32</sub>
    - `static const double compactHeight = 36.0;`  <sub>:33</sub>
    - `static const double standardHeight = 42.0;`  <sub>:34</sub>
    - `static const double iconPlateSize = 36.0;`  <sub>:35</sub>
    - `static const double iconGlyphSize = 18.0;`  <sub>:36</sub>
    - `static const double glyphCompact = 15.0;`  <sub>:37</sub>
    - `static const double glyphStandard = 16.0;`  <sub>:38</sub>
    - `static const double spinnerSize = 16.0;`  <sub>:39</sub>
    - `static const double spinnerSizeProminent = 17.0;`  <sub>:40</sub>
    - `static const double focusRingWidth = 2.0;`  <sub>:41</sub>
    - `static const double focusRingSpread = 1.5;`  <sub>:42</sub>
    - `static const double pressedScaleDefault = 0.97;`  <sub>:43</sub>
    - `static const double pressedScaleIcon = 0.93;`  <sub>:44</sub>
    - `static const EdgeInsets paddingCompact = EdgeInsets.symmetric( horizontal: 13, vertical: 7, );`  <sub>:46</sub>
    - `static const EdgeInsets paddingStandard = EdgeInsets.symmetric( horizontal: 18, vertical: 10, );`  <sub>:50</sub>
    - `static const EdgeInsets paddingGhostCompact = EdgeInsets.symmetric( horizontal: 10, vertical: 7, );`  <sub>:54</sub>
    - `static const EdgeInsets paddingGhostStandard = EdgeInsets.symmetric( horizontal: 14, vertical: 10, );`  <sub>:58</sub>
    - `static const EdgeInsets paddingPill = EdgeInsets.symmetric( horizontal: 13, vertical: 7, );`  <sub>:62</sub>
    - `static const EdgeInsets paddingFocusInset = EdgeInsets.all(2);`  <sub>:66</sub>
    - `static GinkgoButtonStyleSpec resolve( BuildContext context, { required GinkgoButtonVariant variant, required double radius, required bool enabled, required bool hovered, required bool pressed, required bool focused, required bool selected, Color? tint, }) {…}`  <sub>:91</sub>
    - `static GinkgoButtonStyleSpec resolveIconButton( BuildContext context, { required GinkgoIconButtonVariant variant, required bool circular, required bool enabled, required bool hovered, required bool pressed, required bool focused, Color? tint, }) {…}`  <sub>:309</sub>
    - `static BoxDecoration segmentedTrackDecoration(BuildContext context) {…}` — Hairline outer border for [GinkgoSegmentedControl].  <sub>:420</sub>
    - `static BoxDecoration desktopModalDecoration( BuildContext context, { required double radius, }) {…}` — Desktop modal dialog elevated card decoration.  <sub>:437</sub>

## design/tokens/colors.dart

- `abstract final class GinkgoColors` — Semantic colors for Ginkgo across light and dark brightness modes.
  <sub>class · design/tokens/colors.dart:5</sub>
    - `static const accent = CupertinoDynamicColor.withBrightness( color: Color(0xff15803d), darkColor: Color(0xff47bd6b), );`  <sub>:8</sub>
    - `static const accentSubtle = CupertinoDynamicColor.withBrightness( color: Color(0x1a15803d), darkColor: Color(0x2447bd6b), );`  <sub>:13</sub>
    - `static const secondaryGroupedBackground = CupertinoColors.secondarySystemGroupedBackground;`  <sub>:19</sub>
    - `static const tertiarySystemFill = CupertinoColors.tertiarySystemFill;`  <sub>:21</sub>
    - `static const separator = CupertinoColors.separator;`  <sub>:24</sub>
    - `static const label = CupertinoColors.label;`  <sub>:27</sub>
    - `static const secondaryLabel = CupertinoColors.secondaryLabel;`  <sub>:28</sub>
    - `static const tertiaryLabel = CupertinoColors.tertiaryLabel;`  <sub>:29</sub>
    - `static const statusSuccess = CupertinoDynamicColor.withBrightness( color: Color(0xff125a2d), darkColor: Color(0xff72d991), );`  <sub>:33</sub>
    - `static const statusPending = CupertinoDynamicColor.withBrightness( color: Color(0xff713900), darkColor: Color(0xffffbd70), );`  <sub>:38</sub>
    - `static const statusDanger = CupertinoDynamicColor.withBrightness( color: Color(0xff982020), darkColor: Color(0xffffaaa4), );`  <sub>:43</sub>
    - `static const statusUncertain = CupertinoDynamicColor.withBrightness( color: Color(0xff4a4f58), darkColor: Color(0xffc4c8d0), );`  <sub>:48</sub>
    - `static const statusInactive = statusUncertain;`  <sub>:53</sub>
    - `static const courseForest = CupertinoDynamicColor.withBrightness( color: Color(0xff10483e), darkColor: Color(0xff103930), );`  <sub>:56</sub>
    - `static const courseJade = CupertinoDynamicColor.withBrightness( color: Color(0xff296e59), darkColor: Color(0xff205443), );`  <sub>:60</sub>
    - `static const courseMint = Color(0xffd4f5e2);`  <sub>:64</sub>
    - `static const courseGold = Color(0xffffdf8a);`  <sub>:65</sub>
    - `static const resourceBlue = CupertinoDynamicColor.withBrightness( color: Color(0xff0066cc), darkColor: Color(0xff69adff), );`  <sub>:68</sub>
    - `static const resourcePurple = CupertinoDynamicColor.withBrightness( color: Color(0xff7446b8), darkColor: Color(0xffcfadff), );`  <sub>:73</sub>
    - `static const resourceTeal = CupertinoDynamicColor.withBrightness( color: Color(0xff08777c), darkColor: Color(0xff66d9df), );`  <sub>:78</sub>
    - `static const connectionOnline = Color(0xff34c759);`  <sub>:83</sub>
    - `static const connectionOffline = CupertinoColors.systemOrange;`  <sub>:84</sub>
    - `static const brandSurface = CupertinoDynamicColor.withBrightness( color: Color(0xffe5e4d8), darkColor: Color(0xff1e2d22), );`  <sub>:87</sub>
    - `static const brandBorder = CupertinoDynamicColor.withBrightness( color: Color(0xff7d8d76), darkColor: Color(0xff44604a), );`  <sub>:91</sub>
    - `static const walletCardStart = CupertinoDynamicColor.withBrightness( color: Color(0xff134e2b), darkColor: Color(0xff0d2417), );`  <sub>:97</sub>
    - `static const walletCardMid = CupertinoDynamicColor.withBrightness( color: Color(0xff15803d), darkColor: Color(0xff143a26), );`  <sub>:101</sub>
    - `static const walletCardEnd = CupertinoDynamicColor.withBrightness( color: Color(0xff1c6e42), darkColor: Color(0xff194b30), );`  <sub>:105</sub>
    - `static const walletCardMaskedStart = CupertinoDynamicColor.withBrightness( color: Color(0xff1b4332), darkColor: Color(0xff0f2018), );`  <sub>:109</sub>
    - `static const walletCardMaskedEnd = CupertinoDynamicColor.withBrightness( color: Color(0xff23533d), darkColor: Color(0xff152b20), );`  <sub>:113</sub>
    - `static const walletCardWarmGlow = CupertinoDynamicColor.withBrightness( color: Color(0xffd97706), darkColor: Color(0xfff59e0b), );`  <sub>:117</sub>
    - `static const walletCardCream = Color(0xffe5e4d8);`  <sub>:121</sub>

## design/tokens/components.dart

- `abstract final class GinkgoSurfaceTokens` — Semantic surface, border, and depth tokens shared by every card and grouped
  <sub>class · design/tokens/components.dart:12</sub>
    - `static const double borderWidth = GinkgoSpacing.hairline;`  <sub>:13</sub>
    - `static const double accentStripeWidth = 3.5;`  <sub>:14</sub>
    - `static const double accentStripeRadius = 2.0;`  <sub>:15</sub>
    - `static const double timelineWidth = 64.0;`  <sub>:16</sub>
    - `static double cardRadius(BuildContext context) => …`  <sub>:18</sub>
    - `static const double innerCardRadius = GinkgoRadii.panel;`  <sub>:21</sub>
    - `static Color dividerColor(BuildContext context) {…}`  <sub>:23</sub>
    - `static Color borderColor( BuildContext context, { Color? accent, bool emphasized = false, }) {…}`  <sub>:30</sub>
    - `static Color surfaceFill( BuildContext context, { Color? accent, bool tinted = false, }) {…}`  <sub>:47</sub>
    - `static List<BoxShadow>? cardShadow( BuildContext context, { Color? accent, bool elevated = true, }) {…}`  <sub>:62</sub>
    - `static BoxDecoration cardDecoration( BuildContext context, { double? radius, Color? accent, bool tinted = false, bool emphasized = false, bool elevated = true, }) => …`  <sub>:82</sub>
- `abstract final class GinkgoIconTokens` — Canonical icon container tiers so icons across headers, sections, list rows,
  <sub>class · design/tokens/components.dart:102</sub>
    - `static const double sm = 26.0;`  <sub>:103</sub>
    - `static const double md = 36.0;`  <sub>:104</sub>
    - `static const double lg = 44.0;`  <sub>:105</sub>
    - `static const double glyphXs = 12.0;`  <sub>:107</sub>
    - `static const double glyphSm = 14.0;`  <sub>:108</sub>
    - `static const double glyphMd = 18.0;`  <sub>:109</sub>
    - `static const double glyphLg = 22.0;`  <sub>:110</sub>
    - `static const double chevron = 14.0;`  <sub>:111</sub>
    - `static double tileRadius(double size) {…}`  <sub>:113</sub>
- `abstract final class GinkgoBadgeTokens` — Unified pill / status badge tokens: capsule shape, calibrated tint wash,
  <sub>class · design/tokens/components.dart:122</sub>
    - `static const double radius = GinkgoRadii.pill;`  <sub>:123</sub>
    - `static double fillAlpha(bool dark) => …`  <sub>:125</sub>
    - `static double borderAlpha(bool dark) => …`  <sub>:126</sub>
- `abstract final class GinkgoButtonTokens` — Unified action button & interactive chip tokens.
  <sub>class · design/tokens/components.dart:130</sub>
    - `static const Size minTarget = Size(48, 48);`  <sub>:131</sub>
    - `static const double chipRadius = GinkgoRadii.pill;`  <sub>:132</sub>
    - `static const double actionRadius = GinkgoRadii.compact;`  <sub>:133</sub>
    - `static const EdgeInsets paddingCompact = EdgeInsets.symmetric( horizontal: GinkgoSpacing.md, vertical: GinkgoSpacing.sm, );`  <sub>:135</sub>
    - `static const EdgeInsets paddingStandard = EdgeInsets.symmetric( horizontal: GinkgoSpacing.base, vertical: GinkgoSpacing.md, );`  <sub>:139</sub>
    - `static double tintedFillAlpha(bool dark, {bool selected = false}) => …`  <sub>:144</sub>
    - `static double subtleFillAlpha(bool dark, {bool selected = false}) => …`  <sub>:148</sub>

## design/tokens/elevation.dart

- `abstract final class GinkgoElevation` — Shadow specifications matching Apple design language precision.
  <sub>class · design/tokens/elevation.dart:5</sub>
    - `static const List<BoxShadow> none = [];` — No elevation - flat surface  <sub>:7</sub>
    - `static const List<BoxShadow> xs = [ BoxShadow(color: Color(0x0a000000), blurRadius: 2, offset: Offset(0, 1)), ];` — 1pt elevation - subtle depth for interactive elements  <sub>:10</sub>
    - `static const List<BoxShadow> sm = [ BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2)), ];` — 2pt elevation - slight floating effect  <sub>:15</sub>
    - `static const List<BoxShadow> md = [ BoxShadow(color: Color(0x1a000000), blurRadius: 8, offset: Offset(0, 4)), ];` — 4pt elevation - standard floating card  <sub>:20</sub>
    - `static const List<BoxShadow> lg = [ BoxShadow(color: Color(0x1f000000), blurRadius: 12, offset: Offset(0, 6)), ];` — 8pt elevation - emphasized floating surface  <sub>:25</sub>
    - `static const List<BoxShadow> xl = [ BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 8)), ];` — 12pt elevation - high emphasis modal/sheet  <sub>:30</sub>
    - `static const List<BoxShadow> xxl = [ BoxShadow(color: Color(0x2d000000), blurRadius: 24, offset: Offset(0, 12)), ];` — 16pt elevation - modal dialogs and top-level content  <sub>:35</sub>

## design/tokens/layout.dart

- `abstract final class GinkgoLayout` — Layout breakpoints and structural dimensions.
  <sub>class · design/tokens/layout.dart:7</sub>
    - `static const double desktopBreakpoint = 760.0;`  <sub>:9</sub>
    - `static const double desktopSidebarWidth = 228.0;`  <sub>:12</sub>
    - `static const double desktopWindowControlsWidth = 80.0;`  <sub>:13</sub>
    - `static const double desktopSidebarCollapsedWidth = 0.0;`  <sub>:14</sub>
    - `static const double desktopBrandBadgeSize = 34.0;`  <sub>:15</sub>
    - `static const double desktopAboutBadgeSize = 30.0;`  <sub>:16</sub>
    - `static const double desktopLoginCompactBadgeSize = 64.0;`  <sub>:17</sub>
    - `static const double rowHeight = 52.0;`  <sub>:20</sub>
    - `static const double desktopRowHeight = 40.0;`  <sub>:21</sub>
    - `static const double formMaxWidth = 420.0;`  <sub>:22</sub>
    - `static const double desktopContentMaxWidth = 960.0;`  <sub>:23</sub>
    - `static const double desktopWideContentMaxWidth = 1180.0;`  <sub>:24</sub>
    - `static const double desktopSplitBreakpoint = 840.0;`  <sub>:25</sub>
    - `static const double desktopDetailMinWidth = 420.0;`  <sub>:26</sub>
    - `static const double desktopAgendaMetaWidth = 220.0;`  <sub>:27</sub>
    - `static const double desktopAgendaSplitWidth = 460.0;`  <sub>:28</sub>
    - `static const double desktopMasterPaneWidth = 360.0;`  <sub>:29</sub>
    - `static const double desktopScheduleInspectorWidth = 320.0;`  <sub>:30</sub>
    - `static const double desktopTodaySideColumnWidth = 340.0;`  <sub>:31</sub>
    - `static const double desktopGradeScoreColWidth = 84.0;`  <sub>:32</sub>
    - `static const double desktopGradeCreditColWidth = 72.0;`  <sub>:33</sub>
    - `static const double desktopGradeTypeColWidth = 110.0;`  <sub>:34</sub>
    - `static const double desktopGradeCodeColWidth = 110.0;`  <sub>:35</sub>
    - `static const double desktopTableRowMinHeight = 44.0;`  <sub>:36</sub>
    - `static const double desktopPickerMaxWidth = 360.0;`  <sub>:37</sub>
    - `static const double desktopPickerMaxHeight = 440.0;`  <sub>:38</sub>
    - `static const double desktopCommandPaletteMaxWidth = 520.0;`  <sub>:39</sub>
    - `static const double desktopCommandPaletteMaxHeight = 464.0;`  <sub>:40</sub>
    - `static const double desktopDialogMaxWidth = 600.0;`  <sub>:41</sub>
    - `static const double desktopIconTileSize = 36.0;`  <sub>:42</sub>
    - `static const double desktopToolbarButtonWidth = 32.0;`  <sub>:43</sub>
    - `static const double desktopToolbarButtonHeight = 30.0;`  <sub>:44</sub>
    - `static const double desktopSidebarIndicatorWidth = 3.0;`  <sub>:45</sub>
    - `static const double desktopSidebarIndicatorHeight = 14.0;`  <sub>:46</sub>
    - `static const double desktopScrollbarThickness = 4.0;`  <sub>:47</sub>
    - `static const double walletCardMinHeight = 206.0;`  <sub>:48</sub>
    - `static const double walletCardDesktopMaxWidth = 400.0;`  <sub>:49</sub>
    - `static const double walletCardBorderWidth = 0.8;`  <sub>:50</sub>
    - `static bool isDesktop(BuildContext context) => …`  <sub>:53</sub>
    - `static bool isDesktopPlatform(BuildContext context) => …`  <sub>:56</sub>
    - `static double panelRadius(BuildContext context) => …`  <sub>:62</sub>

## design/tokens/motion.dart

- `abstract final class GinkgoMotion` — Motion tokens respecting system accessibility reduce-motion settings.
  <sub>class · design/tokens/motion.dart:4</sub>
    - `static const Duration pressIn = Duration(milliseconds: 80);`  <sub>:6</sub>
    - `static const Duration release = Duration(milliseconds: 270);`  <sub>:7</sub>
    - `static const Duration tab = Duration(milliseconds: 280);`  <sub>:8</sub>
    - `static const Duration pane = Duration(milliseconds: 260);`  <sub>:9</sub>
    - `static const Curve disclosure = Cubic(0.32, 0.02, 0.18, 1);`  <sub>:10</sub>
    - `static const Curve glide = Cubic(0.22, 0.72, 0.24, 1);`  <sub>:11</sub>
    - `static const Curve rebound = Cubic(0.22, 1.38, 0.36, 1);`  <sub>:12</sub>
    - `static const Duration micro = Duration(milliseconds: 120);`  <sub>:15</sub>
    - `static const Duration standard = Duration(milliseconds: 220);`  <sub>:16</sub>
    - `static const Duration emphasize = Duration(milliseconds: 320);`  <sub>:17</sub>
    - `static const Duration snappy = micro;`  <sub>:20</sub>
    - `static const Duration quick = Duration(milliseconds: 150);`  <sub>:21</sub>
    - `static const Duration normal = Duration(milliseconds: 180);`  <sub>:22</sub>
    - `static const Duration smooth = Duration(milliseconds: 240);`  <sub>:23</sub>
    - `static const Duration slow = Duration(milliseconds: 300);`  <sub>:24</sub>
    - `static const Curve decelerate = Curves.easeOutCubic;`  <sub>:27</sub>
    - `static const Curve standardCurve = Cubic(0.25, 0.1, 0.25, 1.0);`  <sub>:28</sub>
    - `static const Curve spring = Cubic(0.22, 1.0, 0.36, 1.0);` — Crisp Apple ease-out spring curve with zero overshoot on layout/size.  <sub>:31</sub>
    - `static const Curve easeOut = Curves.easeOut;`  <sub>:33</sub>
    - `static const Curve easeInOut = Curves.easeInOut;`  <sub>:34</sub>
    - `static const Curve easeIn = Curves.easeIn;`  <sub>:35</sub>
    - `static const Curve swiftSpring = Cubic(0.2, 0.9, 0.3, 1.08);` — Soft tactile scale rebound with a small overshoot (scale-only, never size).  <sub>:38</sub>
    - `static const Curve pressReturn = rebound;`  <sub>:39</sub>
    - `static const Curve gentleSpring = Curves.decelerate;` — Monotonic easing for content resizing.  <sub>:42</sub>
    - `static Duration resolve(BuildContext context, Duration base) => …`  <sub>:44</sub>
    - `static Duration duration(BuildContext context, int milliseconds) => …`  <sub>:47</sub>
    - `static bool isReducedMotion(BuildContext context) => …`  <sub>:52</sub>

## design/tokens/opacity.dart

- `abstract final class GinkgoOpacity` — Restrained tint levels for quiet navigation and selected controls.
  <sub>class · design/tokens/opacity.dart:2</sub>
    - `static const double iconTileLight = 0.06;`  <sub>:3</sub>
    - `static const double iconTileDark = 0.12;`  <sub>:4</sub>
    - `static const double selectedIconTileLight = 0.12;`  <sub>:5</sub>
    - `static const double selectedIconTileDark = 0.22;`  <sub>:6</sub>

## design/tokens/radii.dart

- `abstract final class GinkgoRadii` — Corner radius tokens using continuous Apple superellipse curves.
  <sub>class · design/tokens/radii.dart:4</sub>
    - `static const double micro = 2.0;`  <sub>:5</sub>
    - `static const double bar = 3.0;`  <sub>:6</sub>
    - `static const double badge = 7.0;`  <sub>:7</sub>
    - `static const double button = 8.0;`  <sub>:8</sub>
    - `static const double compact = 10.0;`  <sub>:9</sub>
    - `static const double desktopCard = 10.0;`  <sub>:10</sub>
    - `static const double panel = 12.0;`  <sub>:11</sub>
    - `static const double dialog = 18.0;`  <sub>:12</sub>
    - `static const double sheet = 24.0;`  <sub>:13</sub>
    - `static const double group = 16.0;` — Inset list groups stay softly rounded without making each section read as  <sub>:17</sub>
    - `static const double pill = 999.0;`  <sub>:18</sub>
    - `static final borderRadiusDialog = BorderRadius.circular(dialog);`  <sub>:20</sub>

## design/tokens/spacing.dart

- `abstract final class GinkgoSpacing` — 4pt / 8pt spatial layout scale matching Apple Human Interface Guidelines.
  <sub>class · design/tokens/spacing.dart:4</sub>
    - `static const double sm = 8.0;`  <sub>:5</sub>
    - `static const double md = 12.0;`  <sub>:6</sub>
    - `static const double base = 16.0;`  <sub>:7</sub>
    - `static const double xl = 24.0;`  <sub>:8</sub>
    - `static const double xxl = 32.0;`  <sub>:9</sub>
    - `static const edgeInsetsFocusRow = EdgeInsets.symmetric( horizontal: base, vertical: 14, );`  <sub>:11</sub>
    - `static const edgeInsetsFocusMargin = EdgeInsets.symmetric( horizontal: md, vertical: sm, );`  <sub>:15</sub>
    - `static const pageInset = 16.0;`  <sub>:21</sub>
    - `static const desktopPageInset = 24.0;`  <sub>:22</sub>
    - `static const edgeInsetsPage = EdgeInsets.symmetric(horizontal: pageInset);`  <sub>:24</sub>
    - `static const edgeInsetsDesktopPage = EdgeInsets.fromLTRB( desktopPageInset, 22, desktopPageInset, 6, );`  <sub>:25</sub>
    - `static const edgeInsetsDesktopHeader = EdgeInsets.fromLTRB( desktopPageInset, 14, desktopPageInset, 12, );`  <sub>:31</sub>
    - `static const edgeInsetsCard = EdgeInsets.all(base);`  <sub>:37</sub>
    - `static const edgeInsetsListTile = EdgeInsets.symmetric( horizontal: base, vertical: 10, );`  <sub>:38</sub>
    - `static const edgeInsetsDesktopListTile = EdgeInsets.symmetric( horizontal: 14, vertical: 7, );`  <sub>:42</sub>
    - `static const edgeInsetsDesktopSidebarItem = EdgeInsets.symmetric( horizontal: 10, vertical: 5, );`  <sub>:46</sub>
    - `static const edgeInsetsDesktopSidebarSearch = EdgeInsets.symmetric( horizontal: 10, vertical: 6, );`  <sub>:50</sub>
    - `static const edgeInsetsDesktopBrand = EdgeInsets.fromLTRB(12, 10, 12, 10);`  <sub>:54</sub>
    - `static const edgeInsetsDesktopPickerHeader = EdgeInsets.fromLTRB( 16, 12, 12, 10, );`  <sub>:55</sub>
    - `static const edgeInsetsDesktopPickerRow = EdgeInsets.symmetric( horizontal: 14, vertical: 8, );`  <sub>:61</sub>
    - `static const edgeInsetsDesktopBento = EdgeInsets.symmetric( horizontal: xl, vertical: md, );`  <sub>:65</sub>
    - `static const edgeInsetsDesktopTableHeader = EdgeInsets.symmetric( horizontal: base, vertical: sm, );`  <sub>:69</sub>
    - `static const edgeInsetsDesktopTableRow = EdgeInsets.symmetric( horizontal: base, vertical: md, );`  <sub>:73</sub>
    - `static const edgeInsetsDesktopInspector = EdgeInsets.all(base);`  <sub>:77</sub>
    - `static const edgeInsetsBadge = EdgeInsets.symmetric( horizontal: 8, vertical: 5, );`  <sub>:78</sub>
    - `static const edgeInsetsPickerAction = EdgeInsets.symmetric(horizontal: 12);`  <sub>:82</sub>
    - `static const edgeInsetsPickerCompactAction = EdgeInsets.symmetric( horizontal: 8, );`  <sub>:83</sub>
    - `static const edgeInsetsPickerTitle = EdgeInsets.only(top: 6);`  <sub>:86</sub>
    - `static const edgeInsetsSectionStart = EdgeInsets.only(top: 20);`  <sub>:87</sub>
    - `static const edgeInsetsDesktopSectionTitle = EdgeInsets.fromLTRB( base, 0, base, xs, );`  <sub>:88</sub>
    - `static EdgeInsets desktopCourse(double? artworkWidth) => …`  <sub>:94</sub>
    - `static const edgeInsetsDesktopSectionStart = EdgeInsets.only(top: 14);`  <sub>:100</sub>
    - `static const desktopTrafficLightInset = 32.0;`  <sub>:101</sub>
    - `static const desktopLoginTopGap = 16.0;`  <sub>:102</sub>
    - `static const desktopLoginViewportThreshold = 820.0;`  <sub>:103</sub>
    - `static const edgeInsetsStatusGlyphAlignment = EdgeInsets.only(top: 2);`  <sub>:104</sub>
    - `static const edgeInsetsBalanceHero = EdgeInsets.symmetric( horizontal: pageInset, vertical: 20, );`  <sub>:105</sub>
    - `static const edgeInsetsFact = EdgeInsets.symmetric( horizontal: 16, vertical: 13, );`  <sub>:109</sub>
    - `static EdgeInsets summaryStart({ required bool single, required bool desktop, }) => …`  <sub>:114</sub>
    - `static const double xxs = 2.0;`  <sub>:119</sub>
    - `static const double xs = 4.0;`  <sub>:120</sub>
    - `static const double compact = 5.0;`  <sub>:121</sub>
    - `static const double small = 6.0;`  <sub>:122</sub>
    - `static const double medium = 10.0;`  <sub>:123</sub>
    - `static const double inset = 14.0;`  <sub>:124</sub>
    - `static const double lg = 20.0;`  <sub>:125</sub>
    - `static const double spacious = 28.0;`  <sub>:126</sub>
    - `static const double touchTarget = 48.0;`  <sub>:127</sub>
    - `static const double hairline = 0.5;`  <sub>:128</sub>
    - `static const double opticalIconInset = 1.0;`  <sub>:129</sub>
    - `static const double meterBarHeight = 3.0;`  <sub>:130</sub>
    - `static const double factLabelWidth = 124.0;`  <sub>:131</sub>
    - `static const double metricColumnWidth = 108.0;`  <sub>:132</sub>
    - `static const double metricGridSpacing = 18.0;`  <sub>:133</sub>
    - `static const double bottomScrollClearance = 96.0;`  <sub>:134</sub>
    - `static const double wheelPickerHeight = 216.0;`  <sub>:135</sub>
    - `static const EdgeInsets edgeInsetsNavigationBack = EdgeInsets.symmetric( horizontal: 2, );`  <sub>:137</sub>
    - `static const EdgeInsets edgeInsetsWalletCard = EdgeInsets.all(lg);`  <sub>:140</sub>
    - `static const EdgeInsets edgeInsetsFreshnessHeader = EdgeInsets.fromLTRB( xxl, md, xxl, xs, );`  <sub>:141</sub>
    - `static EdgeInsets badgeInsets({ required bool compact, required bool largeText, }) => …`  <sub>:148</sub>

## design/tokens/typography.dart

- `abstract final class GinkgoTypography` — Semantic typography scale matching Apple Human Interface Guidelines.
  <sub>class · design/tokens/typography.dart:6</sub>
    - `static const font = 'Ginkgo Sans';`  <sub>:7</sub>
    - `static const fallback = ['Ginkgo Han'];`  <sub>:8</sub>
    - `static const largeTitle = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: GinkgoColors.label, );`  <sub>:10</sub>
    - `static const title = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: GinkgoColors.label, );`  <sub>:20</sub>
    - `static const title2 = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: GinkgoColors.label, );`  <sub>:30</sub>
    - `static const headline = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.4, color: GinkgoColors.label, );`  <sub>:40</sub>
    - `static const body = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 17, letterSpacing: -0.25, color: GinkgoColors.label, );`  <sub>:50</sub>
    - `static const focusTitleSize = 20.0;`  <sub>:59</sub>
    - `static const desktopHeadingSize = 20.0;`  <sub>:60</sub>
    - `static const desktopBodySize = 14.0;`  <sub>:61</sub>
    - `static const desktopSubtitleSize = 12.0;`  <sub>:62</sub>
    - `static const bodyCondensedSize = 16.0;`  <sub>:64</sub>
    - `static const calloutSize = 15.0;`  <sub>:65</sub>
    - `static const metricSize = 24.0;`  <sub>:66</sub>
    - `static const heroTitleSize = 28.0;`  <sub>:67</sub>
    - `static const metricProminentSize = 32.0;`  <sub>:68</sub>
    - `static const cardBalance = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -0.9, height: 1.08, fontFeatures: tabularDigits, color: GinkgoColors.label, );`  <sub>:70</sub>
    - `static const desktopBody = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: desktopBodySize, letterSpacing: -0.1, color: GinkgoColors.label, );`  <sub>:82</sub>
    - `static const desktopSubtitle = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: desktopSubtitleSize, letterSpacing: 0.0, color: GinkgoColors.secondaryLabel, );`  <sub>:91</sub>
    - `static const bodyCondensed = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: bodyCondensedSize, letterSpacing: -0.2, color: GinkgoColors.label, );` — Dense rows and sidebars. 16 and 15 are the two most used sizes in the  <sub>:103</sub>
    - `static const callout = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: calloutSize, letterSpacing: -0.18, color: GinkgoColors.label, );`  <sub>:112</sub>
    - `static const subheadline = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 14, letterSpacing: -0.15, color: GinkgoColors.label, );`  <sub>:121</sub>
    - `static const footnote = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 13, letterSpacing: -0.08, color: GinkgoColors.secondaryLabel, );`  <sub>:130</sub>
    - `static const caption = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 12, letterSpacing: 0.0, color: GinkgoColors.secondaryLabel, );`  <sub>:139</sub>
    - `static const caption2 = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 11, letterSpacing: 0.06, color: GinkgoColors.tertiaryLabel, );`  <sub>:148</sub>
    - `static const tabLabel = TextStyle( inherit: false, fontFamily: font, fontFamilyFallback: fallback, fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: -0.24, color: GinkgoColors.tertiaryLabel, );` — Keeps Cupertino tab labels on the app's bundled typefaces while retaining  <sub>:159</sub>
    - `static const tabularDigits = [FontFeature.tabularFigures()];`  <sub>:169</sub>
