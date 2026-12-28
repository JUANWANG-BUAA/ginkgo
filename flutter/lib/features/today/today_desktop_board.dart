import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/desktop_feedback.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

/// Keep the two agenda groups mounted when large text needs one column.
class TodayDesktopBoard extends StatelessWidget {
  const TodayDesktopBoard({
    super.key,
    required this.statusStrip,
    required this.gradeNoticeBanner,
    required this.courseSection,
    required this.homeworkSection,
    required this.checkInSection,
    required this.examSection,
    required this.tasksSection,
    required this.allQuiet,
    required this.allQuietView,
    this.onOpenFeature,
  });

  final Widget statusStrip;
  final Widget gradeNoticeBanner;
  final Widget courseSection;
  final Widget homeworkSection;
  final Widget checkInSection;
  final Widget examSection;
  final Widget tasksSection;
  final bool allQuiet;
  final Widget allQuietView;
  final ValueChanged<String>? onOpenFeature;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final side = math.max(
        GinkgoLayout.desktopTodaySideColumnWidth,
        (width * .38).roundToDouble(),
      );
      // Leave room for a short title plus the count and open action.
      final body = MediaQuery.textScalerOf(context)
          .scale(GinkgoTypography.desktopBodySize);
      final stacked = width < side * 2 || side < body * 16;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          statusStrip,
          gradeNoticeBanner,
          Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Let the primary column collapse naturally when both sections
              // are empty, so a lone exam or task starts at the leading edge.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: stacked ? width : width - side,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    courseSection,
                    homeworkSection,
                    if (allQuiet)
                      SizedBox(width: double.infinity, child: allQuietView),
                  ],
                ),
              ),
              Expanded(
                flex: stacked ? 0 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    checkInSection,
                    examSection,
                    tasksSection,
                    if (onOpenFeature != null)
                      AppleSection(
                        header: const Text('常用校园服务'),
                        animateSize: false,
                        children: [
                          TodayDesktopShortcuts._(
                            onSelect: onOpenFeature!,
                            campus: true,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// Use the free space beside the date. At larger text sizes or in narrow panes
/// the same actions move under the header and can flow onto a second line.
class TodayDesktopShortcuts extends StatelessWidget {
  const TodayDesktopShortcuts._({
    required this.onSelect,
    this.campus = false,
    this.inline = false,
  });

  final ValueChanged<String> onSelect;
  final bool campus;
  final bool inline;

  static ({Widget? header, Widget? body}) forPage(
    BuildContext context,
    ValueChanged<String>? onSelect,
  ) {
    if (onSelect == null || !GinkgoLayout.isDesktopPlatform(context)) {
      return (header: null, body: null);
    }
    final inline =
        DesktopContentScope.canSplit(context) &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final bar = TodayDesktopShortcuts._(onSelect: onSelect, inline: inline);
    if (inline) return (header: bar, body: null);
    return (
      header: null,
      body: Padding(padding: GinkgoSpacing.edgeInsetsPage, child: bar),
    );
  }

  static const _academic = [
    ('schedule', '完整课表', CupertinoIcons.calendar),
    ('homework', '学校作业', CupertinoIcons.doc_text),
    ('grades', '成绩', CupertinoIcons.chart_bar_alt_fill),
    ('classroom', '空教室', CupertinoIcons.building_2_fill),
  ];
  static const _campus = [
    ('library', '图书馆座位', CupertinoIcons.book),
    ('campus-card', '校园一卡通', CupertinoIcons.creditcard),
    ('notices', '校园通知', CupertinoIcons.news),
    ('shuttle', '校车时刻表', CupertinoIcons.bus),
  ];

  @override
  Widget build(BuildContext context) {
    final links = campus ? _campus : _academic;
    final buttons = [
      for (final (id, label, icon) in links)
        if (campus)
          _CampusLink(
            id: id,
            label: label,
            icon: icon,
            onPressed: () => onSelect(id),
          )
        else
          GinkgoActionButton(
            buttonKey: Key('today-quick-$id'),
            label: label,
            icon: icon,
            tint: CupertinoColors.label,
            expanded: !inline,
            variant: GinkgoButtonVariant.ghost,
            onPressed: () => onSelect(id),
          ),
    ];
    return Semantics(
      key: campus ? null : const Key('today-desktop-quickbar'),
      container: true,
      explicitChildNodes: true,
      child: inline
          ? DecoratedBox(
              decoration: GinkgoSurfaceTokens.cardDecoration(
                context,
                elevated: false,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: buttons),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final font = MediaQuery.textScalerOf(context)
                    .scale(GinkgoTypography.desktopBodySize);
                final minWidth =
                    GinkgoButtonRecipes.paddingGhostCompact.horizontal +
                    GinkgoButtonRecipes.glyphCompact +
                    GinkgoSpacing.small +
                    (campus ? 5 : 4) * font;
                final width = constraints.maxWidth;
                final columns = !campus && width >= 4 * minWidth
                    ? 4
                    : width >= 2 * minWidth
                    ? 2
                    : 1;
                return Wrap(
                  children: [
                    for (final button in buttons)
                      SizedBox(width: width / columns, child: button),
                  ],
                );
              },
            ),
    );
  }
}

class _CampusLink extends StatelessWidget {
  const _CampusLink({
    required this.id,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String id, label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tint = switch (id) {
      'library' => GinkgoColors.resourceBlue,
      'notices' => GinkgoColors.resourcePurple,
      'shuttle' => GinkgoColors.resourceTeal,
      _ => GinkgoColors.accent,
    }.resolveFrom(context);
    return DesktopFeedback(
      builder: (context, t, child) => ColoredBox(
        color: tint.withValues(alpha: .085 * t),
        child: Transform.translate(
          offset: Offset(t * GinkgoSpacing.xs, 0),
          transformHitTests: false,
          child: child,
        ),
      ),
      child: CupertinoButton(
        key: Key('today-service-$id'),
        padding: GinkgoSpacing.edgeInsetsFocusMargin,
        minimumSize: GinkgoButtonTokens.minTarget,
        onPressed: onPressed,
        child: Row(
          children: [
            GinkgoIconTile(
              icon: icon,
              size: GinkgoLayout.desktopIconTileSize,
              color: tint,
              iconSize: GinkgoIconTokens.glyphMd,
            ),
            const SizedBox(width: GinkgoSpacing.sm),
            Flexible(
              child: Text(
                label,
                style: GinkgoTypography.desktopBody.copyWith(
                  fontWeight: FontWeight.w500,
                  color: CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
