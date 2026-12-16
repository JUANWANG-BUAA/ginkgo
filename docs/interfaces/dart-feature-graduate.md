# Flutter 功能域：graduate

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/graduate/` 的页面、域内组件与模型。

## 目录

- [features/graduate/graduate_course_controls.dart](#featuresgraduategraduatecoursecontrolsdart) (1)
- [features/graduate/graduate_course_widgets.dart](#featuresgraduategraduatecoursewidgetsdart) (4)
- [features/graduate/graduate_credit_map_page.dart](#featuresgraduategraduatecreditmappagedart) (3)
- [features/graduate/graduate_credit_map_widgets.dart](#featuresgraduategraduatecreditmapwidgetsdart) (2)
- [features/graduate/graduate_page.dart](#featuresgraduategraduatepagedart) (2)
- [features/graduate/graduate_presentation.dart](#featuresgraduategraduatepresentationdart) (7)
- [features/graduate/graduate_profile_view.dart](#featuresgraduategraduateprofileviewdart) (2)
- [features/graduate/graduate_sections.dart](#featuresgraduategraduatesectionsdart) (6)
- [features/graduate/graduate_widgets.dart](#featuresgraduategraduatewidgetsdart) (8)

## features/graduate/graduate_course_controls.dart

- `class GraduateCourseControls extends StatelessWidget` — Search, compact filter row and the result count of the course list.
  <sub>class · features/graduate/graduate_course_controls.dart:8</sub>
    - `const GraduateCourseControls({ super.key, required this.search, this.category = '全部类别', this.categories = const ['全部类别'], this.filter = GraduateCourseFilter.all, required this.resultCount, required this.hasCourses, required this.onSearchChanged, required this.onCategoryChanged, required this.onFilterChanged, required this.onClearFilters, });`  <sub>:9</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:37</sub>

## features/graduate/graduate_course_widgets.dart

- `class GraduateCourseStatusTag extends StatelessWidget` — Trailing completion status tag shared by course rows and detail heroes.
  <sub>class · features/graduate/graduate_course_widgets.dart:14</sub>
    - `const GraduateCourseStatusTag({super.key, required this.completed});`  <sub>:15</sub>
    - `Widget build(BuildContext context) => …`  <sub>:20</sub>
- `class GraduateCourseBadges extends StatelessWidget` — The credit and completion badges of one course (used on course detail hero).
  <sub>class · features/graduate/graduate_course_widgets.dart:36</sub>
    - `const GraduateCourseBadges({super.key, required this.row});`  <sub>:37</sub>
    - `Widget build(BuildContext context) => …`  <sub>:42</sub>
- `class GraduateCourseCard extends StatelessWidget` — Compact 2-line inset course row designed to sit inside a parent-category
  <sub>class · features/graduate/graduate_course_widgets.dart:57</sub>
    - `const GraduateCourseCard({ super.key, required this.entry, this.showSubgroup = true, });`  <sub>:58</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:75</sub>
- `class GraduateCourseDetails extends StatelessWidget` — The school record of one cultivation-plan course.
  <sub>class · features/graduate/graduate_course_widgets.dart:223</sub>
    - `const GraduateCourseDetails({super.key, required this.entry});`  <sub>:224</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:229</sub>

## features/graduate/graduate_credit_map_page.dart

- `Future<void> refreshGraduateCreditMap( RefreshSection<GraduateCreditMapRead> target, GraduateCreditMapGateway? gateway, { bool force = false, }) {…}`
  <sub>function · features/graduate/graduate_credit_map_page.dart:15</sub>
- `class GraduateCreditMapView extends StatelessWidget`
  <sub>class · features/graduate/graduate_credit_map_page.dart:50</sub>
    - `const GraduateCreditMapView({ super.key, required this.report, required this.supported, this.embedSummary = true, this.collapsibleNodes = false, this.onOpenCategory, });`  <sub>:51</sub>
    - `List<Widget> children(BuildContext context) {…}`  <sub>:66</sub>
    - `Widget build(BuildContext context) => …`  <sub>:134</sub>
- `class GraduateCreditMapPage extends StatefulWidget` — Parent supplies an account-scoped gateway and identity. This page never
  <sub>class · features/graduate/graduate_credit_map_page.dart:139</sub>
    - `const GraduateCreditMapPage({ super.key, required this.service, this.accountId, });`  <sub>:140</sub>
    - `State<GraduateCreditMapPage> createState() => …`  <sub>:150</sub>

## features/graduate/graduate_credit_map_widgets.dart

- `class GraduateCreditMapNotice extends StatelessWidget`
  <sub>class · features/graduate/graduate_credit_map_widgets.dart:12</sub>
    - `const GraduateCreditMapNotice(this.text, {super.key, this.warning = false});`  <sub>:13</sub>
    - `Widget build(BuildContext context) => …`  <sub>:19</sub>
- `class GraduateCreditMapNodeCard extends StatefulWidget` — One node of the credit map: supports top-level category header rows,
  <sub>class · features/graduate/graduate_credit_map_widgets.dart:42</sub>
    - `const GraduateCreditMapNodeCard({ super.key, required this.node, this.summary = false, this.collapsible = false, this.displayTitle, this.indented = false, this.embedded = false, this.onOpenCategory, });`  <sub>:43</sub>
    - `State<GraduateCreditMapNodeCard> createState() => …`  <sub>:63</sub>

## features/graduate/graduate_page.dart

- `typedef GraduateLoader = Future<GraduateRead> Function(`
  <sub>typedef · features/graduate/graduate_page.dart:23</sub>
- `class GraduatePage extends StatefulWidget`
  <sub>class · features/graduate/graduate_page.dart:28</sub>
    - `const GraduatePage({ super.key, this.loader, this.service, this.creditMapGateway, this.initialView = GraduateView.credits, this.onOpenFeature, });`  <sub>:29</sub>
    - `State<GraduatePage> createState() => …`  <sub>:47</sub>

## features/graduate/graduate_presentation.dart

- `bool isUpstreamMasked(String raw) {…}` — Returns `true` when an upstream profile value is empty or masked with `*`.
  <sub>function · features/graduate/graduate_presentation.dart:37</sub>
- `String formatGraduateSemester(String raw) {…}` — Formats verbose upstream semester strings (`2026-2027学年 第一学期` -> `2026 秋`)
  <sub>function · features/graduate/graduate_presentation.dart:44</sub>
- `class GraduateCreditChildItem` — A child subgroup attached under a parent [GraduateCreditCategoryGroup].
  <sub>class · features/graduate/graduate_presentation.dart:70</sub>
    - `const GraduateCreditChildItem({ required this.node, required this.shortTitle, });`  <sub>:71</sub>
- `class GraduateCreditCategoryGroup` — Pure presentation grouping of upstream credit map nodes into 2 levels
  <sub>class · features/graduate/graduate_presentation.dart:82</sub>
    - `const GraduateCreditCategoryGroup({ required this.title, this.parentNode, this.children = const [], });`  <sub>:83</sub>
- `List<GraduateCreditCategoryGroup> groupGraduateCreditNodes( List<GraduateCreditNode> nodes, ) {…}` — Groups flat upstream [nodes] containing `Parent · Subgroup` paths into
  <sub>function · features/graduate/graduate_presentation.dart:96</sub>
- `class GraduateCourseGroup` — Groups cultivation-plan courses by their top-level parent category.
  <sub>class · features/graduate/graduate_presentation.dart:144</sub>
    - `const GraduateCourseGroup({ required this.parentCategory, required this.entries, });`  <sub>:145</sub>
- `List<GraduateCourseGroup> groupGraduateCoursesByParent( List<GraduateCourseEntry> entries, ) {…}` — Groups [entries] by their top-level parent category (`Parent · Subgroup` ->
  <sub>function · features/graduate/graduate_presentation.dart:156</sub>

## features/graduate/graduate_profile_view.dart

- `class GraduateProfileSection extends StatelessWidget` — Raw/fallback student record fields rendered with iOS LabeledContent rows.
  <sub>class · features/graduate/graduate_profile_view.dart:15</sub>
    - `const GraduateProfileSection({super.key, required this.section});`  <sub>:16</sub>
    - `Widget build(BuildContext context) => …`  <sub>:21</sub>
- `class GraduateProfileView extends StatelessWidget` — The student record lens: an authentic iOS profile identity hero card with
  <sub>class · features/graduate/graduate_profile_view.dart:31</sub>
    - `const GraduateProfileView({ super.key, required this.sections, required this.loading, required this.hasSections, required this.error, required this.notice, required this.onRetry, });`  <sub>:32</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:56</sub>

## features/graduate/graduate_sections.dart

- `class GraduateViewSwitcher extends StatelessWidget` — The three lenses on the graduate page: credit map, course list and the
  <sub>class · features/graduate/graduate_sections.dart:16</sub>
    - `const GraduateViewSwitcher({ super.key, required this.view, required this.onChanged, });`  <sub>:17</sub>
    - `Widget build(BuildContext context) => …`  <sub>:27</sub>
- `class GraduateQuickHub extends StatelessWidget` — Compact horizontal quick-jump strip connecting Graduate Admin directly to
  <sub>class · features/graduate/graduate_sections.dart:72</sub>
    - `const GraduateQuickHub({super.key, required this.onOpenFeature});`  <sub>:73</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:78</sub>
- `class GraduateIdentityBanner extends StatelessWidget` — Compact academic identity strip shown at the top of the credit map tab.
  <sub>class · features/graduate/graduate_sections.dart:178</sub>
    - `const GraduateIdentityBanner({ super.key, required this.sections, required this.onOpenProfile, });`  <sub>:179</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:189</sub>
- `class GraduatePartNotices extends StatelessWidget` — Loading, error and notice lines for one academic part.
  <sub>class · features/graduate/graduate_sections.dart:242</sub>
    - `const GraduatePartNotices({ super.key, required this.title, required this.loading, required this.hasSections, required this.error, required this.notice, required this.onRetry, });`  <sub>:243</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:259</sub>
- `class GraduateOverview extends StatelessWidget` — Credit progress hero and (when no detailed credit map replaces it) the
  <sub>class · features/graduate/graduate_sections.dart:298</sub>
    - `const GraduateOverview({ super.key, required this.sections, required this.expandedSections, required this.onExpanded, required this.onOpenCategory, required this.reportDataExpanded, required this.onReportDataExpanded, this.showCategories = true, this.showRawReportDisclosure = true, });`  <sub>:299</sub>
    - `final void Function(String title, bool expanded) onExpanded;`  <sub>:313</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:321</sub>
- `class GraduateRawReportSection extends StatelessWidget` — Collapsible raw execution-report section placed quietly at the bottom of the
  <sub>class · features/graduate/graduate_sections.dart:361</sub>
    - `const GraduateRawReportSection({ super.key, required this.summary, required this.expanded, required this.onExpanded, });`  <sub>:362</sub>
    - `Widget build(BuildContext context) => …`  <sub>:374</sub>

## features/graduate/graduate_widgets.dart

- `String graduateCreditLabel(num? value) => …` — Credit values the school did not provide stay "未确认"; they never read as
  <sub>function · features/graduate/graduate_widgets.dart:13</sub>
- `class GraduateStat` — One labeled statistic in a quiet row. A value may keep its own weight and
  <sub>class · features/graduate/graduate_widgets.dart:18</sub>
    - `const GraduateStat(this.label, this.value, {this.weight, this.color});`  <sub>:19</sub>
- `class GraduateStatRow extends StatelessWidget` — A wrapping row of labeled statistics.
  <sub>class · features/graduate/graduate_widgets.dart:27</sub>
    - `const GraduateStatRow( this.stats, { super.key, this.spacing = GinkgoSpacing.md, this.runSpacing = GinkgoSpacing.small, });`  <sub>:28</sub>
    - `Widget build(BuildContext context) => …`  <sub>:39</sub>
- `class GraduateCreditBar extends StatelessWidget` — Credit ratio bar: the recognized portion over an optional pending portion,
  <sub>class · features/graduate/graduate_widgets.dart:58</sub>
    - `const GraduateCreditBar({ super.key, required this.value, this.pendingValue = 0, this.valueColor, this.pendingColor, this.height = GinkgoSpacing.compact, this.borderRadius = GinkgoRadii.pill, this.semanticLabel, });`  <sub>:59</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:83</sub>
- `class GraduateCreditLegend extends StatelessWidget` — Three-item dot legend explaining recognized, pending, and remaining colors.
  <sub>class · features/graduate/graduate_widgets.dart:133</sub>
    - `const GraduateCreditLegend({super.key});`  <sub>:134</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:137</sub>
- `class GraduateCreditProgress extends StatelessWidget` — Numeric fields are projected by Rust; pending credits never reduce the gap.
  <sub>class · features/graduate/graduate_widgets.dart:180</sub>
    - `const GraduateCreditProgress({super.key, required this.progress});`  <sub>:181</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:186</sub>
- `class GraduateDisclosure extends StatefulWidget` — A collapsible block. The page owns the expanded state so a reload can
  <sub>class · features/graduate/graduate_widgets.dart:321</sub>
    - `const GraduateDisclosure({ super.key, required this.title, this.subtitle, this.summary, this.initiallyExpanded = false, this.onExpanded, required this.children, });`  <sub>:322</sub>
    - `State<GraduateDisclosure> createState() => …`  <sub>:340</sub>
- `class GraduateCategoryRow extends StatelessWidget` — One category of the execution report: its credit position and the way into
  <sub>class · features/graduate/graduate_widgets.dart:391</sub>
    - `const GraduateCategoryRow({ super.key, required this.section, required this.onCourses, required this.expanded, required this.onExpanded, });`  <sub>:392</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:406</sub>
