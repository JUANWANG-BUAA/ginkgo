# Flutter 功能域：academic

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/academic/` 的页面、域内组件与模型。

## features/academic/academic_hub_page.dart

- `enum AcademicIdentity { undergraduate, graduate }` — Academic portal role inferred from the signed-in BUAA student ID.
  <sub>enum · features/academic/academic_hub_page.dart:9</sub>
- `AcademicIdentity resolveAcademicIdentity(String? accountId) {…}` — Infers whether [accountId] belongs to a BUAA graduate or undergraduate
  <sub>function · features/academic/academic_hub_page.dart:17</sub>
- `class AcademicHubPage extends StatelessWidget` — Unified Academic Center destination (`教务`). Automatically opens the
  <sub>class · features/academic/academic_hub_page.dart:31</sub>
    - `const AcademicHubPage({ super.key, required this.service, this.creditMapGateway, this.accountId, this.onOpenFeature, });`  <sub>:32</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:46</sub>

## features/academic/rules_page.dart

- `class RulesPage extends StatefulWidget`
  <sub>class · features/academic/rules_page.dart:8</sub>
    - `const RulesPage({super.key, required this.service});`  <sub>:9</sub>
    - `State<RulesPage> createState() => …`  <sub>:12</sub>
