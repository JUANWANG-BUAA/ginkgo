import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/schedule_ics.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';

import 'schedule_widgets.dart';

enum ScheduleExportFormat { ics, wakeup }

class ScheduleExportChoice {
  const ScheduleExportChoice({required this.format, required this.selectedIds});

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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '导出第 $weekNumber 周课表',
                              style: AppleDesign.headline.copyWith(
                                color: CupertinoColors.label.resolveFrom(
                                  sheetContext,
                                ),
                              ),
                            ),
                          ),
                          CupertinoButton(
                            key: const Key('schedule-export-toggle-all'),
                            padding:
                                GinkgoSpacing.edgeInsetsPickerCompactAction,
                            minimumSize: const Size(48, 48),
                            onPressed: () => setSheetState(() {
                              if (selected.length == courses.length) {
                                selected.clear();
                              } else {
                                selected
                                  ..clear()
                                  ..addAll(courses.map((c) => c.id));
                              }
                            }),
                            child: Text(
                              selected.length == courses.length ? '全不选' : '全选',
                              style: AppleDesign.callout.copyWith(
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: GinkgoSpacing.md),
                      SizedBox(
                        width: double.infinity,
                        child:
                            CupertinoSlidingSegmentedControl<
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
                  child: GinkgoActionButton(
                    buttonKey: const Key('schedule-export-confirm'),
                    label: format == ScheduleExportFormat.ics
                        ? '导出已选 ${selected.length} 门为 .ics'
                        : '导出已选 ${selected.length} 门为 WakeUp 文件',
                    icon: CupertinoIcons.share,
                    variant: GinkgoButtonVariant.primary,
                    compact: false,
                    expanded: true,
                    onPressed: selected.isEmpty
                        ? null
                        : () => Navigator.of(sheetContext).pop(
                            ScheduleExportChoice(
                              format: format,
                              selectedIds: Set<String>.of(selected),
                            ),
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
Future<void> showCustomCourseEditorSheet(
  BuildContext context, {
  required int initialWeek,
  required String termId,
  required Future<void> Function(CustomCourseEditorOutcome) commit,
  CustomScheduleCourse? existing,
}) => showGinkgoModalSheet<void>(
  context: context,
  builder: (_) => _CustomCourseEditor(
    initialWeek: initialWeek,
    termId: termId,
    existing: existing,
    commit: commit,
  ),
);

class _CustomCourseEditor extends StatefulWidget {
  const _CustomCourseEditor({
    required this.initialWeek,
    required this.termId,
    required this.existing,
    required this.commit,
  });
  final int initialWeek;
  final String termId;
  final CustomScheduleCourse? existing;
  final Future<void> Function(CustomCourseEditorOutcome) commit;

  @override
  State<_CustomCourseEditor> createState() => _CustomCourseEditorState();
}

class _CustomCourseEditorState extends State<_CustomCourseEditor> {
  late final existing = widget.existing;
  late final nameCtrl = TextEditingController(text: existing?.name);
  late final placeCtrl = TextEditingController(text: existing?.place);
  late final teacherCtrl = TextEditingController(text: existing?.teacher);
  late int day = existing?.day ?? 1;
  late int startSection = existing?.startSection ?? 1;
  late int endSection = existing?.endSection ?? 2;
  late int startWeek = existing?.startWeek ?? widget.initialWeek.clamp(1, 30);
  late int endWeek = existing?.endWeek ?? widget.initialWeek.clamp(1, 30);
  String? validationError;
  bool saving = false;

  @override
  void dispose() {
    nameCtrl.dispose();
    placeCtrl.dispose();
    teacherCtrl.dispose();
    super.dispose();
  }

  Future<void> save(CustomCourseEditorOutcome change) async {
    if (saving) return;
    setState(() {
      saving = true;
      validationError = null;
    });
    try {
      await widget.commit(change);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        validationError = change.deletedId == null
            ? '保存失败，内容已保留，请重试'
            : '删除失败，课程已保留，请重试';
      });
      return;
    }
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final danger = AppleDesign.statusDanger.resolveFrom(context);
    return PopScope(
      canPop: !saving,
      child: AbsorbPointer(
        absorbing: saving,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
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
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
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
                    onSelected: (v) => setState(() => day = v),
                  ),
                  const SizedBox(height: GinkgoSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: _CompactWheelField<int>(
                          label: '开始节次',
                          value: startSection,
                          values: [for (var i = 1; i <= 14; i++) i],
                          format: (s) => '第 $s 节',
                          onSelected: (v) => setState(() {
                            startSection = v;
                            if (endSection < startSection) {
                              endSection = startSection;
                            }
                          }),
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      Expanded(
                        child: _CompactWheelField<int>(
                          label: '结束节次',
                          value: endSection,
                          values: [for (var i = startSection; i <= 14; i++) i],
                          format: (s) => '第 $s 节',
                          onSelected: (v) => setState(() => endSection = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _CompactWheelField<int>(
                          label: '起始周',
                          value: startWeek,
                          values: [for (var i = 1; i <= 30; i++) i],
                          format: (w) => '第 $w 周',
                          onSelected: (v) => setState(() {
                            startWeek = v;
                            if (endWeek < startWeek) endWeek = startWeek;
                          }),
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      Expanded(
                        child: _CompactWheelField<int>(
                          label: '结束周',
                          value: endWeek,
                          values: [for (var i = startWeek; i <= 30; i++) i],
                          format: (w) => '第 $w 周',
                          onSelected: (v) => setState(() => endWeek = v),
                        ),
                      ),
                    ],
                  ),
                  if (validationError != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      validationError!,
                      style: AppleDesign.footnote.copyWith(color: danger),
                    ),
                  ],
                  const SizedBox(height: GinkgoSpacing.md),
                  GinkgoActionButton(
                    buttonKey: const Key('custom-course-save'),
                    label: '保存自建课程',
                    icon: CupertinoIcons.checkmark_circle_fill,
                    variant: GinkgoButtonVariant.primary,
                    compact: false,
                    expanded: true,
                    busy: saving,
                    onPressed: () async {
                      final trimmed = nameCtrl.text.trim();
                      if (trimmed.isEmpty) {
                        setState(() => validationError = '请填写课程或活动名称');
                        return;
                      }
                      final id =
                          existing?.id ??
                          '$kCustomCourseIdPrefix${DateTime.now().microsecondsSinceEpoch}';
                      await save(
                        CustomCourseEditorOutcome(
                          saved: CustomScheduleCourse(
                            id: id,
                            name: trimmed,
                            termId: CustomScheduleCourse.normalizeTerm(
                              widget.termId,
                            ),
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
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    CupertinoButton(
                      key: const Key('custom-course-delete'),
                      onPressed: () => save(
                        CustomCourseEditorOutcome(deletedId: existing!.id),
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
        ),
      ),
    );
  }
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

class _CompactWheelField<T> extends StatelessWidget {
  const _CompactWheelField({
    required this.label,
    required this.value,
    required this.values,
    required this.format,
    required this.onSelected,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T) format;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final surface = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;
    return Semantics(
      button: true,
      label: '$label：${format(value)}',
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
        onPressed: () async {
          final picked = await chooseWheel<T>(
            context,
            label,
            values,
            format,
            selected: value,
          );
          if (picked != null && context.mounted) onSelected(picked);
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(GinkgoRadii.button),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GinkgoSpacing.md,
              vertical: GinkgoSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: GinkgoTypography.caption.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: GinkgoSpacing.opticalIconInset),
                      Text(
                        format(value),
                        style: GinkgoTypography.callout.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_up_chevron_down,
                  size: GinkgoSpacing.md,
                  color: accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds the exported `.ics` or WakeUp download payload for [choice].
LearningDownload buildScheduleExportDownload({
  required ScheduleResponse snapshot,
  required List<ScheduleCourse> courses,
  required ScheduleExportChoice choice,
}) => switch (choice.format) {
  ScheduleExportFormat.ics => LearningDownload(
    scheduleIcsFileName(snapshot),
    buildScheduleIcsBytes(
      snapshot,
      includedCourseIds: choice.selectedIds,
      overrideCourses: courses,
    ),
  ),
  ScheduleExportFormat.wakeup => LearningDownload(
    scheduleWakeUpFileName(snapshot),
    buildWakeUpScheduleBytes(
      snapshot,
      includedCourseIds: choice.selectedIds,
      overrideCourses: courses,
    ),
  ),
};

/// Modal picker shown when multiple courses overlap in the same timetable slot.
Future<ScheduleCourse?> showScheduleConflictSheet(
  BuildContext context,
  List<ScheduleCourse> overlap,
) => showGinkgoModalSheet<ScheduleCourse>(
  context: context,
  builder: (sheetContext) => SafeArea(
    top: false,
    child: Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '该时段有 ${overlap.length} 门重叠课程',
            style: GinkgoTypography.headline.copyWith(
              color: CupertinoColors.label.resolveFrom(sheetContext),
            ),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          for (final course in overlap)
            ScheduleCourseRow(
              course: course,
              onTap: () => Navigator.of(sheetContext).pop(course),
            ),
        ],
      ),
    ),
  ),
);
