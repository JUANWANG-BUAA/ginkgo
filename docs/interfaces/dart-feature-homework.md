# Flutter 功能域：homework

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/homework/` 的页面、域内组件与模型。

## 目录

- [features/homework/homework_detail_page.dart](#featureshomeworkhomeworkdetailpagedart) (1)
- [features/homework/homework_detail_sections.dart](#featureshomeworkhomeworkdetailsectionsdart) (4)
- [features/homework/homework_files_panel.dart](#featureshomeworkhomeworkfilespaneldart) (1)
- [features/homework/homework_files_widgets.dart](#featureshomeworkhomeworkfileswidgetsdart) (11)
- [features/homework/homework_list_entries.dart](#featureshomeworkhomeworklistentriesdart) (5)
- [features/homework/homework_list_slivers.dart](#featureshomeworkhomeworklistsliversdart) (1)
- [features/homework/homework_page.dart](#featureshomeworkhomeworkpagedart) (1)
- [features/homework/homework_visuals.dart](#featureshomeworkhomeworkvisualsdart) (1)
- [features/homework/homework_widgets.dart](#featureshomeworkhomeworkwidgetsdart) (3)

## features/homework/homework_detail_page.dart

- `class HomeworkDetailPage extends StatefulWidget`
  <sub>class · features/homework/homework_detail_page.dart:20</sub>
    - `const HomeworkDetailPage({ super.key, required this.item, required this.fileActions, required this.service, this.taskService, this.storageRoot, this.openTaskOnLinked = true, this.embedded = false, this.onClose, this.now, });`  <sub>:21</sub>
    - `final DateTime Function()? now;` — An instant, converted to Beijing wall time for presentation.  <sub>:46</sub>
    - `State<HomeworkDetailPage> createState() => …`  <sub>:49</sub>

## features/homework/homework_detail_sections.dart

- `class HomeworkDetailHeroCard extends StatelessWidget` — Top identity banner on [HomeworkDetailPage] matching the course accent
  <sub>class · features/homework/homework_detail_sections.dart:15</sub>
    - `const HomeworkDetailHeroCard({ super.key, required this.item, required this.effectiveStatus, required this.effectiveDueAt, required this.clock, });`  <sub>:16</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:30</sub>
- `class HomeworkDeadlineCard extends StatelessWidget` — State-aware deadline / receipt summary card (`Key('homework-deadline-summary')`).
  <sub>class · features/homework/homework_detail_sections.dart:110</sub>
    - `const HomeworkDeadlineCard({ super.key, required this.submitted, required this.statusLabel, required this.dueAt, required this.submittedAt, required this.clock, });`  <sub>:111</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:127</sub>
- `class HomeworkDescriptionSection extends StatelessWidget` — Assignment description card with cleaned plain-text paragraphs or a calm
  <sub>class · features/homework/homework_detail_sections.dart:315</sub>
    - `const HomeworkDescriptionSection({ super.key, required this.content, this.accentColor = GinkgoColors.accent, });`  <sub>:316</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:326</sub>
- `class HomeworkMetadataSection extends StatelessWidget` — Grouped iOS LabeledContent card replacing stacked `_field` boxes.
  <sub>class · features/homework/homework_detail_sections.dart:363</sub>
    - `const HomeworkMetadataSection({ super.key, required this.item, required this.detail, this.submitted = false, });`  <sub>:364</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:376</sub>

## features/homework/homework_files_panel.dart

- `class HomeworkFilesPanel extends StatefulWidget`
  <sub>class · features/homework/homework_files_panel.dart:15</sub>
    - `const HomeworkFilesPanel({ super.key, required this.assignmentId, required this.title, required this.course, required this.gateway, this.refreshGeneration = 0, this.onSubmitted, required this.pickFile, required this.saveFile, });`  <sub>:16</sub>
    - `State<HomeworkFilesPanel> createState() => …`  <sub>:36</sub>

## features/homework/homework_files_widgets.dart

- `String homeworkSubmitMethodLabel(String method) => …` — 学校提交方式的中文名。未识别的取值原样保留，便于排查协议变化。
  <sub>function · features/homework/homework_files_widgets.dart:10</sub>
- `String homeworkAttachmentKindLabel(String kind) => …` — 附件种类的中文名。
  <sub>function · features/homework/homework_files_widgets.dart:21</sub>
- `String homeworkCapabilityLabel(String capability) => …` — 提交能力的中文名。
  <sub>function · features/homework/homework_files_widgets.dart:32</sub>
- `String homeworkCapabilityStateLabel(String state) => …` — 提交能力状态的中文名。
  <sub>function · features/homework/homework_files_widgets.dart:44</sub>
- `class HomeworkSubmitSummary extends StatelessWidget` — 作业提交方式与次数摘要（统一使用 iOS Key-Value 键值行，替代倒置排版）。
  <sub>class · features/homework/homework_files_widgets.dart:55</sub>
    - `const HomeworkSubmitSummary({super.key, required this.data});`  <sub>:56</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:61</sub>
- `class HomeworkAttachmentList extends StatelessWidget` — 作业附件列表：使用真实文件类型图标 + 类型徽标 + 克制的保存入口。
  <sub>class · features/homework/homework_files_widgets.dart:87</sub>
    - `const HomeworkAttachmentList({ super.key, required this.attachments, required this.busy, required this.onDownload, });`  <sub>:88</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:102</sub>
- `class HomeworkCapabilityNotes extends StatelessWidget` — 不可用的提交能力说明。能力不可用时必须说明原因，避免用户反复重试。
  <sub>class · features/homework/homework_files_widgets.dart:203</sub>
    - `const HomeworkCapabilityNotes({ super.key, required this.capabilities, required this.methods, });`  <sub>:204</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:214</sub>
- `class HomeworkSubmitActions extends StatelessWidget` — 个人文件作答的上传与提交操作区。
  <sub>class · features/homework/homework_files_widgets.dart:255</sub>
    - `const HomeworkSubmitActions({ super.key, required this.limitBytes, required this.receipt, required this.uncertain, required this.busy, required this.blocked, required this.onUpload, required this.onSubmit, });`  <sub>:256</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:276</sub>
- `class HomeworkPendingSubmissionNotice extends StatelessWidget` — 本机待确认提交的提示与回查入口。
  <sub>class · features/homework/homework_files_widgets.dart:369</sub>
    - `const HomeworkPendingSubmissionNotice({ super.key, required this.count, required this.busy, required this.onReconcile, });`  <sub>:370</sub>
    - `Widget build(BuildContext context) => …`  <sub>:382</sub>
- `class HomeworkFeedbackNote extends StatelessWidget` — 作业的教师评语与退回说明。
  <sub>class · features/homework/homework_files_widgets.dart:409</sub>
    - `const HomeworkFeedbackNote({super.key, required this.data});`  <sub>:410</sub>
    - `Widget build(BuildContext context) => …`  <sub>:415</sub>
- `class HomeworkBlockedNote extends StatelessWidget` — 作业提交被阻断时的原因说明。
  <sub>class · features/homework/homework_files_widgets.dart:438</sub>
    - `const HomeworkBlockedNote({ super.key, required this.blockedReason, required this.canSubmit, });`  <sub>:439</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:449</sub>

## features/homework/homework_list_entries.dart

- `sealed class HomeworkRowEntry` — Flattened lazy row entry consumed by [SliverList.builder] on [HomeworkPage].
  <sub>class · features/homework/homework_list_entries.dart:10</sub>
    - `const HomeworkRowEntry();`  <sub>:11</sub>
- `class HomeworkGroupHeaderEntry extends HomeworkRowEntry`
  <sub>class · features/homework/homework_list_entries.dart:14</sub>
    - `const HomeworkGroupHeaderEntry({ required this.title, required this.badge, required this.icon, required this.iconColor, });`  <sub>:15</sub>
- `class HomeworkItemEntry extends HomeworkRowEntry`
  <sub>class · features/homework/homework_list_entries.dart:28</sub>
    - `const HomeworkItemEntry({ required this.item, required this.isFirst, required this.isLast, this.emphasized = false, this.showCourseSubtitle = true, });`  <sub>:29</sub>
- `class HomeworkArchiveToggleEntry extends HomeworkRowEntry`
  <sub>class · features/homework/homework_list_entries.dart:44</sub>
    - `const HomeworkArchiveToggleEntry({ required this.title, required this.subtitle, required this.expanded, required this.isFirst, required this.isLast, required this.onToggle, });`  <sub>:45</sub>
- `List<HomeworkRowEntry> buildHomeworkRowEntries({ required List<HomeworkItem> visible, required int filter, required bool hasSearch, required DateTime clock, required bool olderOverdueExpanded, required VoidCallback? onToggleOlderOverdue, required bool allSubmittedExpanded, required VoidCallback? onToggleAllSubmitted, }) {…}` — Groups visible assignments into scannable sections and archive toggles
  <sub>function · features/homework/homework_list_entries.dart:116</sub>

## features/homework/homework_list_slivers.dart

- `List<Widget> buildHomeworkListSlivers({ required BuildContext context, required HomeworkResponse data, required List<HomeworkItem> visible, required int matchingCount, required int unknown, required int filter, required bool includeTeaching, required bool allPersonalSubmitted, required String search, required DateTime clock, required AcademicGateway service, required PlatformActions fileActions, required ValueChanged<int> onToggleFilter, required VoidCallback onShowAll, required VoidCallback onClearFilters, bool olderOverdueExpanded = false, VoidCallback? onToggleOlderOverdue, bool allSubmittedExpanded = false, VoidCallback? onToggleAllSubmitted, String? selectedId, ValueChanged<HomeworkItem>? onSelectItem, }) {…}` — Builds the optional unknown-status filter, count header, grouped lazy
  <sub>function · features/homework/homework_list_slivers.dart:34</sub>

## features/homework/homework_page.dart

- `class HomeworkPage extends StatefulWidget`
  <sub>class · features/homework/homework_page.dart:24</sub>
    - `const HomeworkPage({ super.key, required this.service, required this.fileActions, this.initialFilter = 0, this.now, });`  <sub>:25</sub>
    - `State<HomeworkPage> createState() => …`  <sub>:41</sub>

## features/homework/homework_visuals.dart

- `class HomeworkTelemetryCard extends StatelessWidget` — Compact interactive progress & scope card for [HomeworkPage] built on
  <sub>class · features/homework/homework_visuals.dart:13</sub>
    - `const HomeworkTelemetryCard({ super.key, required this.pending, required this.submitted, required this.overdue, required this.unknown, required this.overduePending, required this.termCode, required this.demo, this.selectedFilter = 0, this.onSelectFilter, this.onManageRange, });`  <sub>:14</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:44</sub>

## features/homework/homework_widgets.dart

- `String homeworkFilterLabel(int value) => …` — 作业状态筛选文案。取值与 [HomeworkPage] 的筛选器一一对应。
  <sub>function · features/homework/homework_widgets.dart:12</sub>
- `class HomeworkStatusBadge extends StatelessWidget` — 作业状态徽标。统一复用 [GinkgoBadge]（图标 + 颜色 + 文案）。
  <sub>class · features/homework/homework_widgets.dart:21</sub>
    - `const HomeworkStatusBadge({ super.key, required this.status, required this.dueAt, required this.clock, });`  <sub>:22</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:34</sub>
- `class HomeworkItemTile extends StatelessWidget` — 作业列表项：采用统一渐进式卡片层级（状态/倒计时徽标 + 标题 + 课程色标与截止时间）。
  <sub>class · features/homework/homework_widgets.dart:69</sub>
    - `const HomeworkItemTile({ super.key, required this.item, required this.clock, required this.onTap, this.emphasized = false, this.showCourseSubtitle = true, });`  <sub>:70</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:86</sub>
