# Flutter 功能域：schedule

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/schedule/` 的页面、域内组件与模型。

## 目录

- [features/schedule/schedule_controls.dart](#featuresscheduleschedulecontrolsdart) (1)
- [features/schedule/schedule_course_detail.dart](#featuresscheduleschedulecoursedetaildart) (1)
- [features/schedule/schedule_day_strip.dart](#featuresschedulescheduledaystripdart) (1)
- [features/schedule/schedule_desktop_inspector.dart](#featuresschedulescheduledesktopinspectordart) (1)
- [features/schedule/schedule_export_and_custom_sheets.dart](#featuresschedulescheduleexportandcustomsheetsdart) (7)
- [features/schedule/schedule_grid.dart](#featuresscheduleschedulegriddart) (1)
- [features/schedule/schedule_grid_course_block.dart](#featuresscheduleschedulegridcourseblockdart) (1)
- [features/schedule/schedule_grid_layout.dart](#featuresscheduleschedulegridlayoutdart) (1)
- [features/schedule/schedule_page.dart](#featuresscheduleschedulepagedart) (1)
- [features/schedule/schedule_style.dart](#featuresscheduleschedulestyledart) (6)
- [features/schedule/schedule_views.dart](#featuresschedulescheduleviewsdart) (3)
- [features/schedule/schedule_week_strip.dart](#featuresschedulescheduleweekstripdart) (1)
- [features/schedule/schedule_widgets.dart](#featuresscheduleschedulewidgetsdart) (11)

## features/schedule/schedule_controls.dart

- `class ScheduleControls extends StatelessWidget` — Compact iOS Calendar-style top header replacing stacked title & control cards.
  <sub>class · features/schedule/schedule_controls.dart:13</sub>
    - `const ScheduleControls({ super.key, required this.snapshot, required this.terms, required this.weeks, required this.selectedTerm, required this.selectedWeek, required this.busy, required this.searchActive, required this.onSelectTerm, required this.onSelectWeek, required this.onToggleSearch, required this.onRefresh, this.canExport, this.onExportIcs, this.onAddCustomCourse, this.examMode = false, this.desktopViewModeBar, });`  <sub>:14</sub>
    - `final Future<void> Function(String termId) onSelectTerm;`  <sub>:40</sub>
    - `final void Function(int week) onSelectWeek;`  <sub>:41</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:51</sub>

## features/schedule/schedule_course_detail.dart

- `class ScheduleCourseDetailPage extends StatelessWidget` — The pushed course detail page.
  <sub>class · features/schedule/schedule_course_detail.dart:14</sub>
    - `const ScheduleCourseDetailPage({ super.key, required this.course, required this.termName, required this.weekNumber, required this.week, required this.dayTitle, this.onOpenCheckIn, });`  <sub>:15</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:32</sub>

## features/schedule/schedule_day_strip.dart

- `class ScheduleDayStrip extends StatelessWidget` — iOS Apple Calendar-style 7-day circular date selector with colored course
  <sub>class · features/schedule/schedule_day_strip.dart:12</sub>
    - `const ScheduleDayStrip({ super.key, required this.weekStart, required this.selectedDay, required this.onSelected, this.dayCourses = const {}, });`  <sub>:13</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:27</sub>

## features/schedule/schedule_desktop_inspector.dart

- `class ScheduleDesktopInspector extends StatelessWidget` — Right-hand course detail drawer rendered inline beside the schedule on wide
  <sub>class · features/schedule/schedule_desktop_inspector.dart:13</sub>
    - `const ScheduleDesktopInspector({ super.key, required this.course, required this.termName, required this.weekNumber, required this.week, required this.dayTitle, this.onOpenCheckIn, required this.onClose, });`  <sub>:14</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:34</sub>

## features/schedule/schedule_export_and_custom_sheets.dart

- `enum ScheduleExportFormat { ics, wakeup }`
  <sub>enum · features/schedule/schedule_export_and_custom_sheets.dart:12</sub>
- `class ScheduleExportChoice`
  <sub>class · features/schedule/schedule_export_and_custom_sheets.dart:14</sub>
    - `const ScheduleExportChoice({required this.format, required this.selectedIds});`  <sub>:15</sub>
- `class CustomCourseEditorOutcome`
  <sub>class · features/schedule/schedule_export_and_custom_sheets.dart:21</sub>
    - `const CustomCourseEditorOutcome({this.saved, this.deletedId});`  <sub>:22</sub>
- `Future<ScheduleExportChoice?> showScheduleExportSheet( BuildContext context, { required List<ScheduleCourse> courses, required int weekNumber, }) {…}` — Modal sheet letting the user choose export format (`.ics` or WakeUp) and
  <sub>function · features/schedule/schedule_export_and_custom_sheets.dart:30</sub>
- `Future<void> showCustomCourseEditorSheet( BuildContext context, { required int initialWeek, required String termId, required Future<void> Function(CustomCourseEditorOutcome) commit, CustomScheduleCourse? existing, }) => …` — Modal editor for adding, editing, or deleting a local-only custom course.
  <sub>function · features/schedule/schedule_export_and_custom_sheets.dart:176</sub>
- `LearningDownload buildScheduleExportDownload({ required ScheduleResponse snapshot, required List<ScheduleCourse> courses, required ScheduleExportChoice choice, }) => …` — Builds the exported `.ics` or WakeUp download payload for [choice].
  <sub>function · features/schedule/schedule_export_and_custom_sheets.dart:522</sub>
- `Future<ScheduleCourse?> showScheduleConflictSheet( BuildContext context, List<ScheduleCourse> overlap, ) => …` — Modal picker shown when multiple courses overlap in the same timetable slot.
  <sub>function · features/schedule/schedule_export_and_custom_sheets.dart:546</sub>

## features/schedule/schedule_grid.dart

- `class ScheduleGrid extends StatefulWidget` — Full-week 7-column iOS timetable card.
  <sub>class · features/schedule/schedule_grid.dart:20</sub>
    - `const ScheduleGrid({ super.key, required this.courses, required this.onCourseTap, this.onConflictTap, this.onSwipeWeek, this.weekStart, });`  <sub>:21</sub>
    - `State<ScheduleGrid> createState() => …`  <sub>:36</sub>

## features/schedule/schedule_grid_course_block.dart

- `class ScheduleGridCourseBlock extends StatelessWidget` — Pastel iOS timetable block with a saturated top accent bar and room tag.
  <sub>class · features/schedule/schedule_grid_course_block.dart:9</sub>
    - `const ScheduleGridCourseBlock({ super.key, required this.course, required this.onTap, this.overlapCount = 1, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:24</sub>

## features/schedule/schedule_grid_layout.dart

- `class ScheduleGridLayout` — Where each course sits inside its day column, plus the section times.
  <sub>class · features/schedule/schedule_grid_layout.dart:43</sub>
    - `const ScheduleGridLayout({ required this.placements, required this.times, required this.sectionCount, });`  <sub>:44</sub>

## features/schedule/schedule_page.dart

- `class SchedulePage extends StatefulWidget`
  <sub>class · features/schedule/schedule_page.dart:27</sub>
    - `const SchedulePage({ super.key, required this.service, this.fileActions = const PlatformActions(), this.accountId, this.onOpenCheckIn, this.initialViewMode = ScheduleViewMode.weekGrid, });`  <sub>:28</sub>
    - `State<SchedulePage> createState() => …`  <sub>:42</sub>

## features/schedule/schedule_style.dart

- `TextStyle scheduleSecondary(BuildContext context) => …` — Quiet secondary text used across the schedule surface.
  <sub>function · features/schedule/schedule_style.dart:12</sub>
- `Color courseColor(BuildContext context, String? value, [String name = '']) {…}`
  <sub>function · features/schedule/schedule_style.dart:16</sub>
- `String courseDetail(ScheduleCourse course) {…}`
  <sub>function · features/schedule/schedule_style.dart:41</sub>
- `String shortDate(String date) {…}`
  <sub>function · features/schedule/schedule_style.dart:51</sub>
- `int? scheduleTodayColumn(String? weekStart) {…}` — Column of today inside a week that starts on [weekStart], counting from 1.
  <sub>function · features/schedule/schedule_style.dart:61</sub>
- `String scheduleDayTitle(int day, String? weekStart) {…}` — Title of one weekday inside a week, e.g. `周一 · 10/19 · 今天`.
  <sub>function · features/schedule/schedule_style.dart:71</sub>

## features/schedule/schedule_views.dart

- `class ScheduleCourseBrowser extends StatelessWidget` — Main schedule viewport: full 7-day iOS week timetable card by default,
  <sub>class · features/schedule/schedule_views.dart:16</sub>
    - `const ScheduleCourseBrowser({ super.key, required this.snapshot, required this.courses, required this.days, required this.weeks, required this.mode, required this.search, required this.searchVisible, required this.selectedDay, required this.onSelectedDay, required this.onSearchChanged, required this.onCourseTap, this.onConflictTap, this.onSwipeWeek, });`  <sub>:17</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:48</sub>
- `class ScheduleSemesterWeeks extends StatelessWidget` — The teaching weeks of the term, presented as an iOS grouped list.
  <sub>class · features/schedule/schedule_views.dart:169</sub>
    - `const ScheduleSemesterWeeks({ super.key, required this.weeks, required this.onSelected, });`  <sub>:170</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:179</sub>
- `class ScheduleExamList extends StatelessWidget` — The exam schedule of the term, styled after iOS Academic cards.
  <sub>class · features/schedule/schedule_views.dart:240</sub>
    - `const ScheduleExamList({ super.key, required this.exams, this.graduatePortal = false, });`  <sub>:241</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:250</sub>

## features/schedule/schedule_week_strip.dart

- `class ScheduleWeekStrip extends StatefulWidget` — Owns week-chip measurement, scrolling and post-layout synchronization.
  <sub>class · features/schedule/schedule_week_strip.dart:7</sub>
    - `const ScheduleWeekStrip({ super.key, required this.weeks, required this.selectedWeek, required this.onSelected, });`  <sub>:8</sub>
    - `State<ScheduleWeekStrip> createState() => …`  <sub>:18</sub>

## features/schedule/schedule_widgets.dart

- `enum ScheduleViewMode` — How the schedule page presents the confirmed snapshot.
  <sub>enum · features/schedule/schedule_widgets.dart:16</sub>
- `String scheduleViewModeLabel(ScheduleViewMode mode) => …` — Short label of a view mode.
  <sub>function · features/schedule/schedule_widgets.dart:31</sub>
- `String scheduleViewModeDescription(ScheduleViewMode mode) => …` — Label of a view mode in the large-text picker, where the grid hint has to
  <sub>function · features/schedule/schedule_widgets.dart:40</sub>
- `class ScheduleCourseRow extends StatelessWidget` — iOS Calendar-style course row in the daily schedule list.
  <sub>class · features/schedule/schedule_widgets.dart:48</sub>
    - `const ScheduleCourseRow({super.key, required this.course, this.onTap});`  <sub>:49</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:54</sub>
- `class ScheduleDetailLine extends StatelessWidget` — One label/value line in the pushed course detail page.
  <sub>class · features/schedule/schedule_widgets.dart:211</sub>
    - `const ScheduleDetailLine({ super.key, required this.label, required this.value, });`  <sub>:212</sub>
    - `Widget build(BuildContext context) => …`  <sub>:219</sub>
- `class ScheduleChevronRow extends StatelessWidget` — A tappable row that reveals the next screen, with a trailing chevron.
  <sub>class · features/schedule/schedule_widgets.dart:224</sub>
    - `const ScheduleChevronRow({ super.key, required this.child, required this.onTap, });`  <sub>:225</sub>
    - `Widget build(BuildContext context) => …`  <sub>:234</sub>
- `class ScheduleSection extends StatelessWidget` — A group of rows under an optional section title.
  <sub>class · features/schedule/schedule_widgets.dart:259</sub>
    - `const ScheduleSection({ super.key, required this.children, this.title, this.footer, });`  <sub>:260</sub>
    - `Widget build(BuildContext context) => …`  <sub>:271</sub>
- `class ScheduleLoadingSection extends StatelessWidget` — A section that reports the first load of a snapshot.
  <sub>class · features/schedule/schedule_widgets.dart:279</sub>
    - `const ScheduleLoadingSection({super.key, this.label = '正在读取课表…'});`  <sub>:280</sub>
    - `Widget build(BuildContext context) => …`  <sub>:284</sub>
- `class ScheduleNoticeBanner extends StatelessWidget` — Non-fatal schedule status/stale notice banner with retry action.
  <sub>class · features/schedule/schedule_widgets.dart:289</sub>
    - `const ScheduleNoticeBanner({ super.key, required this.message, required this.busy, required this.onRetry, });`  <sub>:290</sub>
    - `Widget build(BuildContext context) => …`  <sub>:302</sub>
- `class ScheduleViewModeSwitch extends StatelessWidget` — Switches between week grid, day list, semester overview, and exam list,
  <sub>class · features/schedule/schedule_widgets.dart:329</sub>
    - `const ScheduleViewModeSwitch({ super.key, required this.viewMode, required this.onChanged, this.compact = false, });`  <sub>:330</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:342</sub>
- `class ScheduleLocalFeedback extends StatelessWidget` — A local edit or file export should never offer a network refresh as retry.
  <sub>class · features/schedule/schedule_widgets.dart:392</sub>
    - `const ScheduleLocalFeedback({ super.key, required this.message, required this.error, });`  <sub>:393</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:403</sub>
