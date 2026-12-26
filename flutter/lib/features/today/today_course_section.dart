import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'today_action_row.dart';
import 'today_course_focus.dart';
import 'today_course_list.dart';
import 'today_presentation.dart';

/// Shown until the first course payload lands. The section keeps the same
/// heading so the page never changes shape between loading and loaded.
class TodayCoursePlaceholder extends StatelessWidget {
  const TodayCoursePlaceholder({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => TodayVisualSection(
    header: const Text('今日课程'),
    children: [
      SectionFeedback(
        loading: loading,
        label: '正在读取今天课程…',
        hasData: false,
        error: error,
        onRetry: onRetry,
      ),
    ],
  );
}

/// The loaded "today's courses" section: timeline focus card, fused inline
/// check-in actions, expandable course list and entry to the full timetable.
class TodayCourseSection extends StatelessWidget {
  const TodayCourseSection({
    super.key,
    required this.data,
    required this.now,
    required this.loading,
    required this.error,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onRetry,
    this.onOpenSchedule,
    this.demo = false,
    this.checkinSection,
    this.preview,
    this.onCheckInRetry,
    this.onOpenCheckIn,
  });

  final TodayResponse data;
  final DateTime now;
  final bool loading;
  final String? error;

  /// Whether the full course list is unfolded below the focus card.
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSchedule;
  final bool demo;
  final RefreshSection<CheckInResponse>? checkinSection;
  final TodayCoursePreview? preview;
  final VoidCallback? onCheckInRetry;
  final VoidCallback? onOpenCheckIn;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(data.date);
    final dateLabel = date == null ? data.date : schoolDateWeekdayLabel(date);
    final courses = data.courses;
    final isToday =
        todayDate(data.date) == DateTime.utc(now.year, now.month, now.day);
    if (courses.isEmpty && isToday && error == null) {
      return const SizedBox.shrink();
    }
    final showFooter = (error != null || !isToday) && data.fetchedAt != null;
    final checkin = checkinSection;
    final checkinData = checkin?.value;
    final checkinError = checkin == null
        ? null
        : switch (checkin.failure) {
            FailureCode.moduleAuthRequired => '签到服务认证未完成',
            _ when checkinData == null && checkin.error != null => '签到状态暂时无法读取',
            _ => checkin.error,
          };
    final showInlineCheckInStrip =
        courses.isNotEmpty && checkin != null && checkinData == null;

    final combineActions =
        showInlineCheckInStrip &&
        !checkin.loading &&
        checkinError == null &&
        onCheckInRetry != null &&
        GinkgoLayout.isDesktopPlatform(context);

    return TodayVisualSection(
      key: const Key('today-courses'),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TodaySectionHeader(
            icon: CupertinoIcons.calendar_today,
            title: '今日课程',
            badge: courses.isEmpty
                ? null
                : isToday
                ? '今天 ${courses.length} 节课'
                : '${courses.length} 节课',
            actionLabel: onOpenSchedule == null ? null : '完整课表',
            onAction: onOpenSchedule,
          ),
          if (!isToday) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              dateLabel,
              style: GinkgoTypography.caption.copyWith(
                color: AppleDesign.statusInactive.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
      footer: showFooter
          ? Text('课表同步：${schoolTimestampLabel(data.fetchedAt)}')
          : null,
      children: [
        if (loading || error != null)
          SectionFeedback(
            loading: loading,
            label: '正在更新今天课程…',
            hasData: true,
            quietWhenRefreshing: true,
            error: error,
            onRetry: onRetry,
          ),
        if (courses.isEmpty && isToday)
          TodayCourseEmpty(error: error, onOpenSchedule: onOpenSchedule),
        if (courses.isEmpty && !isToday)
          TodayCourseFocus(data: data, now: now, onOpen: onOpenSchedule),
        if (courses.isNotEmpty) ...[
          TodayCourseFocus(
            data: data,
            now: now,
            stale: error != null,
            showUpcoming: !expanded,
            onOpen: onOpenSchedule,
            preview: preview,
            onOpenCheckIn: onOpenCheckIn,
          ),
          _CourseActions(
            expanded: expanded,
            onToggle: onToggleExpanded,
            onCheckIn: combineActions ? onCheckInRetry : null,
          ),
          GinkgoDisclosure(
            expanded: expanded,
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, course) in courses.indexed) ...[
                  const TodayVisualDivider(),
                  TodayCourseRow(
                    key: Key('today-course-$index-${course.name}'),
                    course: course,
                    status:
                        TodayCourseWindow.parse(
                          data.date,
                          course.time,
                        )?.status(now) ??
                        '时间待确认',
                    checkin: preview?.focus?.$1 == course
                        ? null
                        : preview?.visibleCheckIns[course],
                    onOpenCheckIn: onOpenCheckIn,
                  ),
                ],
              ],
            ),
          ),
          if (showInlineCheckInStrip && !combineActions) ...[
            const TodayVisualDivider(),
            KeyedSubtree(
              key: const Key('today-checkin'),
              child: !checkin.loading && checkinError == null
                  ? TodayActionRow(
                      summary: true,
                      title: '查看课程签到',
                      onTap: onCheckInRetry,
                    )
                  : SectionFeedback(
                      loading: checkin.loading,
                      label: '正在读取签到状态…',
                      hasData: false,
                      quietWhenRefreshing: true,
                      error: checkinError,
                      onRetry: onCheckInRetry ?? () {},
                    ),
            ),
          ],
        ],
      ],
    );
  }
}

class _CourseActions extends StatelessWidget {
  const _CourseActions({
    required this.expanded,
    required this.onToggle,
    this.onCheckIn,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onCheckIn;

  @override
  Widget build(BuildContext context) {
    final combined = onCheckIn != null;
    final toggle = Semantics(
      expanded: expanded,
      child: CupertinoButton(
        key: const Key('today-toggle-courses'),
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: onToggle,
        child: Row(
          mainAxisSize: combined ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Flexible(
              fit: combined ? FlexFit.loose : FlexFit.tight,
              child: Text(
                expanded ? '收起今日课程' : '展开今日课程',
                style: GinkgoTypography.subheadline.copyWith(
                  color: CupertinoTheme.of(context).primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (combined) const SizedBox(width: GinkgoSpacing.sm),
            GinkgoRotateChevron(
              rotated: expanded,
              icon: CupertinoIcons.chevron_down,
              rotatedTurns: 0.5,
              size: GinkgoIconTokens.glyphSm,
              color: CupertinoTheme.of(context).primaryColor,
            ),
          ],
        ),
      ),
    );
    if (!combined) return toggle;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          toggle,
          Padding(
            padding: const EdgeInsets.only(right: GinkgoSpacing.small),
            child: GinkgoActionButton(
              buttonKey: const Key('today-checkin'),
              label: '查看课程签到',
              icon: CupertinoIcons.checkmark_seal,
              variant: GinkgoButtonVariant.ghost,
              onPressed: onCheckIn,
            ),
          ),
        ],
      ),
    );
  }
}
