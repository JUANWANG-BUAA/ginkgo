# 跨域共享状态（flutter/lib/shared）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
时间、偏好、提醒等被多个域复用的状态与值。

## 目录

- [shared/app_preferences.dart](#sharedapppreferencesdart) (6)
- [shared/checkin_sessions.dart](#sharedcheckinsessionsdart) (2)
- [shared/checkin_visibility.dart](#sharedcheckinvisibilitydart) (5)
- [shared/course_visibility.dart](#sharedcoursevisibilitydart) (2)
- [shared/currency_format.dart](#sharedcurrencyformatdart) (2)
- [shared/homework_feed.dart](#sharedhomeworkfeeddart) (1)
- [shared/homework_projection.dart](#sharedhomeworkprojectiondart) (11)
- [shared/homework_visibility.dart](#sharedhomeworkvisibilitydart) (3)
- [shared/isbn.dart](#sharedisbndart) (1)
- [shared/query_cache_scope.dart](#sharedquerycachescopedart) (1)
- [shared/reminder_controller.dart](#sharedremindercontrollerdart) (1)
- [shared/reminder_rules.dart](#sharedreminderrulesdart) (2)
- [shared/reminder_scope.dart](#sharedreminderscopedart) (1)
- [shared/school_clock_state.dart](#sharedschoolclockstatedart) (1)
- [shared/school_links.dart](#sharedschoollinksdart) (1)
- [shared/school_timestamp.dart](#sharedschooltimestampdart) (6)
- [shared/task_agenda.dart](#sharedtaskagendadart) (2)
- [shared/today_time.dart](#sharedtodaytimedart) (6)

## shared/app_preferences.dart

- `enum AppAppearance`
  <sub>enum · shared/app_preferences.dart:6</sub>
    - `const AppAppearance(this.label, this.brightness);`  <sub>:11</sub>
- `enum AppAccent`
  <sub>enum · shared/app_preferences.dart:18</sub>
    - `const AppAccent(this.label, this.color);`  <sub>:45</sub>
- `typedef PreferencesWriter = Future<void> Function(Map<String, Object> value);`
  <sub>typedef · shared/app_preferences.dart:50</sub>
- `typedef PreferencesReader = Future<Map<String, Object?>?> Function();`
  <sub>typedef · shared/app_preferences.dart:51</sub>
- `class AppPreferences extends SafeChangeNotifier` — Device-wide display choices and the session-flow marker only. Credentials
  <sub>class · shared/app_preferences.dart:56</sub>
    - `static final shared = AppPreferences();`  <sub>:63</sub>
    - `bool get readFailed => …` — An unreadable settings file cannot establish the saved sign-out choice.  <sub>:73</sub>
    - `AppAppearance appearance = AppAppearance.system;`  <sub>:74</sub>
    - `AppAccent accent = AppAccent.green;`  <sub>:75</sub>
    - `bool compactLists = false;`  <sub>:76</sub>
    - `bool reduceMotion = false;`  <sub>:77</sub>
    - `double textSize = 1;`  <sub>:78</sub>
    - `bool explicitSignOut = false;` — Set by an explicit sign-out and cleared by the next successful sign-in.  <sub>:83</sub>
    - `bool rememberPassword = false;` — Whether the user opted into saving credentials in the platform vault.  <sub>:87</sub>
    - `String? get writeError => …` — Last failed write, separate from a failed settings read.  <sub>:92</sub>
    - `String routeMode = 'automatic';` — Chosen network route, kept so the login page and the next start use the  <sub>:96</sub>
    - `bool revealSensitiveAmounts = true;` — Remembers whether the user prefers revealing sensitive balance amounts  <sub>:101</sub>
    - `int loginRejectedCount = 0;` — Local client-side login rejection pacing persisted across app restarts.  <sub>:113</sub>
    - `Future<void> restore() async {…}`  <sub>:122</sub>
    - `Future<void> retrySave() => …` — Retries the current local snapshot without changing any setting.  <sub>:248</sub>
    - `Future<void> update({ AppAppearance? appearance, AppAccent? accent, bool? compactLists, bool? reduceMotion, double? textSize, }) {…}`  <sub>:250</sub>
    - `Future<void> setRouteMode(String value) {…}` — Persists the network route chosen on the login page.  <sub>:266</sub>
    - `Future<void> setRememberPassword(bool value) {…}` — Persists the user's remember-password switch preference (boolean only).  <sub>:272</sub>
    - `Future<void> setExplicitSignOut(bool value) {…}` — Records or clears the explicit sign-out marker with the same serialized  <sub>:280</sub>
    - `Future<void> setRevealSensitiveAmounts(bool value) {…}`  <sub>:287</sub>
    - `Future<void> setLastMobileTab(String id) {…}`  <sub>:293</sub>
    - `Future<void> setFavoriteLibraryArea(String id, String name) {…}`  <sub>:299</sub>
    - `Future<void> setLoginRetryBackoff({ required int rejectedCount, int? retryUntilEpochMs, }) {…}` — Persists client-side login rejection pacing so restarting the app does not  <sub>:310</sub>
    - `Future<void> clearLoginRetryBackoff() => …` — Clears persisted login pacing after a verified sign-in.  <sub>:329</sub>
- `class AppPreferencesScope extends InheritedNotifier<AppPreferences>`
  <sub>class · shared/app_preferences.dart:333</sub>
    - `const AppPreferencesScope({ super.key, required AppPreferences preferences, required super.child, }) : super(notifier: preferences);`  <sub>:334</sub>
    - `static AppPreferences of(BuildContext context) => …`  <sub>:340</sub>
    - `static AppPreferences read(BuildContext context) => …` — Non-subscribing lookup safe inside event callbacks and async handlers.  <sub>:347</sub>

## shared/checkin_sessions.dart

- `String checkinSessionKey(CheckInCourse course) => …`
  <sub>function · shared/checkin_sessions.dart:3</sub>
- `List<CheckInCourse> uniqueCheckinSessions(Iterable<CheckInCourse> courses) {…}`
  <sub>function · shared/checkin_sessions.dart:5</sub>

## shared/checkin_visibility.dart

- `String checkinCourseKey(CheckInCourse course) => …` — Canonical per-course visibility key for iClass check-in entries.
  <sub>function · shared/checkin_visibility.dart:8</sub>
- `String normalizeCheckinCourseName(String raw) => …` — Conservative course-name normalization for cross-system matching
  <sub>function · shared/checkin_visibility.dart:16</sub>
- `Set<String> nonStudentCourseNamesFromHomework(HomeworkResponse? homework) {…}` — Normalized names of courses confirmed as non-student (assistant/teacher) in
  <sub>function · shared/checkin_visibility.dart:26</sub>
- `List<CheckInCourse> personalCheckInCourses( Iterable<CheckInCourse> courses, { CourseVisibility? visibility, HomeworkResponse? homework, TodayResponse? todaySchedule, String? checkinDate, }) {…}` — Filter iClass check-in courses down to the student's own courses:
  <sub>function · shared/checkin_visibility.dart:58</sub>
- `Map<TodayCourse, CheckInCourse> matchTodayCheckIns({ required DateTime day, required Iterable<(TodayCourse, DateTime)> courses, required Iterable<CheckInCourse> checkins, }) {…}` — Filtering personal courses allows partial titles, but an inline status
  <sub>function · shared/checkin_visibility.dart:113</sub>

## shared/course_visibility.dart

- `class CourseVisibility extends SafeChangeNotifier` — User classification, isolated by account and upstream system. SPOC and
  <sub>class · shared/course_visibility.dart:10</sub>
    - `final Future<void> Function(Set<String>)? save;`  <sub>:14</sub>
    - `final Future<Set<String>> Function()? load;`  <sub>:15</sub>
    - `bool ready = false;`  <sub>:17</sub>
    - `bool loadFailed = false;` — A failed read locks editing until an explicit retry succeeds, so a  <sub>:21</sub>
    - `bool hidden(String system, String id) => …`  <sub>:30</sub>
    - `Future<void> restore() => …`  <sub>:32</sub>
    - `Future<void> retryRestore() {…}` — Explicit retry after a failed read. Re-opens the restore path and applies  <sub>:36</sub>
    - `Future<void> setHidden(String system, String id, bool hidden) {…}`  <sub>:74</sub>
- `class CourseVisibilityScope extends StatefulWidget`
  <sub>class · shared/course_visibility.dart:113</sub>
    - `const CourseVisibilityScope({ super.key, required this.account, required this.controllerFactory, required this.child, });`  <sub>:114</sub>
    - `final CourseVisibility Function(String account) controllerFactory;`  <sub>:121</sub>
    - `static CourseVisibility? of(BuildContext context) => …`  <sub>:123</sub>
    - `static CourseVisibility? read(BuildContext context) => …` — Non-subscribing lookup safe inside callbacks, async handlers, and  <sub>:129</sub>
    - `State<CourseVisibilityScope> createState() => …`  <sub>:133</sub>

## shared/currency_format.dart

- `String formatCnyMinor( int? minor, { bool visible = true, String empty = '--', bool spaced = true, bool grouped = false, }) {…}` — Formats a CNY amount stored in minor units (fen, 1/100 yuan) for display.
  <sub>function · shared/currency_format.dart:7</sub>
- `String formatCnyCompact( int? minor, { bool visible = true, String empty = '--', }) => …` — Compact grouped CNY readout (`¥126.50`, `¥3,200.00`, `¥••••`).
  <sub>function · shared/currency_format.dart:25</sub>

## shared/homework_feed.dart

- `class HomeworkFeed extends RefreshSection<HomeworkResponse>` — Today and Homework observe the same successful snapshot and refresh queue.
  <sub>class · shared/homework_feed.dart:13</sub>
    - `final void Function(HomeworkFeed)? onUnused;`  <sub>:16</sub>
    - `void detach(VoidCallback listener) {…}`  <sub>:18</sub>
    - `Future<void> load( BuildContext context, { bool force = false, bool markRead = false, }) async {…}`  <sub>:26</sub>

## shared/homework_projection.dart

- `HomeworkDeadlineStatus classifyHomeworkDeadline( String? dueAt, [ DateTime? beijingNow, ]) => …` — Classify a homework deadline against Beijing wall clock time.
  <sub>function · shared/homework_projection.dart:18</sub>
- `bool isHomeworkOverdue(String? dueAt, [DateTime? beijingNow]) => …` — Helper to test if a deadline is strictly classified as overdue.
  <sub>function · shared/homework_projection.dart:27</sub>
- `DateTime? homeworkCutoff(String? dueAt) {…}` — Exclusive boundary for presentation updates only. The domain classifies
  <sub>function · shared/homework_projection.dart:33</sub>
- `bool isHomeworkMidnight(DateTime instant) => …`
  <sub>function · shared/homework_projection.dart:39</sub>
- `String homeworkTimestampLabel(String? dueAt) {…}` — Preserve the actual cutoff, including nonzero seconds, on all homework
  <sub>function · shared/homework_projection.dart:50</sub>
- `String? homeworkRelativeDeadline(String? dueAt, [DateTime? beijingNow]) {…}`
  <sub>function · shared/homework_projection.dart:61</sub>
- `String homeworkCompactDeadline(String? dueAt, [DateTime? beijingNow]) {…}` — Compact date and countdown for local tasks on the Today page.
  <sub>function · shared/homework_projection.dart:124</sub>
- `String homeworkCountdownBadge(String? dueAt, [DateTime? beijingNow]) {…}` — Crisp short countdown label for a status pill (e.g. "剩 35 天", "仅剩 6 小时",
  <sub>function · shared/homework_projection.dart:188</sub>
- `String? homeworkDueSummary(String? dueAt, [DateTime? beijingNow]) {…}` — Concise clock/date deadline string paired next to [homeworkCountdownBadge].
  <sub>function · shared/homework_projection.dart:225</sub>
- `CupertinoDynamicColor homeworkDeadlineTint( String? dueAt, [ DateTime? beijingNow, ]) {…}` — Color for the deadline status:
  <sub>function · shared/homework_projection.dart:250</sub>
- `void sortHomeworkByDue(List<HomeworkItem> items) {…}` — Stable ordering, with invalid or absent deadlines last. Parse each date only
  <sub>function · shared/homework_projection.dart:280</sub>

## shared/homework_visibility.dart

- `bool isNonStudentCourseRole(String? role) => …` — Whether a SPOC course role belongs to teaching/assistant duties rather than
  <sub>function · shared/homework_visibility.dart:6</sub>
- `String? homeworkCourseRoleLabel(String? role) => …` — Display label for a known SPOC course role.
  <sub>function · shared/homework_visibility.dart:10</sub>
- `List<HomeworkItem> personalHomeworkItems( Iterable<HomeworkItem> items, CourseVisibility? visibility, ) => …` — The dashboard, the full list and the reminder planner share one policy for
  <sub>function · shared/homework_visibility.dart:19</sub>

## shared/isbn.dart

- `String? normalizeIsbn13(String raw) {…}` — Validates and normalizes a 13-digit ISBN (`978`/`979` + valid EAN-13
  <sub>function · shared/isbn.dart:3</sub>

## shared/query_cache_scope.dart

- `class QueryCacheScope extends StatefulWidget` — Reset retained pages only after Rust has finished clearing its snapshots.
  <sub>class · shared/query_cache_scope.dart:7</sub>
    - `const QueryCacheScope({super.key, required this.child});`  <sub>:8</sub>
    - `static HomeworkFeed homework( BuildContext context, AcademicGateway service, VoidCallback listener, ) {…}` — Share reads only within the current account subtree and gateway instance.  <sub>:12</sub>
    - `static void invalidate(BuildContext context) => …`  <sub>:34</sub>
    - `State<QueryCacheScope> createState() => …`  <sub>:38</sub>

## shared/reminder_controller.dart

- `class ReminderController extends SafeChangeNotifier` — Account-scoped read receipts contain only digests, not school content.
  <sub>class · shared/reminder_controller.dart:23</sub>
    - `final Future<String> Function() tasksRoot;`  <sub>:44</sub>
    - `final DateTime Function() clock;`  <sub>:46</sub>
    - `bool checkinEnabled = true, homeworkEnabled = true;`  <sub>:57</sub>
    - `bool courseEnabled = false, taskEnabled = false;`  <sub>:59</sub>
    - `bool get busy => …`  <sub>:67</sub>
    - `bool get settingsReady => …`  <sub>:70</sub>
    - `bool get canRetryRestore => …`  <sub>:71</sub>
    - `int scheduled = 0;`  <sub>:72</sub>
    - `String digest(String key) => …`  <sub>:74</sub>
    - `Future<void> restore() async {…}`  <sub>:79</sub>
    - `void reportRestoreTimeout() {…}`  <sub>:124</sub>
    - `List<ReminderPlan> get plans => …`  <sub>:152</sub>
    - `int unread(String group) => …`  <sub>:164</sub>
    - `void markRead(String group) {…}`  <sub>:173</sub>
    - `void setActive(String group) {…}`  <sub>:191</sub>
    - `Future<void> setEnabled(String group, bool value) async {…}`  <sub>:196</sub>
    - `Future<void> updateSchedule(ScheduleResponse data) async {…}` — Failed or stale school reads never replace a previously accepted plan.  <sub>:226</sub>
    - `Future<void> updateTasks(List<LocalTaskRecord> tasks) async {…}`  <sub>:242</sub>
    - `void updateCheckin(CheckInResponse data) {…}`  <sub>:284</sub>
    - `void updateHomework(HomeworkResponse data) {…}`  <sub>:308</sub>
    - `Future<void> refresh({bool includeHomework = true}) async {…}`  <sub>:358</sub>
    - `Future<void> reconcile() {…}`  <sub>:444</sub>
    - `Future<void> reschedule() async {…}`  <sub>:532</sub>
    - `Future<void> stop() async {…}`  <sub>:537</sub>
    - `void dispose() {…}`  <sub>:552</sub>

## shared/reminder_rules.dart

- `DateTime? schoolInstant(String raw, {String? day}) {…}` — School wall-clock values are never interpreted in the device timezone.
  <sub>function · shared/reminder_rules.dart:6</sub>
- `bool checkinWindowOpen(CheckInCourse course, String day, DateTime now) => …` — Whether a check-in session accepts a sign-in right now.
  <sub>function · shared/reminder_rules.dart:19</sub>

## shared/reminder_scope.dart

- `class ReminderScope extends StatefulWidget` — 把 [ReminderController] 的作用域挂到子树上，并跟随应用生命周期启停。
  <sub>class · shared/reminder_scope.dart:15</sub>
    - `const ReminderScope({ super.key, required this.service, required this.account, required this.child, required this.controllerFactory, });`  <sub>:16</sub>
    - `final ReminderController Function( MirrorService service, String account, CourseVisibility? visibility, )` — The scope owns and disposes the returned controller.  <sub>:25</sub>
    - `static ReminderController? of(BuildContext context) => …`  <sub>:34</sub>
    - `static ReminderController? read(BuildContext context) => …`  <sub>:36</sub>
    - `State<ReminderScope> createState() => …`  <sub>:39</sub>

## shared/school_clock_state.dart

- `abstract class SchoolClockState<T extends StatefulWidget> extends State<T>` — Local presentation clock for retained pages. Hidden tabs, covered routes
  <sub>class · shared/school_clock_state.dart:7</sub>
    - `bool get clockActive => …`  <sub>:13</sub>
    - `void initState() {…}`  <sub>:16</sub>
    - `void didChangeDependencies() {…}`  <sub>:26</sub>
    - `void didChangeAppLifecycleState(AppLifecycleState state) {…}`  <sub>:33</sub>
    - `void onClockChanged({bool resumed = false}) => …`  <sub>:39</sub>
    - `void watchSchoolClock( DateTime now, { DateTime? deadline, bool enabled = true, }) {…}` — Use the same wall time as the rendered frame. Schedule only one wake-up  <sub>:43</sub>
    - `void dispose() {…}`  <sub>:71</sub>

## shared/school_links.dart

- `Future<bool> openSchoolLink( String value, { required ExternalLinkLauncher launcher, }) async {…}`
  <sub>function · shared/school_links.dart:5</sub>

## shared/school_timestamp.dart

- `String schoolDateString(DateTime day) => …` — yyyy-MM-dd, the canonical query-date format the school systems accept.
  <sub>function · shared/school_timestamp.dart:16</sub>
- `String schoolDateWeekdayLabel(DateTime date) => …` — yyyy年M月d日 · 周X, the dated heading shared by list pages.
  <sub>function · shared/school_timestamp.dart:21</sub>
- `String schoolTimestampLabel(String? value) {…}` — MM月dd日 HH:mm in Beijing, with unknown and invalid inputs kept distinct.
  <sub>function · shared/school_timestamp.dart:25</sub>
- `String schoolClockLabel(String? value) {…}`
  <sub>function · shared/school_timestamp.dart:31</sub>
- `String schoolTimeRange(String beginsAt, String endsAt) {…}` — The page already labels the course day. Keep that day's times compact;
  <sub>function · shared/school_timestamp.dart:40</sub>
- `String formatSchoolTerm(String? value) {…}` — Formats compact BUAA term codes (e.g. `2026-20271` / `2026-2027-1`) into
  <sub>function · shared/school_timestamp.dart:55</sub>

## shared/task_agenda.dart

- `class TaskAgenda` — One index per local snapshot. The original records keep their exact offsets
  <sub>class · shared/task_agenda.dart:7</sub>
    - `final completed = <LocalTaskRecord>[];`  <sub>:30</sub>
    - `final undated = <LocalTaskRecord>[];`  <sub>:31</sub>
    - `final uncertain = <LocalTaskRecord>[];`  <sub>:32</sub>
    - `int get pendingCount => …`  <sub>:33</sub>
    - `TaskGroups at(DateTime now) {…}` — Ask the domain for the overdue boundary without one FFI call per row  <sub>:37</sub>
- `class TaskGroups`
  <sub>class · shared/task_agenda.dart:67</sub>
    - `const TaskGroups(this.sections, this.nextDeadline);`  <sub>:68</sub>
    - `Iterable<LocalTaskRecord> get pending => …`  <sub>:71</sub>

## shared/today_time.dart

- `DateTime todaySchoolNow(DateTime instant) => …` — UTC-shaped Beijing wall time; independent of the device timezone.
  <sub>function · shared/today_time.dart:4</sub>
- `int schoolWallClockMillis(DateTime value) {…}` — Absolute epoch milliseconds for a point the rules port was given.
  <sub>function · shared/today_time.dart:16</sub>
- `DateTime? todayDate(String value) {…}`
  <sub>function · shared/today_time.dart:24</sub>
- `DateTime? todayDue(String? value) {…}` — Presentation ordering and urgency only; never schedule an alarm from the
  <sub>function · shared/today_time.dart:38</sub>
- `int todayCompareDue(String? a, String? b) {…}`
  <sub>function · shared/today_time.dart:49</sub>
- `String todayDueLabel(String? value, DateTime now, {bool localTask = false}) {…}`
  <sub>function · shared/today_time.dart:56</sub>
