# Flutter 功能域：finance

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/finance/` 的页面、域内组件与模型。

## features/finance/finance_page.dart

- `class FinancePage extends StatefulWidget`
  <sub>class · features/finance/finance_page.dart:20</sub>
    - `const FinancePage({super.key, this.gateway});`  <sub>:21</sub>
    - `State<FinancePage> createState() => …`  <sub>:26</sub>

## features/finance/finance_visuals.dart

- `String formatCompactYuan(int minor) => …`
  <sub>function · features/finance/finance_visuals.dart:10</sub>
- `String formatVialScaleYuan(int minor) {…}` — Short currency label designed for narrow liquid-vial tick columns (<= 5 chars)
  <sub>function · features/finance/finance_visuals.dart:14</sub>
- `class FinanceInstrumentPanel extends StatelessWidget` — Top instrument panel for [FinancePage]:
  <sub>class · features/finance/finance_visuals.dart:46</sub>
    - `const FinanceInstrumentPanel({ super.key, required this.supported, required this.busy, required this.data, required this.failure, required this.showAmounts, });`  <sub>:47</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:63</sub>
