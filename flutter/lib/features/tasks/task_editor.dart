import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

class TaskDraft {
  const TaskDraft(this.title, this.due);
  final String title, due;
}

/// User must explicitly confirm. Failed saves retain all editable fields.
class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    this.title = '',
    this.due = '',
    this.sourceAssignmentId,
    this.isNew = true,
    required this.onSave,
  });
  final String title, due;
  final String? sourceAssignmentId;
  final bool isNew;
  final Future<bool> Function(TaskDraft draft) onSave;
  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  late final title = TextEditingController(text: widget.title);
  late final initialDue = localTaskDueInput(widget.due);
  late final due = TextEditingController(text: initialDue);

  String? get deadline {
    final raw = due.text.trim();
    if (raw == initialDue && isLocalTaskDue(widget.due)) return widget.due;
    if (isLocalTaskDue(raw)) return raw;
    final zoned = localTaskDueFromHomework(raw);
    return zoned.isNotEmpty && isLocalTaskDue(zoned) ? zoned : null;
  }

  String deadlineHint(String? value) {
    if (value == null) return '日期或时间无效。请重新选择，或输入 2026-12-24 18:30。';
    if (value.isEmpty) return '可只选日期，也可以指定时刻。';
    final date = todayDate(value);
    final day = date ?? parseSchoolTimestamp(value)!;
    final now = todaySchoolNow(DateTime.now());
    final distance = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    final when = switch (distance) {
      0 => '今天',
      1 => '明天',
      -1 => '昨天',
      _ => '${day.month}月${day.day}日',
    };
    final time = date == null
        ? localTaskDueInput(value).split(' ').last
        : '当天结束前';
    return '$when · ${schoolWeekdays[day.weekday - 1]} · $time';
  }

  bool get titleTooLong => title.text.trim().runes.length > 500;
  bool get canSave =>
      !saving &&
      error == null &&
      title.text.trim().isNotEmpty &&
      !titleTooLong &&
      deadline != null;

  void setDue(String text) {
    FocusScope.of(context).unfocus();
    setState(() => due.text = text);
  }

  bool saving = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    due.dispose();
    super.dispose();
  }

  /// Unsaved edits must be confirmed before the draft is thrown away; an
  /// untouched editor closes without a dialog.
  bool get _dirty => title.text != widget.title || due.text != initialDue;

  Future<void> _confirmDiscard() async {
    final leave = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('放弃未保存的修改？'),
        content: const Text('返回后本次编辑的内容不会保留。'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('继续编辑'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('放弃修改'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  Future<void> pickDeadline({required bool includeTime}) async {
    if (saving) return;
    FocusScope.of(context).unfocus();
    final raw = deadline ?? '';
    final parsed = parseSchoolTimestamp(raw) ?? todayDate(raw);
    final now = todaySchoolNow(DateTime.now());
    final seed = parsed ?? now;
    final dateOnly = raw.length == 10;
    // Picker DateTime is a wall-clock carrier, never device timezone conversion.
    var selected = DateTime(
      seed.year,
      seed.month,
      seed.day,
      dateOnly ? now.hour : seed.hour,
      dateOnly ? now.minute : seed.minute,
    );
    final result = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (popupContext) => Container(
        color: CupertinoColors.systemBackground.resolveFrom(popupContext),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(GinkgoSpacing.md),
                child: Text('截止时间 · 北京时间'),
              ),
              Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 24,
                children: [
                  CupertinoButton(
                    minimumSize: const Size(48, 48),
                    onPressed: () => Navigator.pop(popupContext),
                    child: const Text('取消'),
                  ),
                  CupertinoButton(
                    key: const Key('task-picker-confirm'),
                    minimumSize: const Size(48, 48),
                    onPressed: () => Navigator.pop(popupContext, selected),
                    child: const Text('确定'),
                  ),
                ],
              ),
              SizedBox(
                height: GinkgoSpacing.wheelPickerHeight,
                child: CupertinoDatePicker(
                  key: const Key('task-deadline-picker'),
                  mode: includeTime
                      ? CupertinoDatePickerMode.dateAndTime
                      : CupertinoDatePickerMode.date,
                  use24hFormat: true,
                  initialDateTime: selected,
                  onDateTimeChanged: (value) => selected = value,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    String two(int n) => n.toString().padLeft(2, '0');
    final day = schoolDateString(result);
    setDue(
      includeTime ? '$day ${two(result.hour)}:${two(result.minute)}' : day,
    );
  }

  Future<void> save() async {
    if (!canSave) return;
    final value = deadline!;
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final ok = await widget.onSave(TaskDraft(title.text.trim(), value));
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
        return;
      }
    } catch (_) {
      // A write may have reached storage. Never retry automatically.
    }
    if (mounted) {
      setState(() {
        saving = false;
        error = '保存未确认，草稿已保留。请返回刷新待办核对后再操作。';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = GinkgoTypography.footnote.copyWith(
      color: AppleDesign.statusInactive.resolveFrom(context),
      height: 1.4,
    );
    final warning = note.copyWith(
      color: AppleDesign.statusDanger.resolveFrom(context),
    );
    return PopScope(
      canPop: !saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || saving) return;
        _confirmDiscard();
      },
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
          context,
        ),
        navigationBar: CupertinoNavigationBar(
          middle: Text(widget.isNew ? '新增待办' : '编辑待办'),
          leading: saving ? const SizedBox.shrink() : null,
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _fields(note, warning),
                      if (widget.sourceAssignmentId != null)
                        AppleSection(
                          children: [
                            Padding(
                              padding: GinkgoSpacing.edgeInsetsCard,
                              child: Text(
                                '来自学校作业。修改本机待办会保留原关联。',
                                style: GinkgoTypography.footnote.copyWith(
                                  color: AppleDesign.statusInactive.resolveFrom(
                                    context,
                                  ),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          GinkgoSpacing.xxl,
                          GinkgoSpacing.base,
                          GinkgoSpacing.xxl,
                          GinkgoSpacing.xl,
                        ),
                        child: Text(
                          '这是本机个人待办，标记完成不代表已向学校提交作业。',
                          style: GinkgoTypography.footnote.copyWith(
                            color: AppleDesign.statusInactive.resolveFrom(
                              context,
                            ),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: error != null
                    ? Semantics(
                        liveRegion: true,
                        child: Text(error!, style: warning),
                      )
                    : CupertinoButton.filled(
                        key: const Key('task-save'),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          vertical: GinkgoSpacing.sm,
                        ),
                        onPressed: canSave ? save : null,
                        child: saving
                            ? const GinkgoActivity(size: 17)
                            : Text(
                                widget.isNew ? '确认添加' : '保存',
                                style: GinkgoTypography.headline.copyWith(
                                  color: canSave
                                      ? CupertinoTheme.of(context)
                                            .primaryContrastingColor
                                      : CupertinoColors.secondaryLabel
                                            .resolveFrom(context),
                                ),
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields(TextStyle note, TextStyle warning) {
    final value = deadline;
    final valid = value != null;
    return AppleSection(
      children: [
        Padding(
          padding: GinkgoSpacing.edgeInsetsCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '待办内容',
                style: GinkgoTypography.headline.copyWith(
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              CupertinoTextField(
                key: const Key('task-title'),
                controller: title,
                padding: const EdgeInsets.all(GinkgoSpacing.md),
                style: GinkgoTypography.body.copyWith(
                  color: CupertinoColors.label.resolveFrom(context),
                ),
                placeholder: '要做什么？',
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                enabled: !saving,
                onChanged: (_) => setState(() {}),
              ),
              if (titleTooLong) Text('内容不能超过 500 个字符。', style: warning),
              const SizedBox(height: GinkgoSpacing.xl),
              Text(
                '截止时间（北京时间）',
                style: GinkgoTypography.headline.copyWith(
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              CupertinoTextField(
                key: const Key('task-due'),
                controller: due,
                padding: const EdgeInsets.all(GinkgoSpacing.md),
                placeholder: '可选，留空不设截止时间',
                enabled: !saving,
                autocorrect: false,
                minLines: 1,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              Semantics(
                liveRegion: !valid,
                child: Text(deadlineHint(value), style: valid ? note : warning),
              ),
              const SizedBox(height: GinkgoSpacing.md),
              _deadlineChoices(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _deadlineChoices() => Wrap(
    spacing: GinkgoSpacing.sm,
    runSpacing: GinkgoSpacing.sm,
    children: [
      for (final days in [0, 1])
        _choice(
          days == 0 ? 'task-today' : 'task-tomorrow',
          days == 0 ? '今天内' : '明天内',
          () => setDue(
            schoolDateString(
              todaySchoolNow(DateTime.now()).add(Duration(days: days)),
            ),
          ),
        ),
      _choice('task-pick-date', '选日期', () => pickDeadline(includeTime: false)),
      _choice(
        'task-pick-time',
        '选日期和时间',
        () => pickDeadline(includeTime: true),
      ),
      CupertinoButton(
        key: const Key('task-clear-due'),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.sm),
        onPressed: saving || due.text.isEmpty ? null : () => setDue(''),
        child: const Text(
          '清除截止时间',
          style: TextStyle(fontSize: AppleDesign.calloutSize),
        ),
      ),
    ],
  );

  Widget _choice(String key, String label, VoidCallback onPressed) =>
      CupertinoButton(
        key: Key(key),
        color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
        padding: const EdgeInsets.symmetric(
          horizontal: GinkgoSpacing.md,
          vertical: GinkgoSpacing.sm,
        ),
        borderRadius: BorderRadius.circular(GinkgoRadii.panel),
        minimumSize: const Size(48, 48),
        onPressed: saving ? null : onPressed,
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppleDesign.calloutSize,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      );
}
