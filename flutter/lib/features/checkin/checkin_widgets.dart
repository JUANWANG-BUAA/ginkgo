import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/application/contracts.dart';

/// One course with its sign-in status, merged-record notes and the classroom
/// QR sign-in sheet trigger.
class CheckinCourseRow extends StatelessWidget {
  const CheckinCourseRow({
    super.key,
    required this.course,
    required this.windowOpen,
    required this.canSubmit,
    required this.onSubmit,
  });
  final CheckInCourse course;
  final bool windowOpen;

  /// Whether this course is eligible for QR sign-in (not history, status and
  /// record rules).
  final bool canSubmit;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final (icon, semanticColor, label) = switch (course.status) {
      CheckInStatus.signed => (
        CupertinoIcons.checkmark_circle_fill,
        AppleDesign.statusSuccess,
        '已签到',
      ),
      CheckInStatus.notSigned => (
        CupertinoIcons.circle,
        AppleDesign.statusInactive,
        '未签到',
      ),
      CheckInStatus.unknown => (
        CupertinoIcons.question_circle_fill,
        AppleDesign.statusUncertain,
        '待确认',
      ),
    };
    final color = semanticColor.resolveFrom(context);
    final details = [
      schoolTimeRange(course.beginsAt, course.endsAt),
      if (course.classroomName != null) course.classroomName!,
      if (course.teacherName != null) course.teacherName!,
    ];
    return Padding(
      key: Key('checkin-course-${course.id}'),
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: GinkgoSpacing.edgeInsetsStatusGlyphAlignment,
                child: Icon(icon, size: 25, color: color),
              ),
              const SizedBox(width: GinkgoSpacing.md),
              Expanded(
                child: Text(
                  course.courseName,
                  style: GinkgoTypography.headline.copyWith(
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          Text(
            details.join(' · '),
            style: GinkgoTypography.subheadline.copyWith(
              height: 1.4,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          Wrap(
            spacing: GinkgoSpacing.md,
            runSpacing: GinkgoSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label,
                style: GinkgoTypography.subheadline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              if (course.mergedRecordCount > 1)
                Text(
                  '合并 ${course.mergedRecordCount} 条',
                  style: GinkgoTypography.footnote.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              if (course.conflicting || course.signInAllowed == false)
                Text(
                  '记录不一致',
                  style: GinkgoTypography.footnote.copyWith(
                    color: AppleDesign.statusPending,
                  ),
                ),
              if (canSubmit)
                CupertinoButton(
                  key: Key('checkin-submit-${course.id}'),
                  padding: EdgeInsets.zero,
                  minimumSize: GinkgoButtonTokens.minTarget,
                  onPressed: !windowOpen ? null : onSubmit,
                  child: windowOpen && onSubmit != null
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: CupertinoTheme.of(context).primaryColor,
                            borderRadius: BorderRadius.circular(
                              GinkgoButtonTokens.actionRadius,
                            ),
                          ),
                          child: Padding(
                            padding: GinkgoButtonTokens.paddingCompact,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.qrcode,
                                  size: GinkgoIconTokens.glyphSm,
                                  color: CupertinoDynamicColor.resolve(
                                    CupertinoTheme.of(
                                      context,
                                    ).primaryContrastingColor,
                                    context,
                                  ),
                                ),
                                const SizedBox(width: GinkgoSpacing.small),
                                Text(
                                  '签到码',
                                  style: GinkgoTypography.footnote.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: CupertinoDynamicColor.resolve(
                                      CupertinoTheme.of(
                                        context,
                                      ).primaryContrastingColor,
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : GinkgoBadge(
                          label: windowOpen ? '签到码' : '课前 10 分钟开放',
                          icon: CupertinoIcons.clock,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                          compact: true,
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Day totals: count tile, proportional status meter and readable legend.
/// The meter repeats the legend in semantics so TalkBack reads exact counts.
class CheckinStatusSummary extends StatelessWidget {
  const CheckinStatusSummary({
    super.key,
    required this.dateLabel,
    required this.scopeLabel,
    required this.signed,
    required this.notSigned,
    required this.unknown,
    required this.fetchedAt,
  });

  final String dateLabel;
  final String scopeLabel;
  final int signed, notSigned, unknown;
  final String? fetchedAt;

  @override
  Widget build(BuildContext context) {
    return AppleSection(
      header: Text(dateLabel),
      children: [
        AppleListTile(
          title: Text(scopeLabel),
          subtitle: Text(
            [
              '已签到 $signed',
              '未签到 $notSigned',
              if (unknown > 0) '待确认 $unknown',
            ].join(' · '),
            style: GinkgoTypography.subheadline.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          additionalInfo: Text(
            '核对 ${schoolClockLabel(fetchedAt)}',
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: GinkgoSpacing.base, right: GinkgoSpacing.base, bottom: GinkgoSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: '当天签到状态分布',
                value: '已签到 $signed，未签到 $notSigned，待确认 $unknown',
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                    child: SizedBox(
                      key: const Key('checkin-status-meter'),
                      height: GinkgoSpacing.sm,
                      child: Row(
                        children: [
                          if (signed > 0)
                            Expanded(
                              flex: signed,
                              child: ColoredBox(
                                color: AppleDesign.statusSuccess.resolveFrom(
                                  context,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          if (notSigned > 0)
                            Expanded(
                              flex: notSigned,
                              child: ColoredBox(
                                color: AppleDesign.statusPending.resolveFrom(
                                  context,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          if (unknown > 0)
                            Expanded(
                              flex: unknown,
                              child: ColoredBox(
                                color: AppleDesign.statusUncertain.resolveFrom(
                                  context,
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.md),
              Wrap(
                spacing: GinkgoSpacing.base,
                runSpacing: GinkgoSpacing.sm,
                children: [
                  _countLegend(
                    context,
                    '已签',
                    signed,
                    AppleDesign.statusSuccess,
                  ),
                  _countLegend(
                    context,
                    '待签',
                    notSigned,
                    AppleDesign.statusPending,
                  ),
                  if (unknown > 0)
                    _countLegend(
                      context,
                      '待核实',
                      unknown,
                      AppleDesign.statusUncertain,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _countLegend(
    BuildContext context,
    String title,
    int count,
    CupertinoDynamicColor color,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: color.resolveFrom(context),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: GinkgoSpacing.small),
      Text(
        '$title $count',
        style: TextStyle(
          fontSize: GinkgoTypography.footnote.fontSize,
          fontWeight: FontWeight.w600,
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
    ],
  );
}
