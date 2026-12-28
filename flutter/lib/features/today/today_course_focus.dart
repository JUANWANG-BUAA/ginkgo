import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/checkin_visibility.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

import 'today_action_row.dart';
import 'today_desktop_course.dart';
import 'today_presentation.dart';

/// Presentation-only interpretation of the existing Today clock range.
/// Invalid/absent clocks are unknown, never silently midnight.
class TodayCourseWindow {
  const TodayCourseWindow(this.starts, this.ends);
  final DateTime starts, ends;

  static final _windowPattern = RegExp(
    r'^(\d{1,2}):(\d{2})\s*[-–—~～]\s*(\d{1,2}):(\d{2})$',
  );

  static TodayCourseWindow? parse(String date, String? time) {
    final day = todayDate(date);
    final match = _windowPattern.firstMatch(time?.trim() ?? '');
    if (day == null || match == null) return null;
    final parts = [for (var i = 1; i <= 4; i++) int.parse(match[i]!)];
    if (parts[0] > 23 || parts[2] > 23 || parts[1] > 59 || parts[3] > 59) {
      return null;
    }
    final start = day.add(Duration(hours: parts[0], minutes: parts[1]));
    var end = day.add(Duration(hours: parts[2], minutes: parts[3]));
    if (end == start) return null;
    if (end.isBefore(start)) end = end.add(const Duration(days: 1));
    return TodayCourseWindow(start, end);
  }

  String status(DateTime now) => now.isBefore(starts)
      ? '尚未开始'
      : now.isBefore(ends)
      ? '正在上课'
      : '已结束';
}

/// The focus row and the standalone check-in list must agree on which
/// sessions are actually displayed, including when the course list is folded.
class TodayCoursePreview {
  const TodayCoursePreview._({
    this.unknownTime = false,
    this.focus,
    this.following,
    this.visibleCheckIns = const {},
  });

  factory TodayCoursePreview(
    TodayResponse data,
    DateTime now, {
    bool expanded = false,
    List<CheckInCourse> checkins = const [],
  }) {
    final day = todayDate(data.date);
    if (day == null || day != DateTime.utc(now.year, now.month, now.day)) {
      return const TodayCoursePreview._();
    }
    final known = <(TodayCourse, TodayCourseWindow)>[];
    for (final course in data.courses) {
      final window = TodayCourseWindow.parse(data.date, course.time);
      if (window != null) known.add((course, window));
    }
    known.sort((a, b) => a.$2.starts.compareTo(b.$2.starts));
    final remaining = known.where((entry) => now.isBefore(entry.$2.ends));
    final focus = remaining.firstOrNull;
    final matches = checkins.isEmpty
        ? const <TodayCourse, CheckInCourse>{}
        : matchTodayCheckIns(
            day: day,
            courses: known.map((entry) => (entry.$1, entry.$2.starts)),
            checkins: checkins,
          );
    return TodayCoursePreview._(
      unknownTime: known.length != data.courses.length,
      focus: focus,
      following: remaining.skip(1).firstOrNull,
      visibleCheckIns: {
        for (final entry in matches.entries)
          if (expanded || entry.key == focus?.$1) entry.key: entry.value,
      },
    );
  }

  final bool unknownTime;
  final (TodayCourse, TodayCourseWindow)? focus, following;
  final Map<TodayCourse, CheckInCourse> visibleCheckIns;
  Set<String> get fusedIds => {
    for (final item in visibleCheckIns.values) item.id,
  };
}

class TodayCourseFocus extends StatelessWidget {
  const TodayCourseFocus({
    super.key,
    required this.data,
    required this.now,
    this.onOpen,
    this.stale = false,
    this.showUpcoming = true,
    this.preview,
    this.onOpenCheckIn,
  });
  final TodayResponse data;
  final DateTime now;
  final VoidCallback? onOpen;
  final bool stale;
  final bool showUpcoming;
  final TodayCoursePreview? preview;
  final VoidCallback? onOpenCheckIn;

  static String _clock(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final dated = todayDate(data.date);
    if (dated == null || DateTime.utc(now.year, now.month, now.day) != dated) {
      return TodayActionRow(
        title: '请确认今天的课表',
        subtitle: '当前数据日期：${data.date}，刷新后再确认安排。',
        status: '课表日期待更新',
        onTap: onOpen,
      );
    }
    final view = preview ?? TodayCoursePreview(data, now);
    final focus = view.focus;
    if (focus == null) {
      final unknown = view.unknownTime;
      return TodayActionRow(
        title: unknown ? '部分课程时间待确认' : '今天的课程已结束',
        subtitle: unknown ? '请查看下方课程或完整课表，不据此判断空闲。' : '可以安排自己的学习与休息。',
        status: stale ? '上次课表 · 请刷新确认' : '接下来',
        onTap: onOpen,
      );
    }
    final (course, window) = focus;
    final running = !now.isBefore(window.starts);
    final following = running && showUpcoming && !stale ? view.following : null;
    final until = (running ? window.ends : window.starts).difference(now);
    // The chosen event is strictly in the future, even in its last microsecond.
    final minutes =
        1 + (until.inMicroseconds - 1) ~/ Duration.microsecondsPerMinute;
    final matchedCheckIn = view.visibleCheckIns[course];
    final accent = running
        ? AppleDesign.statusSuccess.resolveFrom(context)
        : CupertinoTheme.of(context).primaryColor;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final remaining = minutes < 60
        ? '$minutes 分钟'
        : minutes % 60 == 0
        ? '${minutes ~/ 60} 小时'
        : '${minutes ~/ 60} 小时 ${minutes % 60} 分钟';
    final statusText =
        '${stale ? '上次课表 · ' : ''}${running ? '正在上课 · 约 $remaining后结束' : '下一节课 · $remaining后开始'}';

    final timeBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _clock(window.starts),
          style: GinkgoTypography.headline.copyWith(
            fontWeight: FontWeight.w700,
            color: running ? accent : labelColor,
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        ),
        const SizedBox(height: GinkgoSpacing.xs),
        Text(
          _clock(window.ends),
          style: GinkgoTypography.caption.copyWith(
            color: secondary,
            fontFeatures: GinkgoTypography.tabularDigits,
          ),
        ),
      ],
    );

    final largeText = MediaQuery.textScalerOf(context).scale(17) > 24;
    final detailsBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: GinkgoSpacing.sm,
          runSpacing: GinkgoSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              statusText,
              style: GinkgoTypography.footnote.copyWith(
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
            if (matchedCheckIn != null)
              TodayCheckInBadge(
                course: matchedCheckIn,
                onTap: onOpenCheckIn,
                focused: true,
              ),
          ],
        ),
        const SizedBox(height: GinkgoSpacing.sm),
        Text(
          course.name,
          maxLines: largeText ? null : 2,
          overflow: largeText ? TextOverflow.clip : TextOverflow.ellipsis,
          style: GinkgoTypography.headline.copyWith(
            fontSize: GinkgoTypography.focusTitleSize,
            fontWeight: FontWeight.w600,
            color: labelColor,
            height: 1.25,
          ),
        ),
        const SizedBox(height: GinkgoSpacing.small),
        Row(
          children: [
            Icon(
              CupertinoIcons.location_solid,
              size: GinkgoIconTokens.glyphXs,
              color: secondary,
            ),
            const SizedBox(width: GinkgoSpacing.xs),
            Expanded(
              child: Text(
                todayCoursePlaceLabel(course.place),
                maxLines: largeText ? null : 2,
                overflow: largeText ? TextOverflow.clip : TextOverflow.ellipsis,
                style: GinkgoTypography.footnote.copyWith(color: secondary),
              ),
            ),
          ],
        ),
      ],
    );

    final upcoming = following == null
        ? null
        : _UpcomingCourse(
            course: following.$1,
            start: _clock(following.$2.starts),
            overlaps: following.$2.starts.isBefore(window.ends),
          );

    final desktop = GinkgoLayout.isDesktopPlatform(context);
    final cardBody = desktop
        ? TodayDesktopCourse(
            title: course.name,
            status: statusText,
            time: '${_clock(window.starts)} – ${_clock(window.ends)}',
            place: todayCoursePlaceLabel(course.place),
            interactive: onOpen != null,
            progress: running && !stale
                ? now.difference(window.starts).inMicroseconds /
                      window.ends.difference(window.starts).inMicroseconds
                : null,
            badge: matchedCheckIn == null
                ? null
                : TodayCheckInBadge(
                    course: matchedCheckIn,
                    onTap: onOpenCheckIn,
                    focused: true,
                  ),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.4;
              return Padding(
                padding: GinkgoSpacing.edgeInsetsFocusRow,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!stacked) ...[
                        SizedBox(
                          width: GinkgoSurfaceTokens.timelineWidth,
                          child: timeBlock,
                        ),
                        const SizedBox(width: GinkgoSpacing.sm),
                      ],
                      Container(
                        width: GinkgoSurfaceTokens.accentStripeWidth,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(
                            GinkgoSurfaceTokens.accentStripeRadius,
                          ),
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.md),
                      Expanded(
                        child: stacked
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_clock(window.starts)}–${_clock(window.ends)}',
                                    style: GinkgoTypography.footnote.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: running ? accent : secondary,
                                      fontFeatures:
                                          GinkgoTypography.tabularDigits,
                                    ),
                                  ),
                                  const SizedBox(height: GinkgoSpacing.small),
                                  detailsBlock,
                                ],
                              )
                            : detailsBlock,
                      ),
                      if (onOpen != null) ...[
                        const SizedBox(width: GinkgoSpacing.sm),
                        const Center(
                          child: ExcludeSemantics(
                            child: CupertinoListTileChevron(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );

    final content = upcoming == null
        ? cardBody
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cardBody,
              if (desktop) const SizedBox(height: GinkgoSpacing.md),
              upcoming,
            ],
          );
    final action = Semantics(
      key: const Key('today-course-focus'),
      container: true,
      button: onOpen != null,
      enabled: onOpen == null ? null : true,
      hint: onOpen == null ? null : '打开完整课表',
      child: onOpen == null
          ? content
          : PressFeedback(
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: GinkgoButtonTokens.minTarget,
                onPressed: onOpen,
                child: content,
              ),
            ),
    );
    // Keep the interactive badge independently discoverable by screen readers.
    return matchedCheckIn != null &&
            matchedCheckIn.status != CheckInStatus.signed
        ? action
        : MergeSemantics(child: action);
  }
}

class _UpcomingCourse extends StatelessWidget {
  const _UpcomingCourse({
    required this.course,
    required this.start,
    required this.overlaps,
  });
  final TodayCourse course;
  final String start;
  final bool overlaps;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(17) > 24;
    final label = overlaps ? '时间重叠' : '下节';
    final place = todayCoursePlaceLabel(course.place);
    return Padding(
      padding: const EdgeInsets.only(
        left: GinkgoSpacing.pageInset,
        right: GinkgoSpacing.pageInset,
        bottom: GinkgoSpacing.sm,
      ),
      child: Text(
        '$label $start · $place · ${course.name}',
        maxLines: largeText ? null : 2,
        overflow: largeText ? TextOverflow.clip : TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: GinkgoTypography.footnote.copyWith(
          color: overlaps
              ? AppleDesign.statusPending.resolveFrom(context)
              : CupertinoColors.secondaryLabel.resolveFrom(context),
          fontFeatures: GinkgoTypography.tabularDigits,
        ),
      ),
    );
  }
}
