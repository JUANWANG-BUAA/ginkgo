# Flutter 功能域：bykc

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
`flutter/lib/features/bykc/` 的页面、域内组件与模型。

## features/bykc/bykc_course_tile.dart

- `class BykcCourseTile extends StatelessWidget` — 博雅课程列表项。
  <sub>class · features/bykc/bykc_course_tile.dart:16</sub>
    - `const BykcCourseTile({ super.key, required this.course, required this.onTap, this.record, this.conflicts = const [], });`  <sub>:17</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:52</sub>

## features/bykc/bykc_detail_images.dart

- `class BykcDetailImagesSection extends StatelessWidget` — Displays whitelisted images extracted from BYKC `courseDesc` HTML with
  <sub>class · features/bykc/bykc_detail_images.dart:14</sub>
    - `const BykcDetailImagesSection({ super.key, required this.courseId, required this.images, this.imageSaver, });`  <sub>:15</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:27</sub>
- `Uint8List? decodeInlineImageBytes(String source) {…}` — Decodes a whitelisted `data:image/...;base64,...` inline image string.
  <sub>function · features/bykc/bykc_detail_images.dart:298</sub>

## features/bykc/bykc_detail_page.dart

- `class BykcDetailPage extends StatefulWidget` — A projection of the fetched snapshot. Opening it sends no new request.
  <sub>class · features/bykc/bykc_detail_page.dart:13</sub>
    - `const BykcDetailPage({ super.key, required this.course, this.chosenRecord, this.conflicts = const [], this.imageSaver, this.onAddSelectReminder, });`  <sub>:14</sub>
    - `final Future<String?> Function(BykcCourse course, DateTime remindAt)? onAddSelectReminder;`  <sub>:27</sub>
    - `State<BykcDetailPage> createState() => …`  <sub>:31</sub>

## features/bykc/bykc_filter_section.dart

- `class BykcFilterSection extends StatelessWidget` — Compact single-row horizontal BYKC catalog filter chip bar with active state
  <sub>class · features/bykc/bykc_filter_section.dart:10</sub>
    - `const BykcFilterSection({ super.key, required this.filter, required this.categories, required this.campuses, required this.onChanged, required this.onReset, });`  <sub>:11</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:27</sub>

## features/bykc/bykc_page.dart

- `typedef BykcLoader =`
  <sub>typedef · features/bykc/bykc_page.dart:27</sub>
- `class BykcPage extends StatefulWidget`
  <sub>class · features/bykc/bykc_page.dart:33</sub>
    - `const BykcPage({ super.key, this.demo = false, this.loader, this.service, this.scheduleService, this.taskService, this.accountId, this.localStore, this.imageSaver, });`  <sub>:34</sub>
    - `State<BykcPage> createState() => …`  <sub>:56</sub>

## features/bykc/bykc_statistics_view.dart

- `class BykcStatisticsView extends StatelessWidget` — 学习进度统计视图。
  <sub>class · features/bykc/bykc_statistics_view.dart:14</sub>
    - `const BykcStatisticsView({super.key, required this.data});`  <sub>:15</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:20</sub>

## features/bykc/bykc_widgets.dart

- `class BykcLabel extends StatelessWidget` — A compact tag used for course categories, enrollment and results.
  <sub>class · features/bykc/bykc_widgets.dart:8</sub>
    - `const BykcLabel({ super.key, required this.text, this.positive = false, this.tint, });`  <sub>:9</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:19</sub>
- `class BykcMetadata extends StatelessWidget` — One metadata line of a course card, such as its time or its classroom.
  <sub>class · features/bykc/bykc_widgets.dart:45</sub>
    - `const BykcMetadata({ super.key, required this.icon, required this.text, this.prominent = false, this.auxiliary = false, });`  <sub>:46</sub>
    - `Widget build(BuildContext context) => …`  <sub>:57</sub>
- `class BykcSectionHeading extends StatelessWidget` — The heading of one BYKC section, with an optional explanatory line.
  <sub>class · features/bykc/bykc_widgets.dart:88</sub>
    - `const BykcSectionHeading({super.key, required this.title, this.detail});`  <sub>:89</sub>
    - `Widget build(BuildContext context) => …`  <sub>:93</sub>
- `class BykcCardRow extends StatelessWidget` — One row of a rounded BYKC card group. The group keeps a continuous
  <sub>class · features/bykc/bykc_widgets.dart:120</sub>
    - `const BykcCardRow({ super.key, required this.child, this.first = false, this.last = false, });`  <sub>:121</sub>
    - `Widget build(BuildContext context) => …`  <sub>:139</sub>
- `class BykcStatisticsCard extends StatelessWidget` — Progress of one required category reported by the school.
  <sub>class · features/bykc/bykc_widgets.dart:171</sub>
    - `const BykcStatisticsCard({super.key, required this.entry});`  <sub>:172</sub>
    - `Widget build(BuildContext context) {…}`  <sub>:175</sub>
