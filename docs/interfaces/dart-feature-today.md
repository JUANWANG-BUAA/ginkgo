# Flutter 功能域：today

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/today/` 的页面、域内组件与模型。

## 目录

- [features/today/today_action_row.dart](#featurestodaytodayactionrowdart) (1)
- [features/today/today_checkin_section.dart](#featurestodaytodaycheckinsectiondart) (1)
- [features/today/today_course_focus.dart](#featurestodaytodaycoursefocusdart) (3)
- [features/today/today_course_list.dart](#featurestodaytodaycourselistdart) (3)
- [features/today/today_course_section.dart](#featurestodaytodaycoursesectiondart) (2)
- [features/today/today_desktop_board.dart](#featurestodaytodaydesktopboarddart) (2)
- [features/today/today_desktop_course.dart](#featurestodaytodaydesktopcoursedart) (1)
- [features/today/today_exam_section.dart](#featurestodaytodayexamsectiondart) (1)
- [features/today/today_grade_notice_banner.dart](#featurestodaytodaygradenoticebannerdart) (1)
- [features/today/today_homework_section.dart](#featurestodaytodayhomeworksectiondart) (2)
- [features/today/today_notices_section.dart](#featurestodaytodaynoticessectiondart) (1)
- [features/today/today_page.dart](#featurestodaytodaypagedart) (1)
- [features/today/today_page_actions.dart](#featurestodaytodaypageactionsdart) (2)
- [features/today/today_page_header.dart](#featurestodaytodaypageheaderdart) (4)
- [features/today/today_presentation.dart](#featurestodaytodaypresentationdart) (2)
- [features/today/today_status_strip.dart](#featurestodaytodaystatusstripdart) (1)
- [features/today/today_tasks_section.dart](#featurestodaytodaytaskssectiondart) (2)

## features/today/today_action_row.dart

- `class TodayActionRow extends StatelessWidget` — Dashboard action rows reflow naturally and retain a 48dp minimum target.
  <sub>class · features/today/today_action_row.dart:7</sub>
    - `const TodayActionRow({ super.key, required this.title, this.subtitle, this.status, this.statusColor, this.trailing, this.onTap, this.emphasized = false, this.summary = false, this.caption = false, });`  <sub>:8</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:34</sub>

## features/today/today_checkin_section.dart

- `class TodayCheckInSection extends StatelessWidget` — The sign-in state of today's courses.
  <sub>class · features/today/today_checkin_section.dart:21</sub>
    - `const TodayCheckInSection({ super.key, required this.section, required this.now, required this.onRetry, required this.onOpen, this.hasCoursesToday = true, this.todaySchedule, this.personal, this.homework, this.handledByCourses = false, this.fusedCourseIds = const {}, });`  <sub>:22</sub>
    - `static List<CheckInCourse> personalCourses( CheckInResponse? data, { CourseVisibility? visibility, HomeworkResponse? homework, TodayResponse? todaySchedule, }) {…}`  <sub>:47</sub>
    - `static List<CheckInCourse> pendingCourses( CheckInResponse? data, { CourseVisibility? visibility, HomeworkResponse? homework, TodayResponse? todaySchedule, }) {…}`  <sub>:63</sub>
    - `static StatusChip chip(CheckInStatus status) => …`  <sub>:85</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:92</sub>

## features/today/today_course_focus.dart

- `class TodayCourseWindow` — Presentation-only interpretation of the existing Today clock range.
  <sub>class · features/today/today_course_focus.dart:15</sub>
    - `const TodayCourseWindow(this.starts, this.ends);`  <sub>:16</sub>
    - `static TodayCourseWindow? parse(String date, String? time) {…}`  <sub>:23</sub>
    - `String status(DateTime now) => …`  <sub>:38</sub>
- `class TodayCoursePreview` — The focus row and the standalone check-in list must agree on which
  <sub>class · features/today/today_course_focus.dart:47</sub>
    - `factory TodayCoursePreview( TodayResponse data, DateTime now, { bool expanded = false, List<CheckInCourse> checkins = const [], }) {…}`  <sub>:55</sub>
    - `Set<String> get fusedIds => …`  <sub>:94</sub>
- `class TodayCourseFocus extends StatelessWidget`
  <sub>class · features/today/today_course_focus.dart:99</sub>
    - `const TodayCourseFocus({ super.key, required this.data, required this.now, this.onOpen, this.stale = false, this.showUpcoming = true, this.preview, this.onOpenCheckIn, });`  <sub>:100</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:122</sub>

## features/today/today_course_list.dart

- `class TodayCourseRow extends StatelessWidget` — Keep course times on a visible axis, like the native Today views. At large
  <sub>class · features/today/today_course_list.dart:10</sub>
    - `const TodayCourseRow({ super.key, required this.course, required this.status, this.checkin, this.onOpenCheckIn, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:28</sub>
- `class TodayCourseEmpty extends StatelessWidget` — Empty / unconfirmed course state. Large type stacks the identity above the
  <sub>class · features/today/today_course_list.dart:147</sub>
    - `const TodayCourseEmpty({ super.key, required this.error, required this.onOpenSchedule, });`  <sub>:148</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:158</sub>
- `class TodayCourseEmptyBadge extends StatelessWidget` — The icon tile that marks an empty or unconfirmed course list.
  <sub>class · features/today/today_course_list.dart:277</sub>
    - `const TodayCourseEmptyBadge({ super.key, required this.icon, required this.accent, required this.failed, required this.size, required this.iconSize, required this.radius, });`  <sub>:278</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:294</sub>

## features/today/today_course_section.dart

- `class TodayCoursePlaceholder extends StatelessWidget` — Shown until the first course payload lands. The section keeps the same
  <sub>class · features/today/today_course_section.dart:18</sub>
    - `const TodayCoursePlaceholder({ super.key, required this.loading, required this.error, required this.onRetry, });`  <sub>:19</sub>
    - `Widget build(BuildContext context) => …`  <sub>:31</sub>
- `class TodayCourseSection extends StatelessWidget` — The loaded "today's courses" section: timeline focus card, fused inline
  <sub>class · features/today/today_course_section.dart:47</sub>
    - `const TodayCourseSection({ super.key, required this.data, required this.now, required this.loading, required this.error, required this.expanded, required this.onToggleExpanded, required this.onRetry, this.onOpenSchedule, this.demo = false, this.checkinSection, this.preview, this.onCheckInRetry, this.onOpenCheckIn, });`  <sub>:48</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:82</sub>

## features/today/today_desktop_board.dart

- `class TodayDesktopBoard extends StatelessWidget` — Keep the two agenda groups mounted when large text needs one column.
  <sub>class · features/today/today_desktop_board.dart:12</sub>
    - `const TodayDesktopBoard({ super.key, required this.statusStrip, required this.gradeNoticeBanner, required this.courseSection, required this.homeworkSection, required this.checkInSection, required this.examSection, required this.tasksSection, required this.allQuiet, required this.allQuietView, this.onOpenFeature, });`  <sub>:13</sub>
    - `Widget build(BuildContext context) => …`  <sub>:39</sub>
- `class TodayDesktopShortcuts extends StatelessWidget` — Use the free space beside the date. At larger text sizes or in narrow panes
  <sub>class · features/today/today_desktop_board.dart:108</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:151</sub>

## features/today/today_desktop_course.dart

- `class TodayDesktopCourse extends StatelessWidget`
  <sub>class · features/today/today_desktop_course.dart:8</sub>
    - `const TodayDesktopCourse({ super.key, required this.title, required this.status, required this.time, required this.place, required this.interactive, this.progress, this.badge, });`  <sub>:9</sub>
    - `Widget build(BuildContext context) => …`  <sub>:47</sub>

## features/today/today_exam_section.dart

- `class TodayExamSection extends StatefulWidget`
  <sub>class · features/today/today_exam_section.dart:14</sub>
    - `const TodayExamSection({ super.key, required this.service, required this.now, this.refreshToken = 0, this.onOpen, this.onVisibilityChanged, this.onWeekNumberChanged, });`  <sub>:15</sub>
    - `State<TodayExamSection> createState() => …`  <sub>:33</sub>

## features/today/today_grade_notice_banner.dart

- `class TodayGradeNoticeBanner extends StatefulWidget` — Lightweight, privacy-safe banner shown on TodayPage when a local grade diff
  <sub>class · features/today/today_grade_notice_banner.dart:12</sub>
    - `const TodayGradeNoticeBanner({ super.key, required this.accountId, required this.localStore, this.refreshToken = 0, this.onOpenGrades, });`  <sub>:13</sub>
    - `State<TodayGradeNoticeBanner> createState() => …`  <sub>:27</sub>

## features/today/today_homework_section.dart

- `class TodayHomeworkSummary` — The exact rows rendered on the dashboard, also used to avoid hiding an
  <sub>class · features/today/today_homework_section.dart:18</sub>
    - `final pending = <HomeworkItem>[];`  <sub>:37</sub>
    - `int unknownCount = 0;`  <sub>:38</sub>
    - `late final visible = pending.take(3).toList(growable: false);`  <sub>:39</sub>
- `class TodayHomeworkSection extends StatelessWidget` — A separate read can finish before or after today's timetable.
  <sub>class · features/today/today_homework_section.dart:47</sub>
    - `const TodayHomeworkSection({ super.key, required this.section, this.summary, required this.onRetry, this.onOpen, this.onOpenItem, this.now, });`  <sub>:48</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:67</sub>

## features/today/today_notices_section.dart

- `class TodayNoticesSection extends StatefulWidget` — Public notices never block the dashboard or schedule personal alerts.
  <sub>class · features/today/today_notices_section.dart:12</sub>
    - `const TodayNoticesSection({ super.key, required this.news, required this.departments, required this.now, required this.refreshToken, required this.open, });`  <sub>:13</sub>
    - `State<TodayNoticesSection> createState() => …`  <sub>:27</sub>

## features/today/today_page.dart

- `class TodayPage extends StatefulWidget`
  <sub>class · features/today/today_page.dart:39</sub>
    - `const TodayPage({ super.key, required this.service, required this.fileActions, this.verifiedRoute, this.accountName, this.accountId, this.storageRoot, this.now, this.onOpenFeature, });`  <sub>:40</sub>
    - `final DateTime Function()? now;` — An instant, converted to Beijing wall time for presentation.  <sub>:64</sub>
    - `State<TodayPage> createState() => …`  <sub>:66</sub>

## features/today/today_page_actions.dart

- `class TodayNavigator` — Opens the pages the today dashboard links to. Only one route may be
  <sub>class · features/today/today_page_actions.dart:17</sub>
    - `bool get opening => …` — True while a linked page is being opened.  <sub>:21</sub>
    - `Future<void> openTasks( BuildContext context, { required MirrorService service, required PlatformActions fileActions, required String? storageRoot, required String? taskId, required bool Function() isCurrent, required Future<void> Function() reload, required void Function(String message) onFailure, }) async {…}`  <sub>:23</sub>
    - `Future<void> openHomework( BuildContext context, { required MirrorService service, required PlatformActions fileActions, required String? storageRoot, required HomeworkItem item, required bool Function() isCurrent, required Future<void> Function() reload, required void Function(String message) onFailure, }) async {…}`  <sub>:58</sub>
- `bool isAllQuietToday({ required DateTime now, required int errorSections, required bool examsVisible, required TodayResponse? courseData, required HomeworkResponse? homeworkData, required bool hasOpenHomework, required TodayTasksSnapshot? tasksData, required CheckInResponse? checkinData, required CourseVisibility? visibility, }) {…}` — True only when every Today section has confirmed, fresh, error-free data
  <sub>function · features/today/today_page_actions.dart:95</sub>

## features/today/today_page_header.dart

- `String todayHeaderDateLabel(DateTime now, int? weekNumber) {…}`
  <sub>function · features/today/today_page_header.dart:8</sub>
- `class TodayPageHeader extends StatelessWidget` — The today header carries the current school date context and page refresh
  <sub>class · features/today/today_page_header.dart:18</sub>
    - `const TodayPageHeader({ super.key, required this.title, this.dateLabel, this.shortcuts, required this.busy, required this.onRefresh, });`  <sub>:19</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:35</sub>
- `class TodayDateContext extends StatelessWidget` — Compact date and academic-week anchor shown directly beneath the mobile
  <sub>class · features/today/today_page_header.dart:66</sub>
    - `const TodayDateContext({super.key, required this.label});`  <sub>:67</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:72</sub>
- `class TodayAllQuietView extends StatelessWidget` — Calm all-clear view shown on days with no classes, homework, exams or tasks.
  <sub>class · features/today/today_page_header.dart:93</sub>
    - `const TodayAllQuietView({ super.key, required this.now, this.refreshing = false, });`  <sub>:94</sub>
    - `Widget build(BuildContext context) => …`  <sub>:105</sub>

## features/today/today_presentation.dart

- `String todayCoursePlaceLabel(String? place) {…}` — Course fields the school left out stay readable: a missing place never
  <sub>function · features/today/today_presentation.dart:12</sub>
- `class TodayCheckInBadge extends StatelessWidget`
  <sub>class · features/today/today_presentation.dart:17</sub>
    - `const TodayCheckInBadge({ super.key, required this.course, this.onTap, this.focused = false, });`  <sub>:18</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:30</sub>

## features/today/today_status_strip.dart

- `class TodayStatusStrip extends StatelessWidget` — Wrap status, last verified route and actions independently when space is tight.
  <sub>class · features/today/today_status_strip.dart:13</sub>
    - `const TodayStatusStrip({ super.key, required this.demo, this.accountId, required this.loadingLabels, required this.readySections, required this.errorSections, required this.routeRevision, this.captivePortal = false, this.onOpenWifiSettings, this.verifiedRoute, this.tracker, this.onOpenDiagnostics, });`  <sub>:14</sub>
    - `final Future<bool> Function()? onOpenWifiSettings;`  <sub>:36</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:42</sub>

## features/today/today_tasks_section.dart

- `class TodayTasksSnapshot`
  <sub>class · features/today/today_tasks_section.dart:15</sub>
- `class TodayTasksSection extends StatelessWidget`
  <sub>class · features/today/today_tasks_section.dart:22</sub>
    - `const TodayTasksSection({ super.key, required this.section, required this.now, required this.onRetry, required this.onOpen, this.visibleHomeworkIds = const {}, this.groups, });`  <sub>:23</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:40</sub>
