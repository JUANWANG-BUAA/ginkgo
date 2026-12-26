import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

export 'package:ginkgo_mirror/widgets/visual_section.dart'
    show TodaySectionHeader, TodayVisualDivider, TodayVisualSection;

/// Course fields the school left out stay readable: a missing place never
/// renders as an empty line, and the focus card and the course list always
/// agree on the wording.
String todayCoursePlaceLabel(String? place) {
  final text = place?.trim() ?? '';
  return text.isEmpty ? '地点未提供' : text;
}

class TodayCheckInBadge extends StatelessWidget {
  const TodayCheckInBadge({
    super.key,
    required this.course,
    this.onTap,
    this.focused = false,
  });

  final bool focused;
  final CheckInCourse course;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (label, icon, color) = switch (course.status) {
      CheckInStatus.signed => (
        '已签到',
        CupertinoIcons.checkmark_circle_fill,
        AppleDesign.statusSuccess.resolveFrom(context),
      ),
      CheckInStatus.notSigned => (
        focused ? '未签到 · 去签到' : '未签到',
        CupertinoIcons.qrcode,
        AppleDesign.statusPending.resolveFrom(context),
      ),
      CheckInStatus.unknown => (
        focused ? '签到待确认' : '待确认',
        CupertinoIcons.question_circle_fill,
        AppleDesign.statusUncertain.resolveFrom(context),
      ),
    };
    final badge = GinkgoBadge(
      label: label,
      icon: icon,
      color: color,
      compact: true,
    );
    final key = Key('today-checkin-${course.id}');
    if (onTap == null || course.status == CheckInStatus.signed) {
      return KeyedSubtree(key: key, child: badge);
    }
    return Semantics(
      key: key,
      container: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: onTap,
        child: badge,
      ),
    );
  }
}
