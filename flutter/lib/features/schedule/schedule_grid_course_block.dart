import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

import 'schedule_style.dart';

/// Pastel iOS timetable block with a saturated top accent bar and room tag.
class ScheduleGridCourseBlock extends StatelessWidget {
  const ScheduleGridCourseBlock({
    super.key,
    required this.course,
    required this.onTap,
    this.overlapCount = 1,
  });
  final ScheduleCourse course;
  final VoidCallback onTap;
  final int overlapCount;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final color = courseColor(context, course.color, course.name);
    final span = course.endSection - course.startSection + 1;
    final place = course.place?.trim() ?? '';
    return Semantics(
      button: true,
      label:
          '${course.name}，${weekdayNames[course.day - 1]}，${courseDetail(course)}'
          '${overlapCount > 1 ? '，另有 ${overlapCount - 1} 门重叠课程' : ''}',
      child: CupertinoButton(
        key: Key('schedule-grid-course-${course.id}'),
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onTap,
        child: SizedBox.expand(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(GinkgoRadii.button),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: dark ? 0.26 : 0.14),
                    borderRadius: BorderRadius.circular(GinkgoRadii.button),
                    border: Border.all(
                      color: color.withValues(alpha: dark ? 0.42 : 0.25),
                      width: GinkgoSpacing.hairline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: GinkgoSpacing.opticalIconInset + 1, color: color),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(GinkgoSpacing.xs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  course.name,
                                  maxLines: span >= 3 ? 5 : (span == 2 ? 3 : 2),
                                  overflow: TextOverflow.ellipsis,
                                  style: GinkgoTypography.caption.copyWith(
                                    height: 1.18,
                                    fontWeight: FontWeight.w700,
                                    color: CupertinoColors.label.resolveFrom(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                              if (place.isNotEmpty)
                                place.length <= 7
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          place,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: GinkgoTypography.caption2
                                              .copyWith(
                                                height: 1.12,
                                                fontWeight: FontWeight.w600,
                                                color: color,
                                              ),
                                        ),
                                      )
                                    : Text(
                                        place,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GinkgoTypography.caption2
                                            .copyWith(
                                              height: 1.12,
                                              fontWeight: FontWeight.w600,
                                              color: color,
                                            ),
                                      ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (overlapCount > 1)
                  Positioned(
                    right: GinkgoSpacing.opticalIconInset,
                    top: GinkgoSpacing.xs,
                    child: DecoratedBox(
                      key: Key('schedule-grid-overlap-${course.id}'),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(GinkgoRadii.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.xs,
                          vertical: GinkgoSpacing.hairline,
                        ),
                        child: Text(
                          '+${overlapCount - 1}',
                          style: GinkgoTypography.caption2.copyWith(
                            color: CupertinoColors.white,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
