# Flutter 功能域：campus_card

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/campus_card/` 的页面、域内组件与模型。

## features/campus_card/campus_card_page.dart

- `class CampusCardPage extends StatefulWidget`
  <sub>class · features/campus_card/campus_card_page.dart:22</sub>
    - `const CampusCardPage({super.key, this.gateway});`  <sub>:23</sub>
    - `State<CampusCardPage> createState() => …`  <sub>:27</sub>

## features/campus_card/campus_pass_card.dart

- `class CampusPassCard extends StatelessWidget` — Apple Wallet-inspired interactive campus pass displaying the live balance,
  <sub>class · features/campus_card/campus_pass_card.dart:9</sub>
    - `const CampusPassCard({ super.key, required this.balanceText, required this.revealed, required this.lowBalance, required this.stale, required this.fetchedAtClock, required this.semanticLabel, required this.onToggleVisibility, });`  <sub>:10</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:43</sub>
