import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';

/// Two-column desktop Bento dashboard for [TodayPage].
class TodayDesktopBoard extends StatelessWidget {
  const TodayDesktopBoard({
    super.key,
    required this.dateContext,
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

  final Widget dateContext;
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

  static const _quickTargets = [
    (id: 'schedule', label: '完整课表', icon: CupertinoIcons.calendar, color: GinkgoColors.accent),
    (id: 'homework', label: '学校作业', icon: CupertinoIcons.doc_text, color: GinkgoColors.resourcePurple),
    (id: 'grades', label: '成绩', icon: CupertinoIcons.chart_bar_alt_fill, color: GinkgoColors.resourceBlue),
    (id: 'classroom', label: '空教室', icon: CupertinoIcons.building_2_fill, color: GinkgoColors.resourceTeal),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      dateContext,
      statusStrip,
      gradeNoticeBanner,
      if (onOpenFeature != null) _QuickLaunchBar(onSelect: onOpenFeature!),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                courseSection,
                homeworkSection,
                if (allQuiet) allQuietView,
              ],
            ),
          ),
          SizedBox(
            width: GinkgoLayout.desktopTodaySideColumnWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                checkInSection,
                examSection,
                tasksSection,
                if (onOpenFeature != null)
                  _DesktopServicesCard(onOpenFeature: onOpenFeature!),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

class _QuickLaunchBar extends StatelessWidget {
  const _QuickLaunchBar({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('today-desktop-quickbar'),
    padding: GinkgoSpacing.edgeInsetsDesktopBento,
    child: Row(
      children: [
        for (var i = 0; i < TodayDesktopBoard._quickTargets.length; i++) ...[
          if (i > 0) const SizedBox(width: GinkgoSpacing.sm),
          Expanded(
            child: _QuickLaunchButton(
              id: TodayDesktopBoard._quickTargets[i].id,
              label: TodayDesktopBoard._quickTargets[i].label,
              icon: TodayDesktopBoard._quickTargets[i].icon,
              color: TodayDesktopBoard._quickTargets[i].color,
              onPressed: () =>
                  onSelect(TodayDesktopBoard._quickTargets[i].id),
            ),
          ),
        ],
      ],
    ),
  );
}

class _QuickLaunchButton extends StatefulWidget {
  const _QuickLaunchButton({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  State<_QuickLaunchButton> createState() => _QuickLaunchButtonState();
}

class _QuickLaunchButtonState extends State<_QuickLaunchButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tint = CupertinoDynamicColor.resolve(widget.color, context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CupertinoButton(
        key: Key('today-quick-${widget.id}'),
        padding: EdgeInsets.zero,
        onPressed: widget.onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _hovered
                ? CupertinoColors.tertiarySystemFill.resolveFrom(context)
                : GinkgoColors.secondaryGroupedBackground.resolveFrom(context),
            borderRadius: BorderRadius.circular(GinkgoLayout.panelRadius(context)),
            border: Border.all(
              color: GinkgoSurfaceTokens.borderColor(context),
              width: GinkgoSurfaceTokens.borderWidth,
            ),
          ),
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsDesktopListTile,
            child: Row(
              children: [
                GinkgoIconTile(
                  icon: widget.icon,
                  size: GinkgoLayout.desktopIconTileSize,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: tint,
                ),
                const SizedBox(width: GinkgoSpacing.sm),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GinkgoTypography.desktopBody.copyWith(
                      fontWeight: FontWeight.w500,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: GinkgoIconTokens.glyphSm,
                  color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopServicesCard extends StatelessWidget {
  const _DesktopServicesCard({required this.onOpenFeature});

  final ValueChanged<String> onOpenFeature;

  static const _services = [
    (id: 'library', title: '图书馆座位', icon: CupertinoIcons.book, color: GinkgoColors.resourceBlue),
    (id: 'campus-card', title: '校园一卡通', icon: CupertinoIcons.creditcard, color: GinkgoColors.accent),
    (id: 'notices', title: '校园通知', icon: CupertinoIcons.news_solid, color: GinkgoColors.resourcePurple),
    (id: 'shuttle', title: '校车时刻表', icon: CupertinoIcons.bus, color: GinkgoColors.resourceTeal),
  ];

  @override
  Widget build(BuildContext context) => AppleSection(
    header: const Text('常用校园服务'),
    children: [
      for (final item in _services)
        AppleListTile(
          key: Key('today-service-${item.id}'),
          leading: GinkgoIconTile(
            icon: item.icon,
            size: GinkgoIconTokens.md,
            iconSize: GinkgoIconTokens.glyphMd,
            color: item.color,
          ),
          title: Text(item.title),
          trailing: const CupertinoListTileChevron(),
          onTap: () => onOpenFeature(item.id),
        ),
    ],
  );
}
