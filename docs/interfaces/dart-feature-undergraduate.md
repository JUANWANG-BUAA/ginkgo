# Flutter 功能域：undergraduate

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/undergraduate/` 的页面、域内组件与模型。

## features/undergraduate/undergraduate_page.dart

- `class UndergraduatePage extends StatefulWidget` — 本科生教务中心（BYXT 课表、本科考试安排、学分成绩总览与教务快捷入口）。
  <sub>class · features/undergraduate/undergraduate_page.dart:18</sub>
    - `const UndergraduatePage({ super.key, required this.service, this.onOpenFeature, });`  <sub>:19</sub>
    - `State<UndergraduatePage> createState() => …`  <sub>:29</sub>

## features/undergraduate/undergraduate_sections.dart

- `class UndergraduateGraduateNotice extends StatelessWidget`
  <sub>class · features/undergraduate/undergraduate_sections.dart:9</sub>
    - `const UndergraduateGraduateNotice({super.key, this.onOpenFeature});`  <sub>:10</sub>
    - `Widget build(BuildContext context) => …`  <sub>:15</sub>
- `class UndergraduateExamsSection extends StatelessWidget`
  <sub>class · features/undergraduate/undergraduate_sections.dart:34</sub>
    - `const UndergraduateExamsSection({ super.key, required this.exams, required this.looksGraduateTerm, });`  <sub>:35</sub>
    - `Widget build(BuildContext context) => …`  <sub>:45</sub>
- `class UndergraduateQuickActionsSection extends StatelessWidget`
  <sub>class · features/undergraduate/undergraduate_sections.dart:73</sub>
    - `const UndergraduateQuickActionsSection({ super.key, required this.onOpenFeature, });`  <sub>:74</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:82</sub>
