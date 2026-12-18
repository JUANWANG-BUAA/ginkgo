# Flutter 功能域：network_account

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/network_account/` 的页面、域内组件与模型。

## features/network_account/network_account_page.dart

- `class NetworkAccountPage extends StatefulWidget`
  <sub>class · features/network_account/network_account_page.dart:23</sub>
    - `const NetworkAccountPage({ super.key, this.gateway, this.officialLinks, this.onOpenBhpan, });`  <sub>:24</sub>
    - `State<NetworkAccountPage> createState() => …`  <sub>:36</sub>

## features/network_account/network_account_visuals.dart

- `double? parseTrafficBytesForChart(String raw) {…}` — Pure presentation parser converting human traffic text (e.g. `12.5G`, `512M`, `0`)
  <sub>function · features/network_account/network_account_visuals.dart:13</sub>
- `String formatTrafficBytes(double bytes) {…}` — Formats bytes into clean human-readable `GB` / `MB` / `KB` text without
  <sub>function · features/network_account/network_account_visuals.dart:40</sub>
- `String formatTrafficDisplay(String raw) {…}` — Normalizes raw upstream traffic strings (`159.406G` -> `159.4 GB`, `137.000G` -> `137 GB`).
  <sub>function · features/network_account/network_account_visuals.dart:62</sub>
- `class NetworkTrafficProjection` — Pure presentation projection for one campus network product.
  <sub>class · features/network_account/network_account_visuals.dart:77</sub>
    - `const NetworkTrafficProjection({ required this.inPaidStage, required this.poolBytes, required this.remainingRatio, required this.usedRatio, required this.paidBytes, });`  <sub>:78</sub>
    - `static NetworkTrafficProjection? fromProduct(NetworkTrafficProduct? active) {…}`  <sub>:92</sub>
- `class NetworkAccountTrafficCard extends StatelessWidget` — Top traffic card for [NetworkAccountPage] using a single "remaining quota"
  <sub>class · features/network_account/network_account_visuals.dart:134</sub>
    - `const NetworkAccountTrafficCard({ super.key, required this.busy, required this.data, required this.selectedProduct, required this.onSelectProduct, required this.showBalance, required this.onRetry, });`  <sub>:135</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:153</sub>
