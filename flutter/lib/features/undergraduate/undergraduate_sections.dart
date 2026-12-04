import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

class UndergraduateGraduateNotice extends StatelessWidget {
  const UndergraduateGraduateNotice({super.key, this.onOpenFeature});

  final ValueChanged<String>? onOpenFeature;

  @override
  Widget build(BuildContext context) => AppleSection(
    children: [
      AppleListTile(
        key: const Key('undergraduate-graduate-hint'),
        leading: Icon(
          CupertinoIcons.info_circle_fill,
          color: AppleDesign.statusPending.resolveFrom(context),
        ),
        title: const Text('当前账号已自动使用研究生课表源'),
        subtitle: const Text('本科考试接口仅对本科生开放，研究生学籍与学分请前往研究生教务。'),
        trailing: onOpenFeature != null
            ? const CupertinoListTileChevron()
            : null,
        onTap: onOpenFeature == null ? null : () => onOpenFeature!('graduate'),
      ),
    ],
  );
}

class UndergraduateExamsSection extends StatelessWidget {
  const UndergraduateExamsSection({
    super.key,
    required this.exams,
    required this.looksGraduateTerm,
  });

  final List<ScheduleExam> exams;
  final bool looksGraduateTerm;

  @override
  Widget build(BuildContext context) => AppleSection(
    header: const FeatureSectionTitle(
      '本科考试安排',
      icon: CupertinoIcons.doc_checkmark_fill,
      color: GinkgoColors.accent,
    ),
    children: exams.isEmpty
        ? [
            if (looksGraduateTerm)
              AppleListTile(
                leading: Icon(
                  CupertinoIcons.calendar_badge_minus,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                title: const Text('本科考试接口未对研究生开放'),
                subtitle: const Text('可在课表页查看日程或前往研究生教务。'),
              )
            else
              const AppleEmptyState(
                icon: CupertinoIcons.calendar_badge_minus,
                title: '本学期暂无考试安排',
                description: '教务系统发布考场与座号后将自动在此汇总显示。',
              ),
          ]
        : [for (final exam in exams) _ExamTile(exam: exam)],
  );
}

class UndergraduateQuickActionsSection extends StatelessWidget {
  const UndergraduateQuickActionsSection({
    super.key,
    required this.onOpenFeature,
  });

  final ValueChanged<String> onOpenFeature;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        key: const Key('undergrad-open-schedule'),
        id: 'schedule',
        title: '周课表',
        subtitle: '学期周次与教室',
        icon: CupertinoIcons.calendar,
        color: GinkgoColors.resourceBlue,
      ),
      (
        key: const Key('undergrad-open-grades'),
        id: 'grades',
        title: '成绩与绩点',
        subtitle: '成绩、学分与试算',
        icon: CupertinoIcons.chart_bar_alt_fill,
        color: GinkgoColors.resourcePurple,
      ),
      (
        key: const Key('undergrad-open-bykc'),
        id: 'bykc',
        title: '博雅课程',
        subtitle: '目录与开抢提醒',
        icon: CupertinoIcons.book_solid,
        color: GinkgoColors.resourceTeal,
      ),
      (
        key: const Key('undergrad-open-evaluation'),
        id: 'teaching-evaluation',
        title: '课程评教',
        subtitle: '评教进度核对',
        icon: CupertinoIcons.checkmark_rectangle,
        color: GinkgoColors.resourceTeal,
      ),
      (
        key: const Key('undergrad-open-homework'),
        id: 'homework',
        title: 'SPOC 作业',
        subtitle: '截止倒计时',
        icon: CupertinoIcons.doc_text,
        color: GinkgoColors.accent,
      ),
      (
        key: const Key('undergrad-open-learning'),
        id: 'learning',
        title: 'SPOC 学习',
        subtitle: '资料、公告与测验',
        icon: CupertinoIcons.book_circle,
        color: GinkgoColors.resourceBlue,
      ),
    ];
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final surface = CupertinoColors.secondarySystemGroupedBackground
        .resolveFrom(context);
    final border = CupertinoColors.separator
        .resolveFrom(context)
        .withValues(alpha: dark ? 0.45 : 0.35);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    Widget buildCard(
      ({
        Key key,
        String id,
        String title,
        String subtitle,
        IconData icon,
        Color color,
      }) item,
    ) => CupertinoButton(
      key: item.key,
      padding: EdgeInsets.zero,
      minimumSize: GinkgoButtonTokens.minTarget,
      onPressed: () => onOpenFeature(item.id),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(GinkgoRadii.group),
          border: Border.all(color: border, width: GinkgoSpacing.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(GinkgoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GinkgoIconTile(
                    icon: item.icon,
                    size: GinkgoIconTokens.md,
                    iconSize: GinkgoIconTokens.glyphMd,
                    color: item.color,
                  ),
                  const CupertinoListTileChevron(),
                ],
              ),
              const SizedBox(height: GinkgoSpacing.sm),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.callout.copyWith(
                  color: labelColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: GinkgoSpacing.opticalIconInset),
              Text(
                item.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GinkgoTypography.caption.copyWith(color: secondary),
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(
        left: GinkgoSpacing.pageInset,
        top: GinkgoSpacing.xl,
        right: GinkgoSpacing.pageInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(
              left: GinkgoSpacing.sm,
              bottom: GinkgoSpacing.sm,
            ),
            child: FeatureSectionTitle(
              '教务常用功能',
              icon: CupertinoIcons.square_grid_2x2_fill,
              color: GinkgoColors.resourceBlue,
            ),
          ),
          for (var i = 0; i < items.length; i += 2) ...[
            if (i > 0) const SizedBox(height: GinkgoSpacing.sm),
            Row(
              children: [
                Expanded(child: buildCard(items[i])),
                const SizedBox(width: GinkgoSpacing.sm),
                Expanded(child: buildCard(items[i + 1])),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({required this.exam});

  final ScheduleExam exam;

  @override
  Widget build(BuildContext context) {
    final timeLine = [
      if (exam.examDate?.isNotEmpty == true) exam.examDate!,
      if (exam.startTime?.isNotEmpty == true && exam.endTime?.isNotEmpty == true)
        '${exam.startTime}-${exam.endTime}'
      else if (exam.examTimeDescription?.isNotEmpty == true)
        exam.examTimeDescription!,
    ].join(' · ');
    final placeLine = [
      if (exam.examPlace?.isNotEmpty == true) exam.examPlace!,
      if (exam.examSeatNo?.isNotEmpty == true) '座号 ${exam.examSeatNo!}',
      if (exam.examType?.isNotEmpty == true) exam.examType!,
    ].join(' · ');

    return AppleListTile(
      leading: const Icon(
        CupertinoIcons.clock_fill,
        color: GinkgoColors.accent,
      ),
      title: Text(exam.courseName),
      subtitle: Text(
        [
          if (timeLine.isNotEmpty) timeLine,
          if (placeLine.isNotEmpty) placeLine,
        ].join('\n'),
      ),
      trailing: exam.week != null
          ? GinkgoBadge(
              label: '第 ${exam.week} 周',
              icon: CupertinoIcons.calendar,
            )
          : null,
    );
  }
}
