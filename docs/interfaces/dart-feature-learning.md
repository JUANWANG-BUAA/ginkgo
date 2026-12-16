# Flutter 功能域：learning

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/learning/` 的页面、域内组件与模型。

## features/learning/learning_announcement_page.dart

- `class LearningAnnouncementPage extends StatefulWidget`
  <sub>class · features/learning/learning_announcement_page.dart:17</sub>
    - `const LearningAnnouncementPage({ super.key, required this.service, required this.course, required this.announcement, required this.isCurrent, this.column, this.saveFile, });`  <sub>:18</sub>
    - `final bool Function() isCurrent;`  <sub>:32</sub>
    - `State<LearningAnnouncementPage> createState() => …`  <sub>:36</sub>
- `class LearningAnnouncementPageState extends State<LearningAnnouncementPage>`
  <sub>class · features/learning/learning_announcement_page.dart:40</sub>
    - `final detail = RefreshSection<CourseAnnouncementDetail>();`  <sub>:41</sub>
    - `void initState() {…}`  <sub>:44</sub>
    - `void didUpdateWidget(covariant LearningAnnouncementPage oldWidget) {…}`  <sub>:51</sub>
    - `void dispose() {…}`  <sub>:115</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:121</sub>

## features/learning/learning_cards.dart

- `Color learningCourseAccent(String seed, [String courseName = '']) => …` — Deterministic accent color for a SPOC course, shared between course lists,
  <sub>function · features/learning/learning_cards.dart:16</sub>
- `class LearningCourseCard extends StatelessWidget` — Grouped iOS inset row for a SPOC course, using curated subject iconography
  <sub>class · features/learning/learning_cards.dart:21</sub>
    - `const LearningCourseCard({ super.key, required this.course, required this.onTap, this.showTerm = false, });`  <sub>:22</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:36</sub>
- `class LearningCourseHeroCard extends StatelessWidget` — Identity hero card at the top of [LearningCoursePage], combining curated
  <sub>class · features/learning/learning_cards.dart:141</sub>
    - `const LearningCourseHeroCard({ super.key, required this.course, this.onOpenSource, });`  <sub>:142</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:152</sub>
- `class LearningAnnouncementCard extends StatelessWidget` — Announcement row card inside a SPOC course.
  <sub>class · features/learning/learning_cards.dart:279</sub>
    - `const LearningAnnouncementCard({ super.key, required this.announcement, required this.onTap, });`  <sub>:280</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:290</sub>
- `class LearningAssessmentCard extends StatelessWidget` — Read-only assessment row with status iconography and color-coded tags.
  <sub>class · features/learning/learning_cards.dart:345</sub>
    - `const LearningAssessmentCard({ super.key, required this.item, required this.fallbackSummary, });`  <sub>:346</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:356</sub>

## features/learning/learning_course_page.dart

- `enum LearningCourseTab { resources, announcements, assessments }`
  <sub>enum · features/learning/learning_course_page.dart:22</sub>
- `class LearningCoursePage extends StatefulWidget`
  <sub>class · features/learning/learning_course_page.dart:24</sub>
    - `const LearningCoursePage({ super.key, required this.course, required this.service, this.accountId, required this.saveFile, this.isOwnerCurrent, });`  <sub>:25</sub>
    - `final bool Function()? isOwnerCurrent;`  <sub>:38</sub>
    - `State<LearningCoursePage> createState() => …`  <sub>:41</sub>

## features/learning/learning_course_tabs.dart

- `class LearningColumnPicker extends StatelessWidget` — Column picker for SPOC courses exposing multiple announcement or assessment
  <sub>class · features/learning/learning_course_tabs.dart:14</sub>
    - `const LearningColumnPicker({ super.key, required this.title, required this.kind, required this.selected, required this.columns, required this.onSelect, });`  <sub>:15</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:31</sub>
- `class LearningAnnouncementSection extends StatelessWidget` — Announcements tab card for [LearningCoursePage].
  <sub>class · features/learning/learning_course_tabs.dart:53</sub>
    - `const LearningAnnouncementSection({ super.key, required this.accentColor, required this.hasContext, required this.supported, required this.announcementColumn, required this.columns, required this.announcements, required this.onSelectColumn, required this.onRefresh, required this.onOpenAnnouncement, });`  <sub>:54</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:78</sub>
- `class LearningAssessmentSection extends StatelessWidget` — Read-only assessments tab card for [LearningCoursePage].
  <sub>class · features/learning/learning_course_tabs.dart:135</sub>
    - `const LearningAssessmentSection({ super.key, required this.accentColor, required this.hasContext, required this.supported, required this.assessmentColumn, required this.columns, required this.assessments, required this.onSelectColumn, required this.onRefresh, });`  <sub>:136</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:167</sub>

## features/learning/learning_page.dart

- `class LearningPage extends StatefulWidget`
  <sub>class · features/learning/learning_page.dart:20</sub>
    - `const LearningPage({ super.key, required this.service, this.accountId, required this.fileActions, });`  <sub>:21</sub>
    - `State<LearningPage> createState() => …`  <sub>:35</sub>

## features/learning/learning_resource_section.dart

- `class LearningResourceSection extends StatelessWidget` — 课程资料的目录浏览区：动态面包屑、按需筛选与分页、分类文件图标。
  <sub>class · features/learning/learning_resource_section.dart:19</sub>
    - `const LearningResourceSection({ super.key, required this.path, required this.page, required this.items, required this.resourceQuery, required this.resources, required this.supported, required this.hasContext, required this.saveFile, required this.contextToken, required this.onQueryChanged, required this.onNavigate, required this.onRefresh, required this.onDownload, required this.isCurrent, this.accentColor = GinkgoColors.accent, this.onOpenSource, });`  <sub>:20</sub>
    - `final void Function(List<CourseResource> nextPath, int nextPage) onNavigate;`  <sub>:50</sub>
    - `final Future<LearningDownload> Function(CourseResource item) onDownload;`  <sub>:52</sub>
    - `final bool Function() isCurrent;`  <sub>:53</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:60</sub>

## features/learning/learning_snapshots_page.dart

- `class LearningSnapshotsPage extends StatefulWidget`
  <sub>class · features/learning/learning_snapshots_page.dart:8</sub>
    - `const LearningSnapshotsPage({super.key, required this.gateway});`  <sub>:9</sub>
    - `State<LearningSnapshotsPage> createState() => …`  <sub>:12</sub>

## features/learning/learning_widgets.dart

- `class LearningFileButton extends StatefulWidget`
  <sub>class · features/learning/learning_widgets.dart:11</sub>
    - `const LearningFileButton({ super.key, required this.download, required this.saveFile, required this.isCurrent, required this.contextToken, this.tint, this.fullWidth = false, });`  <sub>:12</sub>
    - `final Future<LearningDownload> Function() download;`  <sub>:22</sub>
    - `final bool Function() isCurrent;`  <sub>:24</sub>
    - `State<LearningFileButton> createState() => …`  <sub>:30</sub>
- `class LearningFileButtonState extends State<LearningFileButton>`
  <sub>class · features/learning/learning_widgets.dart:33</sub>
    - `bool busy = false;`  <sub>:34</sub>
    - `int epoch = 0;`  <sub>:37</sub>
    - `bool current(int e) => …`  <sub>:39</sub>
    - `void didUpdateWidget(covariant LearningFileButton oldWidget) {…}`  <sub>:46</sub>
    - `Future<void> save() async {…}`  <sub>:56</sub>
    - `Future<void> open() async {…}`  <sub>:86</sub>
    - `void dispose() {…}`  <sub>:97</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:103</sub>
- `class LearningReadStatus<T> extends StatelessWidget`
  <sub>class · features/learning/learning_widgets.dart:156</sub>
    - `const LearningReadStatus({ super.key, required this.title, required this.section, required this.supported, required this.onRefresh, });`  <sub>:157</sub>
    - `Widget build(BuildContext context) => …`  <sub>:171</sub>
- `class LearningText extends StatelessWidget`
  <sub>class · features/learning/learning_widgets.dart:192</sub>
    - `const LearningText( this.text, { super.key, this.heading = false, this.warning = false, });`  <sub>:193</sub>
    - `Widget build(BuildContext context) => …`  <sub>:204</sub>
- `bool presentText(String? value) => …`
  <sub>function · features/learning/learning_widgets.dart:223</sub>
- `Uri? httpsUri(String source) {…}`
  <sub>function · features/learning/learning_widgets.dart:225</sub>
