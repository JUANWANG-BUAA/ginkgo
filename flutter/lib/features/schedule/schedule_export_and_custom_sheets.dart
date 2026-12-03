import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';

enum ScheduleExportFormat { ics, wakeup }

class ScheduleExportChoice {
  const ScheduleExportChoice({
    required this.format,
    required this.selectedIds,
  });

  final ScheduleExportFormat format;
  final Set<String> selectedIds;
}

class CustomCourseEditorOutcome {
  const CustomCourseEditorOutcome({this.saved, this.deletedId});

  final CustomScheduleCourse? saved;
  final String? deletedId;
}

/// Modal sheet letting the user choose export format (`.ics` or WakeUp) and
/// optionally select a subset of courses to export/share.
Future<ScheduleExportChoice?> showScheduleExportSheet(
  BuildContext context, {
  required List<ScheduleCourse> courses,
  required int weekNumber,
}) {
  var format = ScheduleExportFormat.ics;
  final selected = {for (final c in courses) c.id};
  return showGinkgoModalSheet<ScheduleExportChoice>(
    context: context,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final accent = CupertinoTheme.of(sheetContext).primaryColor;
        final secondary = CupertinoColors.secondaryLabel.resolveFrom(
          sheetContext,
        );
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '导出第 $weekNumber 周课表',
                        style: AppleDesign.headline.copyWith(
                          color: CupertinoColors.label.resolveFrom(
                            sheetContext,
                          ),
                        ),
                      ),
                      const SizedBox(height: GinkgoSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl<
                          ScheduleExportFormat
                        >(
                          groupValue: format,
                          onValueChanged: (v) {
                            if (v != null) setSheetState(() => format = v);
                          },
                          children: const {
                            ScheduleExportFormat.ics: Text('系统日历 (.ics)'),
                            ScheduleExportFormat.wakeup: Text('WakeUp 兼容'),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    children: [
                      for (final c in courses)
                        AppleListTile(
                          onTap: () => setSheetState(() {
                            if (selected.contains(c.id)) {
                              selected.remove(c.id);
                            } else {
                              selected.add(c.id);
                            }
                          }),
                          leading: Icon(
                            selected.contains(c.id)
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle,
                            color: selected.contains(c.id) ? accent : secondary,
                          ),
                          title: Text(c.name, style: AppleDesign.callout),
                          subtitle: Text(
                            '周${_weekdayChar(c.day)} 第 ${c.startSection}–${c.endSection} 节'
                            '${c.place == null ? '' : ' · ${c.place}'}',
                            style: AppleDesign.footnote.copyWith(
                              color: secondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: CupertinoButton.filled(
                    key: const Key('schedule-export-confirm'),
                    onPressed: selected.isEmpty
                        ? null
                        : () => Navigator.of(sheetContext).pop(
                            ScheduleExportChoice(
                              format: format,
                              selectedIds: Set<String>.of(selected),
                            ),
                          ),
                    child: Text(
                      format == ScheduleExportFormat.ics
                          ? '导出已选 ${selected.length} 门为 .ics'
                          : '导出已选 ${selected.length} 门为 WakeUp 文件',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Modal editor for adding, editing, or deleting a local-only custom course.
Future<CustomCourseEditorOutcome?> showCustomCourseEditorSheet(
  BuildContext context, {
  required int initialWeek,
  CustomScheduleCourse? existing,
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final placeCtrl = TextEditingController(text: existing?.place ?? '');
  final teacherCtrl = TextEditingController(text: existing?.teacher ?? '');
  var day = existing?.day ?? 1;
  var startSection = existing?.startSection ?? 1;
  var endSection = existing?.endSection ?? 2;
  var startWeek = existing?.startWeek ?? initialWeek.clamp(1, 30);
  var endWeek = existing?.endWeek ?? initialWeek.clamp(1, 30);
  String? validationError;

  final outcome = await showGinkgoModalSheet<CustomCourseEditorOutcome>(
    context: context,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final danger = AppleDesign.statusDanger.resolveFrom(sheetContext);
        final secondary = CupertinoColors.secondaryLabel.resolveFrom(
          sheetContext,
        );
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? '新增本机自建课程' : '编辑本机自建课程',
                    style: AppleDesign.headline.copyWith(
                      color: CupertinoColors.label.resolveFrom(sheetContext),
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  Text(
                    '仅存于本机且按账号隔离，学校课表刷新不会覆盖。',
                    style: AppleDesign.caption.copyWith(color: secondary),
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  CupertinoTextField(
                    key: const Key('custom-course-name'),
                    controller: nameCtrl,
                    placeholder: '课程或活动名称（必填）',
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  CupertinoTextField(
                    key: const Key('custom-course-place'),
                    controller: placeCtrl,
                    placeholder: '教室或地点（选填）',
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  CupertinoTextField(
                    key: const Key('custom-course-teacher'),
                    controller: teacherCtrl,
                    placeholder: '教师或备注（选填）',
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  ApplePickerTile<int>(
                    title: '星期',
                    value: day,
                    values: const [1, 2, 3, 4, 5, 6, 7],
                    label: (d) => '星期${_weekdayChar(d)}',
                    onSelected: (v) => setSheetState(() => day = v),
                  ),
                  ApplePickerTile<int>(
                    title: '开始节次',
                    value: startSection,
                    values: [for (var i = 1; i <= 14; i++) i],
                    label: (s) => '第 $s 节',
                    onSelected: (v) => setSheetState(() {
                      startSection = v;
                      if (endSection < startSection) endSection = startSection;
                    }),
                  ),
                  ApplePickerTile<int>(
                    title: '结束节次',
                    value: endSection,
                    values: [for (var i = startSection; i <= 14; i++) i],
                    label: (s) => '第 $s 节',
                    onSelected: (v) => setSheetState(() => endSection = v),
                  ),
                  ApplePickerTile<int>(
                    title: '起始周',
                    value: startWeek,
                    values: [for (var i = 1; i <= 25; i++) i],
                    label: (w) => '第 $w 周',
                    onSelected: (v) => setSheetState(() {
                      startWeek = v;
                      if (endWeek < startWeek) endWeek = startWeek;
                    }),
                  ),
                  ApplePickerTile<int>(
                    title: '结束周',
                    value: endWeek,
                    values: [for (var i = startWeek; i <= 25; i++) i],
                    label: (w) => '第 $w 周',
                    onSelected: (v) => setSheetState(() => endWeek = v),
                  ),
                  if (validationError != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      validationError!,
                      style: AppleDesign.footnote.copyWith(color: danger),
                    ),
                  ],
                  const SizedBox(height: GinkgoSpacing.md),
                  CupertinoButton.filled(
                    key: const Key('custom-course-save'),
                    onPressed: () {
                      final trimmed = nameCtrl.text.trim();
                      if (trimmed.isEmpty) {
                        setSheetState(() => validationError = '请填写课程或活动名称');
                        return;
                      }
                      final id =
                          existing?.id ??
                          '$kCustomCourseIdPrefix${DateTime.now().microsecondsSinceEpoch}';
                      Navigator.of(sheetContext).pop(
                        CustomCourseEditorOutcome(
                          saved: CustomScheduleCourse(
                            id: id,
                            name: trimmed,
                            day: day,
                            startSection: startSection,
                            endSection: endSection,
                            startWeek: startWeek,
                            endWeek: endWeek,
                            place: placeCtrl.text.trim().isEmpty
                                ? null
                                : placeCtrl.text.trim(),
                            teacher: teacherCtrl.text.trim().isEmpty
                                ? null
                                : teacherCtrl.text.trim(),
                          ),
                        ),
                      );
                    },
                    child: const Text('保存自建课程'),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    CupertinoButton(
                      key: const Key('custom-course-delete'),
                      onPressed: () => Navigator.of(sheetContext).pop(
                        CustomCourseEditorOutcome(deletedId: existing.id),
                      ),
                      child: Text(
                        '删除该自建课程',
                        style: AppleDesign.callout.copyWith(color: danger),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
  nameCtrl.dispose();
  placeCtrl.dispose();
  teacherCtrl.dispose();
  return outcome;
}

String _weekdayChar(int day) => switch (day) {
  1 => '一',
  2 => '二',
  3 => '三',
  4 => '四',
  5 => '五',
  6 => '六',
  _ => '日',
};
