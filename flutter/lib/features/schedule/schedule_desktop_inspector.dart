import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/feature_intro.dart';

import 'schedule_style.dart';
import 'schedule_widgets.dart';

/// Right-hand course detail drawer rendered inline beside the schedule on wide
/// desktop windows.
class ScheduleDesktopInspector extends StatelessWidget {
  const ScheduleDesktopInspector({
    super.key,
    required this.course,
    required this.termName,
    required this.weekNumber,
    required this.week,
    required this.dayTitle,
    this.onOpenCheckIn,
    required this.onClose,
  });

  final ScheduleCourse course;
  final String termName;
  final int weekNumber;
  final ScheduleWeek? week;
  final String dayTitle;
  final VoidCallback? onOpenCheckIn;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final accent = courseColor(context, course.color, course.name);
    final divider = Container(
      height: GinkgoSpacing.hairline,
      color: GinkgoSurfaceTokens.dividerColor(context),
    );
    return Container(
      key: const Key('schedule-desktop-inspector'),
      width: GinkgoLayout.desktopScheduleInspectorWidth,
      decoration: BoxDecoration(
        color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
        border: Border(
          left: BorderSide(
            color: GinkgoSurfaceTokens.dividerColor(context),
            width: GinkgoSpacing.hairline,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '课程详情',
                    style: GinkgoTypography.headline.copyWith(
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                AppleToolbarButton(
                  key: const Key('schedule-inspector-close'),
                  label: '关闭详情',
                  onPressed: onClose,
                  child: const Icon(CupertinoIcons.xmark),
                ),
              ],
            ),
          ),
          divider,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: GinkgoSpacing.xxl),
              children: [
                FeatureIntro(
                  icon: CupertinoIcons.calendar,
                  title: course.name,
                  description: '$dayTitle · 第 $weekNumber 周',
                  color: accent,
                  prominent: true,
                ),
                ScheduleSection(
                  title: '时间与地点',
                  children: [
                    ScheduleDetailLine(
                      label: '星期',
                      value: weekdayNames[course.day - 1],
                    ),
                    ScheduleDetailLine(
                      label: '节次',
                      value: '第 ${course.startSection}–${course.endSection} 节',
                    ),
                    ScheduleDetailLine(
                      label: '开始时间',
                      value: course.startTime ?? '待定',
                    ),
                    ScheduleDetailLine(
                      label: '结束时间',
                      value: course.endTime ?? '待定',
                    ),
                    ScheduleDetailLine(
                      label: '地点',
                      value: course.place ?? '待定',
                    ),
                    ScheduleDetailLine(
                      label: '教师',
                      value: course.teacher ?? '待定',
                    ),
                  ],
                ),
                ScheduleSection(
                  title: '所属教学周',
                  children: [
                    ScheduleDetailLine(label: '学期', value: termName),
                    ScheduleDetailLine(label: '周次', value: '第 $weekNumber 周'),
                    if (week != null)
                      ScheduleDetailLine(
                        label: '日期范围',
                        value:
                            '${shortDate(week!.startDate)} – ${shortDate(week!.endDate)}',
                      ),
                    ScheduleDetailLine(label: '上课日期', value: dayTitle),
                  ],
                ),
                ScheduleSection(
                  title: '课程签到',
                  children: [
                    Padding(
                      padding: GinkgoSpacing.edgeInsetsCard,
                      child: Text(
                        '尚未关联签到记录',
                        style: GinkgoTypography.subheadline.copyWith(
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
                    ),
                    if (onOpenCheckIn != null)
                      ScheduleChevronRow(
                        onTap: onOpenCheckIn!,
                        child: const Text('打开签到列表'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
