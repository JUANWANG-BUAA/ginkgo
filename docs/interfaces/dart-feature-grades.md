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

- `class GradeCourseRow extends StatelessWidget`
  <sub>class · features/grades/grades_course_widgets.dart:9</sub>
    - `const GradeCourseRow({super.key, required this.course, required this.term});`  <sub>:10</sub>
    - `Widget build(BuildContext context) => …`  <sub>:15</sub>

## features/grades/grades_desktop_table.dart

- `enum GradesSortMode { original, scoreDesc, creditDesc }`
  <sub>enum · features/grades/grades_desktop_table.dart:9</sub>
- `class GradesDesktopTable extends StatefulWidget` — Compact desktop course-grades table with instant sorting and an inline
  <sub>class · features/grades/grades_desktop_table.dart:13</sub>
    - `const GradesDesktopTable({ super.key, required this.courses, required this.termName, });`  <sub>:14</sub>
    - `State<GradesDesktopTable> createState() => …`  <sub>:24</sub>

## features/grades/grades_page.dart

- `class GradesPage extends StatefulWidget`
  <sub>class · features/grades/grades_page.dart:19</sub>
    - `const GradesPage({ super.key, required this.service, this.accountId, this.localStore, });`  <sub>:20</sub>
    - `State<GradesPage> createState() => …`  <sub>:30</sub>

## features/grades/grades_visuals.dart

- `class GradesInstrumentCard extends StatelessWidget` — Apple Health–inspired Hero Score + 4-band vertical distribution column chart.
  <sub>class · features/grades/grades_visuals.dart:11</sub>
    - `const GradesInstrumentCard({ super.key, required this.data, required this.demo, });`  <sub>:12</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:27</sub>
