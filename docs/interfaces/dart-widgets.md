# 共享呈现组件（flutter/lib/widgets）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
设计系统之上的可复用组件。

## 目录

- [widgets/academic_widgets.dart](#widgetsacademicwidgetsdart) (5)
- [widgets/apple_controls.dart](#widgetsapplecontrolsdart) (3)
- [widgets/apple_navigation.dart](#widgetsapplenavigationdart) (2)
- [widgets/apple_page_chrome.dart](#widgetsapplepagechromedart) (2)
- [widgets/apple_surfaces.dart](#widgetsapplesurfacesdart) (4)
- [widgets/collection_toolbar.dart](#widgetscollectiontoolbardart) (3)
- [widgets/course_range_page.dart](#widgetscourserangepagedart) (1)
- [widgets/date_tile.dart](#widgetsdatetiledart) (1)
- [widgets/day_scroll_physics.dart](#widgetsdayscrollphysicsdart) (1)
- [widgets/desktop_content_frame.dart](#widgetsdesktopcontentframedart) (1)
- [widgets/desktop_feedback.dart](#widgetsdesktopfeedbackdart) (2)
- [widgets/desktop_split_pane.dart](#widgetsdesktopsplitpanedart) (2)
- [widgets/diagnostic_hints.dart](#widgetsdiagnostichintsdart) (1)
- [widgets/feature_intro.dart](#widgetsfeatureintrodart) (2)
- [widgets/filter_choices.dart](#widgetsfilterchoicesdart) (1)
- [widgets/ginkgo_activity.dart](#widgetsginkgoactivitydart) (1)
- [widgets/ginkgo_button.dart](#widgetsginkgobuttondart) (1)
- [widgets/ginkgo_icon_button.dart](#widgetsginkgoiconbuttondart) (1)
- [widgets/ginkgo_mark.dart](#widgetsginkgomarkdart) (2)
- [widgets/ginkgo_primitives.dart](#widgetsginkgoprimitivesdart) (2)
- [widgets/ginkgo_visuals.dart](#widgetsginkgovisualsdart) (2)
- [widgets/loading_widgets.dart](#widgetsloadingwidgetsdart) (4)
- [widgets/long_page_scroll.dart](#widgetslongpagescrolldart) (1)
- [widgets/maintenance_scaffold.dart](#widgetsmaintenancescaffolddart) (1)
- [widgets/metric_kit/compact_distribution_bar.dart](#widgetsmetrickitcompactdistributionbardart) (2)
- [widgets/metric_kit/metric_hero_card.dart](#widgetsmetrickitmetricherocarddart) (4)
- [widgets/metric_kit/metric_primitives.dart](#widgetsmetrickitmetricprimitivesdart) (4)
- [widgets/motion_widgets.dart](#widgetsmotionwidgetsdart) (6)
- [widgets/mutation_dialog.dart](#widgetsmutationdialogdart) (1)
- [widgets/press_feedback.dart](#widgetspressfeedbackdart) (2)
- [widgets/public_information_page.dart](#widgetspublicinformationpagedart) (1)
- [widgets/release_notes_view.dart](#widgetsreleasenotesviewdart) (11)
- [widgets/reminder_badge.dart](#widgetsreminderbadgedart) (1)
- [widgets/reservation_widgets.dart](#widgetsreservationwidgetsdart) (1)
- [widgets/resource_meter.dart](#widgetsresourcemeterdart) (1)
- [widgets/school_links.dart](#widgetsschoollinksdart) (3)
- [widgets/sensitive_balance_chrome.dart](#widgetssensitivebalancechromedart) (2)
- [widgets/spoc_visuals.dart](#widgetsspocvisualsdart) (11)
- [widgets/status_chip.dart](#widgetsstatuschipdart) (3)
- [widgets/summary_strip.dart](#widgetssummarystripdart) (5)
- [widgets/top_bounce_scroll_physics.dart](#widgetstopbouncescrollphysicsdart) (1)
- [widgets/verified_route_label.dart](#widgetsverifiedroutelabeldart) (1)
- [widgets/visual_section.dart](#widgetsvisualsectiondart) (3)

## widgets/academic_widgets.dart

- `String academicNumber(num? value) => …`
  <sub>function · widgets/academic_widgets.dart:5</sub>
- `class AcademicBadge extends StatelessWidget` — Quiet semantic labels that wrap with text size; color never carries status
  <sub>class · widgets/academic_widgets.dart:13</sub>
    - `const AcademicBadge(this.label, {super.key, this.tint, this.icon});`  <sub>:14</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:20</sub>
- `class AcademicFactRow extends StatelessWidget` — Readable label/value alignment, stacking before large text gets squeezed.
  <sub>class · widgets/academic_widgets.dart:54</sub>
    - `const AcademicFactRow({super.key, required this.label, required this.value});`  <sub>:55</sub>
    - `Widget build(BuildContext context) => …`  <sub>:60</sub>
- `class AcademicMetric extends StatelessWidget`
  <sub>class · widgets/academic_widgets.dart:102</sub>
    - `const AcademicMetric({ super.key, required this.label, required this.value, this.prominent = false, });`  <sub>:103</sub>
    - `Widget build(BuildContext context) => …`  <sub>:112</sub>
- `class AcademicMetricGrid extends StatelessWidget`
  <sub>class · widgets/academic_widgets.dart:145</sub>
    - `const AcademicMetricGrid({ super.key, required this.children, this.maxColumns, });`  <sub>:146</sub>
    - `Widget build(BuildContext context) => …`  <sub>:154</sub>

## widgets/apple_controls.dart

- `class AppleToolbarButton extends StatelessWidget`
  <sub>class · widgets/apple_controls.dart:171</sub>
    - `const AppleToolbarButton({ super.key, required this.child, required this.onPressed, required this.label, this.busy = false, });`  <sub>:172</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:184</sub>
- `class ApplePickerTile<T> extends StatelessWidget`
  <sub>class · widgets/apple_controls.dart:246</sub>
    - `const ApplePickerTile({ super.key, required this.title, required this.value, required this.values, required this.label, required this.onSelected, this.enabled = true, this.useWheel = false, });`  <sub>:247</sub>
    - `final String Function(T) label;`  <sub>:260</sub>
    - `final void Function(T) onSelected;`  <sub>:261</sub>
    - `Widget build(BuildContext context) => …`  <sub>:265</sub>
- `class GinkgoSegmentedControl<T extends Object> extends StatelessWidget` — Accessible segmented control that keeps 48dp touch height on mobile, scales
  <sub>class · widgets/apple_controls.dart:375</sub>
    - `const GinkgoSegmentedControl({ super.key, required this.title, required this.groupValue, required this.values, required this.label, required this.onChanged, this.enabled = true, this.allowPickerFallback = true, this.itemKey, });`  <sub>:376</sub>
    - `final String Function(T) label;`  <sub>:391</sub>
    - `final Key Function(T)? itemKey;`  <sub>:395</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:398</sub>

## widgets/apple_navigation.dart

- `class AppleContentTransition extends StatelessWidget` — Animate only a changed query, keeping hit targets and list position stable.
  <sub>class · widgets/apple_navigation.dart:9</sub>
    - `const AppleContentTransition({ super.key, required this.identity, required this.child, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) => …`  <sub>:18</sub>
- `class AppleNavigationItem extends StatefulWidget` — A persistent desktop destination with pointer, focus and selection feedback.
  <sub>class · widgets/apple_navigation.dart:23</sub>
    - `const AppleNavigationItem({ super.key, required this.title, required this.icon, required this.selected, required this.onPressed, this.unreadCount = 0, });`  <sub>:24</sub>
    - `State<AppleNavigationItem> createState() => …`  <sub>:38</sub>

## widgets/apple_page_chrome.dart

- `class AppleRefreshPageHeader extends StatelessWidget`
  <sub>class · widgets/apple_page_chrome.dart:8</sub>
    - `const AppleRefreshPageHeader({ super.key, required this.title, required this.subtitle, required this.icon, this.leading, this.section = '空间资源', this.refreshLabel, this.busy = false, this.onRefresh, this.refreshKey, this.fitTitle = false, });`  <sub>:9</sub>
    - `final Future<void> Function()? onRefresh;`  <sub>:30</sub>
    - `Widget build(BuildContext context) => …`  <sub>:40</sub>
- `class AppleStatusSection extends StatelessWidget`
  <sub>class · widgets/apple_page_chrome.dart:77</sub>
    - `const AppleStatusSection({ super.key, required this.title, required this.description, this.action, this.onAction, this.error = false, this.animateSize = true, });`  <sub>:78</sub>
    - `Widget build(BuildContext context) => …`  <sub>:96</sub>

## widgets/apple_surfaces.dart

- `class ApplePageHeader extends StatelessWidget` — Phone pages keep the native collapsing title. Wide windows use the same
  <sub>class · widgets/apple_surfaces.dart:14</sub>
    - `const ApplePageHeader({ super.key, required this.largeTitle, this.trailing, this.leading, this.previousPageTitle, this.border, this.section, this.subtitle, this.icon, });`  <sub>:15</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:39</sub>
- `class AppleEmptyState extends StatelessWidget`
  <sub>class · widgets/apple_surfaces.dart:230</sub>
    - `const AppleEmptyState({ super.key, required this.title, required this.description, this.action, this.onAction, this.error = false, this.icon, });`  <sub>:231</sub>
    - `Widget build(BuildContext context) => …`  <sub>:246</sub>
- `class AppleSection extends StatelessWidget` — Modern inset groups use a continuous corner, a quiet content surface and
  <sub>class · widgets/apple_surfaces.dart:297</sub>
    - `const AppleSection({ super.key, required this.children, this.header, this.footer, this.animateSize = true, this.compactHeader = false, });`  <sub>:298</sub>
    - `Widget build(BuildContext context) => …`  <sub>:311</sub>
- `class AppleListTile extends StatelessWidget`
  <sub>class · widgets/apple_surfaces.dart:404</sub>
    - `const AppleListTile({ super.key, required this.title, this.subtitle, this.additionalInfo, this.leading, this.trailing, this.onTap, this.minimumHeight = AppleDesign.rowHeight, this.leadingSize = 30, });`  <sub>:405</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:422</sub>

## widgets/collection_toolbar.dart

- `class CollectionToolbar extends StatelessWidget` — Reusable navigation for large result sets. Query controls stay above it in
  <sub>class · widgets/collection_toolbar.dart:11</sub>
    - `const CollectionToolbar({ super.key, required this.window, required this.onPageChanged, required this.unit, this.busy = false, this.error, this.onRetry, this.statusKey, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) => …`  <sub>:31</sub>
- `class CollectionQuerySurface extends StatelessWidget` — Opaque separation keeps moving rows from competing with query controls.
  <sub>class · widgets/collection_toolbar.dart:142</sub>
    - `const CollectionQuerySurface({super.key, required this.child});`  <sub>:143</sub>
    - `Widget build(BuildContext context) => …`  <sub>:146</sub>
- `class CollectionAnchor` — A non-pinned marker gives page/filter changes a stable start of results.
  <sub>class · widgets/collection_toolbar.dart:162</sub>
    - `Widget get sliver => …`  <sub>:164</sub>
    - `double? currentOffset() {…}` — Current scroll offset of the anchor marker within its enclosing viewport,  <sub>:168</sub>
    - `void reveal(ScrollController controller) {…}`  <sub>:176</sub>

## widgets/course_range_page.dart

- `class CourseRangePage extends StatelessWidget`
  <sub>class · widgets/course_range_page.dart:7</sub>
    - `const CourseRangePage({ super.key, required this.preferences, required this.system, required this.courses, this.courseRoles = const {}, });`  <sub>:8</sub>
    - `Widget build(BuildContext context) => …`  <sub>:20</sub>

## widgets/date_tile.dart

- `class DateTile extends StatelessWidget` — A calendar anchor for an explicit ISO date; unknown formats stay textual.
  <sub>class · widgets/date_tile.dart:7</sub>
    - `const DateTile(this.value, {super.key});`  <sub>:8</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:11</sub>

## widgets/day_scroll_physics.dart

- `class DayScrollPhysics extends ScrollPhysics` — Touch flings settle on a day boundary, while wheel and thumb movement remain
  <sub>class · widgets/day_scroll_physics.dart:5</sub>
    - `const DayScrollPhysics({required this.dayWidth, super.parent});`  <sub>:6</sub>
    - `DayScrollPhysics applyTo(ScrollPhysics? ancestor) => …`  <sub>:10</sub>
    - `Simulation? createBallisticSimulation( ScrollMetrics position, double velocity, ) {…}`  <sub>:14</sub>

## widgets/desktop_content_frame.dart

- `class DesktopContentScope extends InheritedWidget` — Publishes the desktop content pane's available width and sidebar state so
  <sub>class · widgets/desktop_content_frame.dart:8</sub>
    - `const DesktopContentScope({ super.key, required this.paneWidth, required this.sidebarCollapsed, this.onExpandSidebar, required super.child, });`  <sub>:9</sub>
    - `static DesktopContentScope? maybeOf(BuildContext context) => …`  <sub>:21</sub>
    - `static double availableWidth(BuildContext context) => …`  <sub>:24</sub>
    - `static bool canSplit(BuildContext context) => …`  <sub>:27</sub>
    - `static double desktopInsetFor( BuildContext context, { double maxWidth = GinkgoLayout.desktopContentMaxWidth, }) {…}`  <sub>:31</sub>
    - `bool updateShouldNotify(DesktopContentScope oldWidget) => …`  <sub>:42</sub>

## widgets/desktop_feedback.dart

- `class DesktopFeedback extends StatefulWidget` — Animate the decoration only. The wrapped control continues to own taps,
  <sub>class · widgets/desktop_feedback.dart:7</sub>
    - `const DesktopFeedback({ super.key, required this.child, required this.builder, this.duration = GinkgoMotion.standard, });`  <sub>:8</sub>
    - `final Widget Function(BuildContext, double, Widget) builder;`  <sub>:16</sub>
    - `State<DesktopFeedback> createState() => …`  <sub>:20</sub>
- `class DesktopMasterSelection extends StatelessWidget` — The selected list row remains identifiable when the pointer moves into
  <sub>class · widgets/desktop_feedback.dart:48</sub>
    - `const DesktopMasterSelection({ super.key, required this.selected, required this.child, });`  <sub>:49</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:58</sub>

## widgets/desktop_split_pane.dart

- `class DesktopSplitPane extends StatefulWidget` — List and detail keep independent navigation, scroll and focus state.
  <sub>class · widgets/desktop_split_pane.dart:11</sub>
    - `const DesktopSplitPane({ super.key, required this.master, required this.detail, this.masterWidth = GinkgoLayout.desktopMasterPaneWidth, this.onEscape, });`  <sub>:12</sub>
    - `State<DesktopSplitPane> createState() => …`  <sub>:26</sub>
- `class DesktopDetailEmptyState extends StatelessWidget` — Calm empty state displayed in the detail pane before an item is selected.
  <sub>class · widgets/desktop_split_pane.dart:216</sub>
    - `const DesktopDetailEmptyState({ super.key, required this.icon, required this.title, required this.description, });`  <sub>:217</sub>
    - `Widget build(BuildContext context) => …`  <sub>:229</sub>

## widgets/diagnostic_hints.dart

- `class DiagnosticHintOverlay extends StatelessWidget`
  <sub>class · widgets/diagnostic_hints.dart:7</sub>
    - `const DiagnosticHintOverlay({super.key, required this.child});`  <sub>:8</sub>
    - `Widget build(BuildContext context) => …`  <sub>:11</sub>

## widgets/feature_intro.dart

- `class FeatureIntro extends StatelessWidget` — A compact feature identity with a clear task, separate from live status.
  <sub>class · widgets/feature_intro.dart:6</sub>
    - `const FeatureIntro({ super.key, required this.icon, required this.title, required this.description, this.color, this.prominent = false, });`  <sub>:7</sub>
    - `Widget build(BuildContext context) => …`  <sub>:21</sub>
- `class FeatureSectionTitle extends StatelessWidget` — Section heading with an explicit semantic icon; no inferred business state.
  <sub>class · widgets/feature_intro.dart:56</sub>
    - `const FeatureSectionTitle( this.title, { super.key, required this.icon, this.color, });`  <sub>:57</sub>
    - `Widget build(BuildContext context) => …`  <sub>:67</sub>

## widgets/filter_choices.dart

- `class FilterChoices<T> extends StatelessWidget` — A compact single choice for short Chinese labels. Keep all sources visible,
  <sub>class · widgets/filter_choices.dart:8</sub>
    - `const FilterChoices({ super.key, required this.values, required this.selected, required this.label, required this.itemKey, required this.onChanged, });`  <sub>:9</sub>
    - `final String Function(T) label;`  <sub>:20</sub>
    - `final Key Function(T) itemKey;`  <sub>:21</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:25</sub>

## widgets/ginkgo_activity.dart

- `class GinkgoActivity extends StatefulWidget` — A small ginkgo fan breathes without suggesting a measured percentage.
  <sub>class · widgets/ginkgo_activity.dart:9</sub>
    - `const GinkgoActivity({super.key, this.size = 22});`  <sub>:10</sub>
    - `State<GinkgoActivity> createState() => …`  <sub>:14</sub>

## widgets/ginkgo_button.dart

- `class GinkgoActionButton extends StatefulWidget` — High-craft token-driven action button and selectable filter chip.
  <sub>class · widgets/ginkgo_button.dart:16</sub>
    - `const GinkgoActionButton({ super.key, this.buttonKey, this.busyKey, this.busyLabel, required this.label, required this.onPressed, this.icon, this.variant = GinkgoButtonVariant.tinted, this.tint, this.selected = false, this.compact = true, this.pill = false, this.expanded = false, this.busy = false, this.busySize = GinkgoButtonRecipes.spinnerSize, this.iconAfterLabel = false, this.pressedScale = GinkgoButtonRecipes.pressedScaleDefault, });`  <sub>:17</sub>
    - `State<GinkgoActionButton> createState() => …`  <sub>:56</sub>

## widgets/ginkgo_icon_button.dart

- `class GinkgoIconButton extends StatefulWidget` — Compact 36dp visual icon button inside a guaranteed 48dp hit target,
  <sub>class · widgets/ginkgo_icon_button.dart:12</sub>
    - `const GinkgoIconButton({ super.key, this.buttonKey, required this.icon, required this.label, required this.onPressed, this.variant = GinkgoIconButtonVariant.ghost, this.circular = false, this.tint, this.iconSize = GinkgoButtonRecipes.iconGlyphSize, });`  <sub>:13</sub>
    - `State<GinkgoIconButton> createState() => …`  <sub>:35</sub>

## widgets/ginkgo_mark.dart

- `class GinkgoBrandBadge extends StatelessWidget` — Squircle-framed Ginkgo brand badge matching `docs/images/ginkgo-mark.svg`.
  <sub>class · widgets/ginkgo_mark.dart:8</sub>
    - `const GinkgoBrandBadge({ super.key, this.size = GinkgoLayout.desktopBrandBadgeSize, });`  <sub>:9</sub>
    - `Widget build(BuildContext context) => …`  <sub>:17</sub>
- `class GinkgoMark extends StatelessWidget` — Ginkgo 品牌标记：银杏叶的矢量绘制，与 Android 启动图标、主页 logo 同源。
  <sub>class · widgets/ginkgo_mark.dart:36</sub>
    - `const GinkgoMark({ super.key, this.size = 96, this.color, this.progress = 1, this.veinColor, });`  <sub>:37</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:58</sub>

## widgets/ginkgo_primitives.dart

- `class GinkgoCard extends StatelessWidget` — Shared visual surface for standalone cards and grouped panels.
  <sub>class · widgets/ginkgo_primitives.dart:12</sub>
    - `const GinkgoCard({ super.key, required this.child, this.padding, this.margin, this.radius, this.accent, this.tinted = false, this.emphasized = false, this.elevated = true, this.onTap, });`  <sub>:13</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:37</sub>
- `class GinkgoProgressiveRow extends StatelessWidget` — Layered progressive-disclosure row for actionable school items (assignments,
  <sub>class · widgets/ginkgo_primitives.dart:77</sub>
    - `const GinkgoProgressiveRow({ super.key, required this.title, this.subtitle, this.meta, this.badgeLabel, this.badgeIcon, this.extraBadges = const [], this.accent, this.subtitleDotColor, this.emphasized = false, this.onTap, });`  <sub>:78</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:106</sub>

## widgets/ginkgo_visuals.dart

- `class GinkgoIconTile extends StatelessWidget` — A rounded tinted base for a single glyph. The glyph follows text scaling
  <sub>class · widgets/ginkgo_visuals.dart:7</sub>
    - `const GinkgoIconTile({ super.key, required this.icon, this.size = 44, this.iconSize, this.selected = false, this.color, this.semanticLabel, });`  <sub>:8</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:26</sub>
- `class GinkgoBadge extends StatelessWidget` — A compact tinted label. The text always carries the meaning; color is only
  <sub>class · widgets/ginkgo_visuals.dart:72</sub>
    - `const GinkgoBadge({ super.key, required this.label, this.icon, this.color, this.compact = false, });`  <sub>:73</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:87</sub>

## widgets/loading_widgets.dart

- `class GinkgoLoadingView extends StatelessWidget` — Unified first-load feedback: a branded leaf plus one stable live-region
  <sub>class · widgets/loading_widgets.dart:12</sub>
    - `const GinkgoLoadingView({ super.key, required this.label, this.detail, this.compact = false, });`  <sub>:13</sub>
    - `Widget build(BuildContext context) => …`  <sub>:25</sub>
- `class SectionFeedback extends StatelessWidget` — Stable, inline status: stale content stays in place during refresh/failure.
  <sub>class · widgets/loading_widgets.dart:70</sub>
    - `const SectionFeedback({ super.key, required this.loading, required this.label, required this.hasData, this.error, this.onRetry, this.retryKey, this.quietWhenRefreshing = false, });`  <sub>:71</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:89</sub>
- `class SectionReveal extends StatelessWidget` — A new snapshot settles into place once. Rebuilding the same section
  <sub>class · widgets/loading_widgets.dart:166</sub>
    - `const SectionReveal({super.key, required this.child});`  <sub>:167</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:171</sub>
- `class PageRefreshShortcut extends StatelessWidget` — Desktop refresh lives in the focused page, including its search fields.
  <sub>class · widgets/loading_widgets.dart:192</sub>
    - `const PageRefreshShortcut({super.key, required this.child, this.onRefresh});`  <sub>:193</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:198</sub>

## widgets/long_page_scroll.dart

- `class LongPageScroll extends StatelessWidget` — Shared long-page navigation without rebuilding the list on each scroll tick.
  <sub>class · widgets/long_page_scroll.dart:9</sub>
    - `const LongPageScroll({ super.key, required this.controller, required this.child, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) => …`  <sub>:19</sub>

## widgets/maintenance_scaffold.dart

- `class MaintenanceScaffold extends StatelessWidget`
  <sub>class · widgets/maintenance_scaffold.dart:6</sub>
    - `const MaintenanceScaffold({ super.key, required this.title, required this.children, this.onRefresh, this.busy = false, this.section, this.subtitle, this.icon, });`  <sub>:7</sub>
    - `final Future<void> Function()? onRefresh;`  <sub>:19</sub>
    - `Widget build(BuildContext context) => …`  <sub>:24</sub>

## widgets/metric_kit/compact_distribution_bar.dart

- `double measureDistributionColumnWidth( BuildContext context, Iterable<String> labels, { TextStyle? style, FontWeight fontWeight = FontWeight.w600, double extraWidth = 0.0, }) {…}` — Measures the widest rendered width among [labels] using the active
  <sub>function · widgets/metric_kit/compact_distribution_bar.dart:10</sub>
- `class CompactDistributionBar extends StatelessWidget` — Compact horizontal relative bar row for monthly finance totals or reading
  <sub>class · widgets/metric_kit/compact_distribution_bar.dart:41</sub>
    - `const CompactDistributionBar({ super.key, required this.label, required this.fraction, required this.trailing, this.fillColor, this.selected = false, this.dimmed = false, this.showTrack = false, this.fixedLabelWidth, this.fixedTrailingWidth, this.trailingAccessory, this.onTap, this.dense = false, });`  <sub>:42</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:169</sub>

## widgets/metric_kit/metric_hero_card.dart

- `class MetricHeroCard extends StatelessWidget` — Full-width Apple HIG metric hero card built on [AppleSection], replacing
  <sub>class · widgets/metric_kit/metric_hero_card.dart:11</sub>
    - `const MetricHeroCard({ super.key, required this.eyebrow, this.trailing, this.headerExtension, required this.primaryValue, this.primaryUnit, this.primaryColor, this.subtitle, this.visual, this.visualLeadingCaption, this.visualTrailingCaption, this.breakdown = const [], this.footer, this.sectionFooter, this.semanticLabel, this.compactPrimary = false, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:48</sub>
- `class InlineStatusBanner extends StatelessWidget` — Non-blocking inline warning/error banner that preserves stale data below.
  <sub>class · widgets/metric_kit/metric_hero_card.dart:188</sub>
    - `const InlineStatusBanner({ super.key, required this.message, this.onRetry, this.retryKey, this.isError = true, });`  <sub>:189</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:214</sub>
- `class DataFreshnessHeader extends StatelessWidget` — Unified above-the-fold freshness caption aligned right under the navbar.
  <sub>class · widgets/metric_kit/metric_hero_card.dart:269</sub>
    - `const DataFreshnessHeader({ super.key, required this.text, this.isStale = false, });`  <sub>:270</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:280</sub>
- `class DataFreshnessFooter extends StatelessWidget` — Consistent freshness caption footer aligned with inset grouped cards.
  <sub>class · widgets/metric_kit/metric_hero_card.dart:298</sub>
    - `const DataFreshnessFooter({super.key, required this.text});`  <sub>:299</sub>
    - `Widget build(BuildContext context) => …`  <sub>:310</sub>

## widgets/metric_kit/metric_primitives.dart

- `class SoftStatusTag extends StatelessWidget` — Soft, restrained pill tag for real status shifts, alerts, and filter scopes.
  <sub>class · widgets/metric_kit/metric_primitives.dart:7</sub>
    - `const SoftStatusTag({ super.key, required this.label, this.tone = StatusTone.neutral, this.icon, this.showDot = false, });`  <sub>:8</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:29</sub>
- `class SemanticProgressBar extends StatelessWidget` — Single-direction pill progress bar with optional secondary segment.
  <sub>class · widgets/metric_kit/metric_primitives.dart:101</sub>
    - `const SemanticProgressBar({ super.key, required this.ratio, this.secondaryRatio, this.fillColor, this.secondaryColor, this.height = GinkgoSpacing.small, this.semanticLabel, this.semanticValue, });`  <sub>:102</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:126</sub>
- `class MetricBreakdownItem` — Key-value item displayed in [MetricBreakdownRow].
  <sub>class · widgets/metric_kit/metric_primitives.dart:269</sub>
    - `const MetricBreakdownItem({ required this.label, required this.value, this.valueColor, });`  <sub>:270</sub>
- `class MetricBreakdownRow extends StatelessWidget` — Responsive breakdown footer: side-by-side equal columns on normal widths,
  <sub>class · widgets/metric_kit/metric_primitives.dart:283</sub>
    - `const MetricBreakdownRow({super.key, required this.items});`  <sub>:284</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:292</sub>

## widgets/motion_widgets.dart

- `enum GinkgoSwitchStyle { fadeLift, scaleFade, fade }` — Transition preset for [GinkgoStateSwitcher].
  <sub>enum · widgets/motion_widgets.dart:6</sub>
- `class GinkgoStateSwitcher extends StatelessWidget` — Smooth state/tab content switcher with Apple-grade decelerate curves,
  <sub>class · widgets/motion_widgets.dart:10</sub>
    - `const GinkgoStateSwitcher({ super.key, required this.child, this.duration = GinkgoMotion.standard, this.style = GinkgoSwitchStyle.fadeLift, this.alignment = Alignment.topCenter, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:25</sub>
- `class GinkgoDirectionalSlide extends StatelessWidget` — Directional horizontal slide + fade transition for directory drill-in/back
  <sub>class · widgets/motion_widgets.dart:68</sub>
    - `const GinkgoDirectionalSlide({ super.key, required this.child, this.direction = 1, this.duration = GinkgoMotion.standard, });`  <sub>:69</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:83</sub>
- `class GinkgoReveal extends StatelessWidget` — Smooth expand/collapse + fade container for banners, disclosures, toasts,
  <sub>class · widgets/motion_widgets.dart:127</sub>
    - `const GinkgoReveal({ super.key, required this.visible, required this.child, this.duration = GinkgoMotion.standard, this.alignment = Alignment.topCenter, });`  <sub>:128</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:142</sub>
- `class GinkgoDisclosure extends StatelessWidget` — Keep the current rows painted until the disclosure has folded shut.
  <sub>class · widgets/motion_widgets.dart:165</sub>
    - `const GinkgoDisclosure({ super.key, required this.expanded, required this.builder, });`  <sub>:166</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:176</sub>
- `class GinkgoRotateChevron extends StatelessWidget` — Animated chevron / directional icon rotation for expandable sections and
  <sub>class · widgets/motion_widgets.dart:215</sub>
    - `const GinkgoRotateChevron({ super.key, required this.rotated, this.icon = CupertinoIcons.chevron_right, this.rotatedTurns = 0.25, this.restTurns = 0.0, this.size = GinkgoIconTokens.glyphXs, this.color, });`  <sub>:216</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:234</sub>

## widgets/mutation_dialog.dart

- `Future<bool> confirmMutation( BuildContext context, { required String title, required String detail, required String action, bool destructive = false, String cancelLabel = '返回', }) async => …`
  <sub>function · widgets/mutation_dialog.dart:3</sub>

## widgets/press_feedback.dart

- `class PressFeedback extends StatefulWidget` — Adds a small touch compression without replacing a control's gestures,
  <sub>class · widgets/press_feedback.dart:7</sub>
    - `const PressFeedback({ super.key, required this.child, this.enabled = true, this.pressedScale = 0.978, });`  <sub>:8</sub>
    - `State<PressFeedback> createState() => …`  <sub>:19</sub>
- `mixin PressMotion<T extends StatefulWidget> on State<T>` — Visual feedback only. The underlying Cupertino control owns activation.
  <sub>mixin · widgets/press_feedback.dart:35</sub>
    - `bool get isPressed => …`  <sub>:37</sub>
    - `void didChangeDependencies() {…}`  <sub>:52</sub>
    - `void didUpdateWidget(T oldWidget) {…}`  <sub>:61</sub>
    - `Widget pressSurface({required double scale, required Widget child}) => …`  <sub>:66</sub>

## widgets/public_information_page.dart

- `class PublicInformationPage<T, Q> extends StatefulWidget`
  <sub>class · widgets/public_information_page.dart:9</sub>
    - `const PublicInformationPage({ super.key, required this.service, required this.initialQuery, required this.read, required this.queryBuilder, required this.contentBuilder, required this.scrollKey, required this.title, required this.subtitle, required this.icon, required this.refreshLabel, required this.loadingLabel, required this.unsupportedTitle, this.section = '资讯与就业', });`  <sub>:10</sub>
    - `final Future<SectionResult<T>> Function(Q query, bool forceRefresh) read;`  <sub>:31</sub>
    - `final Widget Function( BuildContext context, Q query, bool loading, ValueChanged<Q> select, )`  <sub>:32</sub>
    - `final Widget Function(BuildContext context, T data) contentBuilder;`  <sub>:39</sub>
    - `State<PublicInformationPage<T, Q>> createState() => …`  <sub>:50</sub>

## widgets/release_notes_view.dart

- `sealed class NotesBlock`
  <sub>class · widgets/release_notes_view.dart:19</sub>
    - `const NotesBlock();`  <sub>:20</sub>
- `class NotesHeading extends NotesBlock`
  <sub>class · widgets/release_notes_view.dart:23</sub>
    - `const NotesHeading(this.level, this.spans);`  <sub>:24</sub>
- `class NotesBullet extends NotesBlock`
  <sub>class · widgets/release_notes_view.dart:29</sub>
    - `const NotesBullet(this.spans);`  <sub>:30</sub>
- `class NotesParagraph extends NotesBlock`
  <sub>class · widgets/release_notes_view.dart:34</sub>
    - `const NotesParagraph(this.spans);`  <sub>:35</sub>
- `sealed class NotesSpan`
  <sub>class · widgets/release_notes_view.dart:39</sub>
    - `const NotesSpan();`  <sub>:40</sub>
- `class NotesText extends NotesSpan`
  <sub>class · widgets/release_notes_view.dart:43</sub>
    - `const NotesText(this.text, {this.bold = false});`  <sub>:44</sub>
- `class NotesLink extends NotesSpan` — [url] is `null` when the destination failed the allow-list, which renders
  <sub>class · widgets/release_notes_view.dart:51</sub>
    - `const NotesLink(this.text, this.url);`  <sub>:52</sub>
- `bool openableReleaseLink(String url) {…}` — Only the project's own GitHub pages may be opened from remote release copy.
  <sub>function · widgets/release_notes_view.dart:64</sub>
- `List<NotesSpan> parseNotesInline(String input) {…}`
  <sub>function · widgets/release_notes_view.dart:90</sub>
- `List<NotesBlock> parseReleaseNotes(String source) {…}`
  <sub>function · widgets/release_notes_view.dart:136</sub>
- `class ReleaseNotesView extends StatelessWidget` — Renders parsed release notes.
  <sub>class · widgets/release_notes_view.dart:185</sub>
    - `const ReleaseNotesView({super.key, required this.source});`  <sub>:186</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:291</sub>

## widgets/reminder_badge.dart

- `class ReminderBadge extends StatelessWidget` — iOS-style unread capsule: semantic label, no color-only meaning.
  <sub>class · widgets/reminder_badge.dart:5</sub>
    - `const ReminderBadge({super.key, required this.count, required this.child});`  <sub>:6</sub>
    - `Widget build(BuildContext context) => …`  <sub>:10</sub>

## widgets/reservation_widgets.dart

- `class ReservationActionButton extends StatelessWidget` — The shared reservation action control built on [GinkgoActionButton]:
  <sub>class · widgets/reservation_widgets.dart:8</sub>
    - `const ReservationActionButton({ super.key, this.buttonKey, required this.label, required this.icon, required this.onPressed, this.tint, this.primary = false, this.busy = false, this.compact = false, });`  <sub>:9</sub>
    - `Widget build(BuildContext context) => …`  <sub>:33</sub>

## widgets/resource_meter.dart

- `class ResourceMeter extends StatelessWidget` — A space availability snapshot. Uses a unified "available" forward direction
  <sub>class · widgets/resource_meter.dart:10</sub>
    - `const ResourceMeter({ super.key, required this.label, required this.available, required this.total, required this.unit, this.detail, this.onTap, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:35</sub>

## widgets/school_links.dart

- `class ExternalLinkScope extends InheritedWidget` — The application root provides the platform capability to every route.
  <sub>class · widgets/school_links.dart:8</sub>
    - `const ExternalLinkScope({ super.key, required this.launcher, required super.child, });`  <sub>:9</sub>
    - `static ExternalLinkLauncher? maybeLauncherOf(BuildContext context) => …`  <sub>:17</sub>
    - `bool updateShouldNotify(ExternalLinkScope oldWidget) => …`  <sub>:21</sub>
- `Future<bool> openSchoolLink(BuildContext context, String value) async {…}`
  <sub>function · widgets/school_links.dart:25</sub>
- `Future<void> showSchoolLinkError(BuildContext context) => …`
  <sub>function · widgets/school_links.dart:31</sub>

## widgets/sensitive_balance_chrome.dart

- `class SensitiveBalanceToolbar extends StatelessWidget` — Shared desktop/mobile trailing toolbar for read-only secondary pages:
  <sub>class · widgets/sensitive_balance_chrome.dart:13</sub>
    - `const SensitiveBalanceToolbar({ super.key, required this.desktop, required this.busy, required this.refreshKey, required this.refreshLabel, required this.onRefresh, this.showToggle = false, this.revealed = true, this.toggleKey, this.hideLabel = '隐藏金额', this.showLabel = '显示金额', this.onToggleVisibility, });`  <sub>:14</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:83</sub>
- `class AdaptiveGroupedPageScaffold extends StatelessWidget` — Adaptive grouped Cupertino scaffold shared by secondary account/metric pages:
  <sub>class · widgets/sensitive_balance_chrome.dart:125</sub>
    - `const AdaptiveGroupedPageScaffold({ super.key, required this.title, required this.section, required this.subtitle, required this.icon, required this.children, this.trailingBuilder, this.pinnedHeader, this.onRefresh, this.scrollKey, });`  <sub>:126</sub>
    - `final Widget? Function(bool desktop)? trailingBuilder;`  <sub>:144</sub>
    - `final Future<void> Function()? onRefresh;`  <sub>:146</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:150</sub>

## widgets/spoc_visuals.dart

- `class SpocCourseVisual` — Subject-matched icon and accent color pair for a SPOC course.
  <sub>class · widgets/spoc_visuals.dart:8</sub>
    - `const SpocCourseVisual({required this.icon, required this.color});`  <sub>:9</sub>
- `SpocCourseVisual spocCourseVisual(String seed, String courseName) {…}` — Resolves a deterministic accent color and subject-appropriate Cupertino
  <sub>function · widgets/spoc_visuals.dart:28</sub>
- `class SpocFileVisual` — Visual icon, dynamic color, and short badge text for a course file or
  <sub>class · widgets/spoc_visuals.dart:80</sub>
    - `const SpocFileVisual({ required this.icon, required this.color, required this.badge, });`  <sub>:81</sub>
- `SpocFileVisual spocFileVisual(String name, [String? extension]) {…}` — Resolves file iconography from both filename suffix and optional extension.
  <sub>function · widgets/spoc_visuals.dart:108</sub>
- `String? formatSpocScoreBadge(String? raw) {…}` — Strips redundant leading `满分:` prefixes from upstream score strings and
  <sub>function · widgets/spoc_visuals.dart:185</sub>
- `String formatSpocScoreValue(String? raw) {…}` — Formats an upstream assignment score value for detail metadata rows
  <sub>function · widgets/spoc_visuals.dart:193</sub>
- `String formatSpocTeachers(String? raw) {…}` — Formats comma-separated upstream teacher strings with ideographic pauses.
  <sub>function · widgets/spoc_visuals.dart:200</sub>
- `String formatSpocByteSize(int bytes) {…}` — Formats file size limits in everyday MB/KB/B units for students.
  <sub>function · widgets/spoc_visuals.dart:212</sub>
- `String formatHomeworkBody(String raw) {…}` — Presentation-side fallback cleanup for cached assignment body strings.
  <sub>function · widgets/spoc_visuals.dart:225</sub>
- `class SpocSelectableText extends StatelessWidget` — Pure-Cupertino selectable text wrapper that allows long-press copy without
  <sub>class · widgets/spoc_visuals.dart:234</sub>
    - `const SpocSelectableText( this.text, { super.key, required this.style, this.textAlign, });`  <sub>:235</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:247</sub>
- `class SpocMetadataRow extends StatelessWidget` — Unified iOS LabeledContent metadata row with secondary left label and
  <sub>class · widgets/spoc_visuals.dart:268</sub>
    - `const SpocMetadataRow({ super.key, required this.label, required this.value, this.icon, this.iconColor, this.valueColor, this.selectable = false, });`  <sub>:269</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:291</sub>

## widgets/status_chip.dart

- `enum StatusTone { neutral, accent, success, pending, danger, uncertain }` — The tone of a value or a status. Color only reinforces a word that is
  <sub>enum · widgets/status_chip.dart:9</sub>
- `Color statusToneColor(BuildContext context, StatusTone tone) {…}`
  <sub>function · widgets/status_chip.dart:11</sub>
- `class StatusChip extends StatelessWidget` — A status is always three things: a word, an icon and a color. The word
  <sub>class · widgets/status_chip.dart:33</sub>
    - `const StatusChip({ super.key, required this.label, required this.icon, this.tone = StatusTone.neutral, this.compact = false, });`  <sub>:34</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:68</sub>

## widgets/summary_strip.dart

- `class SummaryItem` — One label/value pair. The value answers the page's question; the label
  <sub>class · widgets/summary_strip.dart:8</sub>
    - `const SummaryItem(this.label, this.value, {this.icon, this.tone, this.key});`  <sub>:9</sub>
- `class SummaryStrip extends StatelessWidget` — A quiet summary surface: label on the left, value aligned right.
  <sub>class · widgets/summary_strip.dart:40</sub>
    - `const SummaryStrip({super.key, required this.items, this.note});`  <sub>:41</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:49</sub>
- `Color summaryValueColor(BuildContext context, StatusTone tone) {…}` — The colour of a summary value.
  <sub>function · widgets/summary_strip.dart:333</sub>
- `class SummaryLine extends StatelessWidget` — A single label/value line for the top of a section.
  <sub>class · widgets/summary_strip.dart:345</sub>
    - `const SummaryLine( this.label, this.value, { super.key, this.icon, this.tone = StatusTone.neutral, });`  <sub>:346</sub>
    - `Widget build(BuildContext context) => …`  <sub>:360</sub>
- `class MetricValue extends StatelessWidget` — A right aligned number that acts as the visual anchor of one row.
  <sub>class · widgets/summary_strip.dart:494</sub>
    - `const MetricValue( this.value, { super.key, this.prominent = false, this.tone = StatusTone.neutral, this.suffix, });`  <sub>:495</sub>
    - `Widget build(BuildContext context) => …`  <sub>:509</sub>

## widgets/top_bounce_scroll_physics.dart

- `class TopBounceScrollPhysics extends BouncingScrollPhysics` — Bounces only past the top edge (so pull-to-refresh keeps working) and clamps
  <sub>class · widgets/top_bounce_scroll_physics.dart:9</sub>
    - `const TopBounceScrollPhysics({super.parent});`  <sub>:10</sub>
    - `TopBounceScrollPhysics applyTo(ScrollPhysics? ancestor) => …`  <sub>:13</sub>
    - `double applyBoundaryConditions(ScrollMetrics position, double value) {…}`  <sub>:17</sub>
    - `Simulation? createBallisticSimulation( ScrollMetrics position, double velocity, ) {…}`  <sub>:32</sub>

## widgets/verified_route_label.dart

- `class VerifiedRouteLabel extends StatefulWidget` — Reads an in-process identity snapshot, never probes school connectivity.
  <sub>class · widgets/verified_route_label.dart:8</sub>
    - `const VerifiedRouteLabel({ super.key, required this.gateway, this.revision = 0, });`  <sub>:9</sub>
    - `State<VerifiedRouteLabel> createState() => …`  <sub>:18</sub>

## widgets/visual_section.dart

- `class TodayVisualDivider extends StatelessWidget` — A quiet inset rule for rows nested inside a reveal animation.
  <sub>class · widgets/visual_section.dart:8</sub>
    - `const TodayVisualDivider({super.key});`  <sub>:9</sub>
    - `Widget build(BuildContext context) => …`  <sub>:12</sub>
- `class TodayVisualSection extends StatelessWidget` — Shared structured section wrapper with secondary header and muted footer.
  <sub>class · widgets/visual_section.dart:25</sub>
    - `const TodayVisualSection({ super.key, required this.children, this.header, this.footer, });`  <sub>:26</sub>
    - `Widget build(BuildContext context) => …`  <sub>:37</sub>
- `class TodaySectionHeader extends StatelessWidget` — A structured section header with theme icon, bold title, count capsule badge,
  <sub>class · widgets/visual_section.dart:68</sub>
    - `const TodaySectionHeader({ super.key, required this.title, this.icon, this.iconColor, this.badge, this.actionLabel, this.actionKey, this.onAction, });`  <sub>:69</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:89</sub>
