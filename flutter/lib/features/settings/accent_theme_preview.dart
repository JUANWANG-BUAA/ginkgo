import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';

/// Device-level palette selection. Preview content is synthetic, never a course
/// query or a school action. No animation is needed to communicate selection.
class AccentThemePicker extends StatelessWidget {
  const AccentThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferencesScope.of(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              '当前强调色：${preferences.accent.label}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: GinkgoSpacing.md),
          AccentCoursePreview(accent: preferences.accent),
          const SizedBox(height: GinkgoSpacing.base),
          LayoutBuilder(
            builder: (context, constraints) {
              final singleColumn =
                  constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 22;
              final width = singleColumn
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: GinkgoSpacing.sm,
                runSpacing: GinkgoSpacing.sm,
                children: [
                  for (final accent in AppAccent.values)
                    SizedBox(
                      width: width,
                      child: _AccentChoice(
                        accent: accent,
                        selected: preferences.accent == accent,
                        onPressed: () => preferences.update(accent: accent),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AccentChoice extends StatelessWidget {
  const _AccentChoice({
    required this.accent,
    required this.selected,
    required this.onPressed,
  });

  final AppAccent accent;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = CupertinoDynamicColor.resolve(accent.color, context);
    return Semantics(
      key: ValueKey('accent-${accent.name}'),
      label: accent.label,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(GinkgoRadii.panel),
          border: Border.all(
            color: selected
                ? color
                : CupertinoColors.separator.resolveFrom(context),
            width: selected ? 2 : 1,
          ),
        ),
        child: CupertinoButton(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.all(GinkgoSpacing.md),
          pressedOpacity: MediaQuery.disableAnimationsOf(context) ? 1 : 0.6,
          onPressed: onPressed,
          child: Row(
            children: [
              Container(
                width: GinkgoSpacing.xl,
                height: GinkgoSpacing.xl,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: GinkgoSpacing.md),
              Expanded(
                child: Text(
                  accent.label,
                  style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              const SizedBox(width: GinkgoSpacing.sm),
              Icon(
                selected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 22,
                color: selected
                    ? color
                    : CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccentCoursePreview extends StatefulWidget {
  const AccentCoursePreview({super.key, required this.accent});
  final AppAccent accent;

  @override
  State<AccentCoursePreview> createState() => _AccentCoursePreviewState();
}

class _AccentCoursePreviewState extends State<AccentCoursePreview> {
  bool _tried = false;

  @override
  Widget build(BuildContext context) {
    final color = CupertinoDynamicColor.resolve(widget.accent.color, context);
    return Container(
      key: const ValueKey('accent-course-preview'),
      padding: GinkgoSpacing.edgeInsetsCard,
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(GinkgoRadii.panel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '课程卡片 · 示例',
            style: GinkgoTypography.subheadline.copyWith(color: color),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          const Text('高等数学', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: GinkgoSpacing.xs),
          const Text('08:00–09:35 · 教学楼 A101'),
          const SizedBox(height: GinkgoSpacing.md),
          CupertinoButton(
            key: const ValueKey('accent-preview-button'),
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.all(GinkgoSpacing.md),
            borderRadius: BorderRadius.circular(GinkgoRadii.compact),
            pressedOpacity: MediaQuery.disableAnimationsOf(context) ? 1 : 0.6,
            onPressed: () => setState(() => _tried = !_tried),
            child: Text('试试按钮效果', style: TextStyle(color: color)),
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              _tried ? '刚刚好，今天也从容出发。' : '仅预览样式，不会添加课程或提醒。',
              style: GinkgoTypography.footnote.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
