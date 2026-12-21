# Flutter 功能域：grades

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/grades/` 的页面、域内组件与模型。

## features/grades/grade_simulator_panel.dart

- `class GradeSimulatorPanel extends StatefulWidget` — Interactive local-only GPA / weighted average calculator for GradesPage.
  <sub>class · features/grades/grade_simulator_panel.dart:10</sub>
    - `const GradeSimulatorPanel({ super.key, required this.courses, required this.termName, required this.presets, required this.activePreset, required this.selectedIds, required this.exclusionReasons, required this.onSelectPreset, required this.onToggleCourse, required this.onSelectAll, required this.onClearAll, required this.onImportPreset, });`  <sub>:11</sub>
    - `State<GradeSimulatorPanel> createState() => …`  <sub>:39</sub>

## features/grades/grades_course_widgets.dart

- `class GradeCourseRow extends StatelessWidget` — Compact inset row representing one course grade inside [AppleSection].
  <sub>class · features/grades/grades_course_widgets.dart:13</sub>
    - `const GradeCourseRow({super.key, required this.course, required this.term});`  <sub>:14</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:24</sub>

## features/grades/grades_desktop_table.dart

- `enum GradesSortMode { original, scoreDesc, creditDesc }`
  <sub>enum · features/grades/grades_desktop_table.dart:9</sub>
- `class GradesDesktopTable extends StatefulWidget` — Compact desktop course-grades table with instant sorting and an inline
  <sub>class · features/grades/grades_desktop_table.dart:13</sub>
    - `const GradesDesktopTable({ super.key, required this.courses, required this.termName, });`  <sub>:14</sub>
    - `State<GradesDesktopTable> createState() => …`  <sub>:24</sub>

## features/grades/grades_page.dart

- `class GradesPage extends StatefulWidget`
  <sub>class · features/grades/grades_page.dart:21</sub>
    - `const GradesPage({ super.key, required this.service, this.accountId, this.localStore, });`  <sub>:22</sub>
    - `State<GradesPage> createState() => …`  <sub>:32</sub>

## features/grades/grades_presentation.dart

- `enum GradeScoreKind { numeric, pass, fail, letter, other }` — Semantic classification of an upstream course grade value.
  <sub>enum · features/grades/grades_presentation.dart:8</sub>
- `double? parseNumericGradeScore(GradeCourse course) => …` — Parses a numeric grade score when available, otherwise returns null.
  <sub>function · features/grades/grades_presentation.dart:51</sub>
- `GradeScoreKind classifyGradeCourse(GradeCourse course) {…}` — Classifies an upstream course score for semantic visual styling.
  <sub>function · features/grades/grades_presentation.dart:55</sub>
- `bool isPassFailGradeCourse(GradeCourse course) {…}` — Whether a single course uses a pass/fail grading scheme.
  <sub>function · features/grades/grades_presentation.dart:67</sub>
- `bool isPassFailOnlyTerm(GradeResponse data) => …` — Whether the entire published term consists exclusively of pass/fail courses
  <sub>function · features/grades/grades_presentation.dart:81</sub>
- `int countPassedGradeCourses(List<GradeCourse> courses) => …` — Counts confirmed passing courses in [courses].
  <sub>function · features/grades/grades_presentation.dart:88</sub>
- `Color numericGradeScoreColor(BuildContext context, double score) {…}` — Resolves semantic color for a numeric course score.
  <sub>function · features/grades/grades_presentation.dart:93</sub>
- `StatusTone letterGradeTone(String score) {…}` — Resolves the tone for a letter-grade badge (e.g. `优`, `A`, `不及格`).
  <sub>function · features/grades/grades_presentation.dart:101</sub>

## features/grades/grades_visuals.dart

- `class GradesInstrumentCard extends StatelessWidget` — Adaptive iOS Hero card for semester grades: switches between weighted
  <sub>class · features/grades/grades_visuals.dart:17</sub>
    - `const GradesInstrumentCard({ super.key, required this.data, required this.demo, this.onToggleSimulator, });`  <sub>:18</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:30</sub>
