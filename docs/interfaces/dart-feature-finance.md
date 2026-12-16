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

- `String cleanFinanceTitle(String? raw) {…}` — Strips stray leading/trailing `*` markers from upstream finance project titles.
  <sub>function · features/finance/finance_visuals.dart:10</sub>
- `String financeMonthKeyOf(FinanceIncomeEntry entry) {…}` — Canonical `YYYY-MM` bucket key for a finance entry.
  <sub>function · features/finance/finance_visuals.dart:17</sub>
- `String formatFinanceMonthHeading(String key) {…}` — Formats `YYYY-MM` into `YYYY年M月`.
  <sub>function · features/finance/finance_visuals.dart:29</sub>
- `List<FinanceIncomeEntry> sortFinanceEntriesDesc( List<FinanceIncomeEntry> entries, ) {…}` — Sorts finance entries strictly descending by recorded date (tie-break by id desc).
  <sub>function · features/finance/finance_visuals.dart:50</sub>
- `class FinanceMonthGroup` — One monthly group of strictly-sorted finance entries.
  <sub>class · features/finance/finance_visuals.dart:63</sub>
    - `const FinanceMonthGroup({ required this.key, required this.heading, required this.entries, required this.totalNet, });`  <sub>:64</sub>
- `List<FinanceMonthGroup> groupFinanceByMonth(List<FinanceIncomeEntry> sorted) {…}` — Groups already-sorted entries by month descending.
  <sub>function · features/finance/finance_visuals.dart:78</sub>
- `String financePeriodLabel(List<FinanceMonthGroup> groups) {…}` — Honest date span label for the finance summary eyebrow.
  <sub>function · features/finance/finance_visuals.dart:99</sub>
- `class FinanceSummaryHeroCard extends StatelessWidget` — Summary hero card for [FinancePage] with optional tax composition bar.
  <sub>class · features/finance/finance_visuals.dart:121</sub>
    - `const FinanceSummaryHeroCard({ super.key, required this.entries, required this.groups, required this.showAmounts, });`  <sub>:122</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:134</sub>
- `class FinanceMonthlyDistributionCard extends StatelessWidget` — Interactive monthly distribution card with honest scope labeling, tap-to-filter,
  <sub>class · features/finance/finance_visuals.dart:194</sub>
    - `const FinanceMonthlyDistributionCard({ super.key, required this.groups, required this.showAmounts, required this.expanded, required this.selectedMonth, required this.onToggleExpanded, required this.onSelectMonth, });`  <sub>:195</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:224</sub>
