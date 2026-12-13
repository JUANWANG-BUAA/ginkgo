import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/grade_simulator.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Interactive local-only GPA / weighted average calculator for GradesPage.
class GradeSimulatorPanel extends StatefulWidget {
  const GradeSimulatorPanel({
    super.key,
    required this.courses,
    required this.termName,
    required this.presets,
    required this.activePreset,
    required this.selectedIds,
    required this.exclusionReasons,
    required this.onSelectPreset,
    required this.onToggleCourse,
    required this.onSelectAll,
    required this.onClearAll,
    required this.onImportPreset,
  });

  final List<GradeCourse> courses;
  final String termName;
  final List<GradeRulePreset> presets;
  final GradeRulePreset activePreset;
  final Set<String> selectedIds;
  final Map<String, String> exclusionReasons;
  final ValueChanged<GradeRulePreset> onSelectPreset;
  final ValueChanged<String> onToggleCourse;
  final VoidCallback onSelectAll;
  final VoidCallback onClearAll;
  final ValueChanged<GradeRulePreset> onImportPreset;

  @override
  State<GradeSimulatorPanel> createState() => _GradeSimulatorPanelState();
}

class _GradeSimulatorPanelState extends State<GradeSimulatorPanel> {
  String? _statusMessage;

  Future<void> _copySummary(GradeSimulationResult result) async {
    final text = formatGradeSimulationSummary(
      result,
      termName: widget.termName,
      presetName: widget.activePreset.name,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      setState(() => _statusMessage = '已复制试算摘要到剪贴板');
    }
  }

  Future<void> _openImportDialog() async {
    final controller = TextEditingController(
      text: const GradeRulePreset(
        name: '推免核心课示例',
        includeCourseTypes: ['必修', '核心'],
        excludeNameKeywords: ['体育'],
        minCredit: 1.0,
      ).encodeJson(),
    );
    String? dialogError;
    GradeRulePreset? imported;
    try {
      imported = await showCupertinoDialog<GradeRulePreset>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => CupertinoAlertDialog(
            title: const Text('导入规则配置（JSON）'),
            content: Padding(
              padding: const EdgeInsets.only(top: GinkgoSpacing.sm),
              child: Column(
                children: [
                  Text(
                    '支持字段：includeCourseTypes、excludeCourseTypes、excludeNameKeywords、minCredit。',
                    style: AppleDesign.caption,
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  CupertinoTextField(
                    key: const Key('grade-sim-rule-input'),
                    controller: controller,
                    maxLines: 7,
                    style: AppleDesign.caption,
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      dialogError!,
                      style: AppleDesign.caption.copyWith(
                        color: AppleDesign.statusDanger.resolveFrom(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () {
                  final parsed = GradeRulePreset.parseJson(controller.text);
                  if (parsed == null) {
                    setDialogState(() => dialogError = 'JSON 格式或字段不合法，请检查后重试。');
                    return;
                  }
                  Navigator.of(context).pop(parsed);
                },
                child: const Text('套用规则'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
    if (imported != null && mounted) {
      widget.onImportPreset(imported);
      setState(() => _statusMessage = '已导入并套用规则：${imported!.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = simulateSelectedGrades(widget.courses, widget.selectedIds);
    final avgLabel = result.weightedAverage == null
        ? '—'
        : result.weightedAverage!.toStringAsFixed(2);
    final gpaLabel = result.buaaGpa == null
        ? '—'
        : result.buaaGpa!.toStringAsFixed(3);

    return Column(
      children: [
        SummaryStrip(
          items: [
            SummaryItem(
              '试算均分',
              avgLabel,
              icon: CupertinoIcons.number_square,
            ),
            SummaryItem(
              '北航 GPA',
              gpaLabel,
              icon: CupertinoIcons.star_circle,
            ),
            SummaryItem(
              '已选学分',
              result.totalCredits.toStringAsFixed(1),
              icon: CupertinoIcons.book,
            ),
            SummaryItem(
              '纳入课程',
              '${result.includedCount} 门',
              icon: CupertinoIcons.checkmark_circle,
            ),
          ],
        ),
        AppleSection(
          header: const Text('规则与批量操作'),
          children: [
            ApplePickerTile<GradeRulePreset>(
              key: const Key('grade-sim-preset-picker'),
              title: '筛选规则',
              value: widget.activePreset,
              values: widget.presets,
              label: (p) => p.name,
              onSelected: widget.onSelectPreset,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GinkgoSpacing.base,
                vertical: GinkgoSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: GinkgoActionButton(
                          key: const Key('grade-sim-select-all'),
                          label: '全选有效成绩',
                          icon: CupertinoIcons.checkmark_alt,
                          compact: true,
                          variant: GinkgoButtonVariant.tinted,
                          onPressed: widget.onSelectAll,
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      Expanded(
                        child: GinkgoActionButton(
                          key: const Key('grade-sim-clear-all'),
                          label: '清空勾选',
                          icon: CupertinoIcons.clear,
                          compact: true,
                          variant: GinkgoButtonVariant.subtle,
                          onPressed: widget.onClearAll,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: GinkgoActionButton(
                          key: const Key('grade-sim-import-rule'),
                          label: '导入 JSON 规则',
                          icon: CupertinoIcons.doc_plaintext,
                          compact: true,
                          variant: GinkgoButtonVariant.subtle,
                          onPressed: _openImportDialog,
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      Expanded(
                        child: GinkgoActionButton(
                          key: const Key('grade-sim-copy-summary'),
                          label: '复制试算摘要',
                          icon: CupertinoIcons.doc_on_doc,
                          compact: true,
                          variant: GinkgoButtonVariant.tinted,
                          onPressed: () => _copySummary(result),
                        ),
                      ),
                    ],
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      _statusMessage!,
                      style: AppleDesign.footnote.copyWith(
                        color: AppleDesign.statusSuccess.resolveFrom(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        AppleSection(
          header: Text(
            '勾选参与试算的课程（不可计分 ${result.nonNumericCount} 门）',
          ),
          children: [
            for (final course in widget.courses) _courseRow(context, course),
          ],
        ),
        const SizedBox(height: GinkgoSpacing.xxl),
        const SizedBox(height: GinkgoSpacing.xxl),
      ],
    );
  }

  Widget _courseRow(BuildContext context, GradeCourse course) {
    final ineligible = gradeNumericIneligibilityReason(course);
    final selected = ineligible == null && widget.selectedIds.contains(course.id);
    final reason = ineligible ?? widget.exclusionReasons[course.id];
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = CupertinoTheme.of(context).primaryColor;
    final detailParts = [
      '成绩 ${course.score}',
      if (course.credit != null) '${course.credit!.toStringAsFixed(1)} 学分',
      if (course.courseType?.trim().isNotEmpty == true) course.courseType!.trim(),
      if (!selected && reason != null) reason,
    ];
    return AppleListTile(
      key: ValueKey('grade-sim-row-${course.id}'),
      onTap: ineligible == null ? () => widget.onToggleCourse(course.id) : null,
      leading: Icon(
        ineligible != null
            ? CupertinoIcons.minus_circle
            : selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
        color: ineligible != null
            ? AppleDesign.statusInactive.resolveFrom(context)
            : selected
                ? accent
                : secondary,
      ),
      title: Text(course.name, style: AppleDesign.callout),
      subtitle: Text(
        detailParts.join(' · '),
        style: AppleDesign.footnote.copyWith(color: secondary),
      ),
    );
  }
}
