import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_surfaces.dart';
import 'package:ginkgo_mirror/widgets/desktop_picker_dialog.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

/// Presents a discrete choice with the system action sheet.
///
/// The sheet owns scrolling and dismissal. Ordered, long choices opt into
/// [chooseWheel] at the call site based on their meaning, never item count.
Future<T?> choose<T>(
  BuildContext context,
  String title,
  List<T> values,
  String Function(T) label, {
  T? selected,
}) {
  if (values.isEmpty) return Future<T?>.value();
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showDesktopPickerDialog<T>(
      context,
      title: title,
      values: values,
      label: label,
      selected: selected,
    );
  }
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: Text(title),
      actions: [
        for (final value in values)
          CupertinoActionSheetAction(
            isDefaultAction: value == selected,
            onPressed: () => Navigator.pop(sheetContext, value),
            child: Text(label(value)),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(sheetContext),
        child: const Text('取消'),
      ),
    ),
  );
}

/// Presents a long ordered list with the system picker wheel.
///
/// A semester week list or a result page list does not fit an action sheet;
/// the wheel is the native control for a long ordered choice.
Future<T?> chooseWheel<T>(
  BuildContext context,
  String title,
  List<T> values,
  String Function(T) label, {
  T? selected,
}) {
  if (values.isEmpty) return Future<T?>.value();
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showDesktopPickerDialog<T>(
      context,
      title: title,
      values: values,
      label: label,
      selected: selected,
    );
  }
  final found = selected == null ? -1 : values.indexOf(selected);
  var index = found < 0 ? 0 : found;
  return showGinkgoModalSheet<T>(
    context: context,
    builder: (sheetContext) {
      final textScale = MediaQuery.textScalerOf(sheetContext).scale(1);
      final itemExtent = (44 * textScale.clamp(1.0, 1.8))
          .clamp(44.0, 80.0)
          .toDouble();
      return Container(
        height: (MediaQuery.sizeOf(sheetContext).height * 0.55)
            .clamp(300.0, 440.0)
            .toDouble(),
        color: CupertinoColors.systemBackground.resolveFrom(sheetContext),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              if (MediaQuery.textScalerOf(sheetContext).scale(1) > 1.4) ...[
                Padding(
                  padding: GinkgoSpacing.edgeInsetsPickerTitle,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: GinkgoTypography.headline.fontSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Row(
                  children: [
                    CupertinoButton(
                      padding: GinkgoSpacing.edgeInsetsPickerCompactAction,
                      minimumSize: const Size(48, 48),
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('取消'),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: GinkgoSpacing.edgeInsetsPickerCompactAction,
                      minimumSize: const Size(48, 48),
                      onPressed: () =>
                          Navigator.pop(sheetContext, values[index]),
                      child: const Text('确定'),
                    ),
                  ],
                ),
              ] else
                Row(
                  children: [
                    CupertinoButton(
                      padding: GinkgoSpacing.edgeInsetsPickerAction,
                      minimumSize: const Size(48, 48),
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('取消'),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: GinkgoTypography.headline.fontSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: GinkgoSpacing.edgeInsetsPickerAction,
                      minimumSize: const Size(48, 48),
                      onPressed: () =>
                          Navigator.pop(sheetContext, values[index]),
                      child: const Text('确定'),
                    ),
                  ],
                ),
              Expanded(
                child: CupertinoPicker(
                  scrollController: FixedExtentScrollController(
                    initialItem: index,
                  ),
                  itemExtent: itemExtent,
                  useMagnifier: true,
                  magnification: 1.1,
                  onSelectedItemChanged: (value) => index = value,
                  children: [
                    for (final value in values)
                      Center(child: Text(label(value))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class AppleToolbarButton extends StatelessWidget {
  const AppleToolbarButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.label,
    this.busy = false,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String label;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    if (AppleDesign.desktop(context)) {
      return Semantics(
        container: true,
        label: label,
        value: busy ? '正在更新' : null,
        button: true,
        enabled: onPressed != null,
        onTap: onPressed,
        excludeSemantics: true,
        child: Tooltip(
          message: label,
          child: _DesktopToolbarHoverButton(
            onPressed: onPressed,
            child: child,
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      label: label,
      value: busy ? '正在更新' : null,
      button: true,
      enabled: onPressed != null,
      onTap: onPressed,
      excludeSemantics: true,
      child: PressFeedback(
        enabled: onPressed != null,
        pressedScale: GinkgoButtonRecipes.pressedScaleIcon,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          pressedOpacity: 1.0,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: onPressed,
          child: DecoratedBox(
            decoration: GinkgoButtonRecipes.resolveIconButton(
              context,
              variant: GinkgoIconButtonVariant.tonal,
              circular: true,
              enabled: onPressed != null,
              hovered: false,
              pressed: false,
              focused: false,
            ).decoration,
            child: SizedBox(
              width: GinkgoButtonRecipes.iconPlateSize,
              height: GinkgoButtonRecipes.iconPlateSize,
              child: Center(
                child: IconTheme.merge(
                  data: const IconThemeData(size: GinkgoIconTokens.glyphMd),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ApplePickerTile<T> extends StatelessWidget {
  const ApplePickerTile({
    super.key,
    required this.title,
    required this.value,
    required this.values,
    required this.label,
    required this.onSelected,
    this.enabled = true,
    this.useWheel = false,
  });
  final String title;
  final T value;
  final List<T> values;
  final String Function(T) label;
  final void Function(T) onSelected;
  final bool enabled;
  final bool useWheel;
  @override
  Widget build(BuildContext context) => Builder(
    builder: (anchorContext) => AppleListTile(
      title: Text(title),
      subtitle: Text(
        label(value),
        style: TextStyle(
          color: enabled
              ? CupertinoTheme.of(context).primaryColor
              : CupertinoColors.inactiveGray.resolveFrom(context),
        ),
      ),
      trailing: Icon(
        CupertinoIcons.chevron_up_chevron_down,
        size: GinkgoIconTokens.chevron,
        color: enabled
            ? CupertinoTheme.of(context).primaryColor
            : CupertinoColors.inactiveGray.resolveFrom(context),
      ),
      onTap: !enabled
          ? null
          : () async {
              final selected = useWheel
                  ? await chooseWheel(
                      anchorContext,
                      title,
                      values,
                      label,
                      selected: value,
                    )
                  : await choose(
                      anchorContext,
                      title,
                      values,
                      label,
                      selected: value,
                    );
              if (selected != null && context.mounted) {
                onSelected(selected);
              }
            },
    ),
  );
}

class _DesktopToolbarHoverButton extends StatefulWidget {
  const _DesktopToolbarHoverButton({
    required this.onPressed,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<_DesktopToolbarHoverButton> createState() =>
      _DesktopToolbarHoverButtonState();
}

class _DesktopToolbarHoverButtonState
    extends State<_DesktopToolbarHoverButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final activeHover = _hovered && enabled;
    final spec = GinkgoButtonRecipes.resolveIconButton(
      context,
      variant: GinkgoIconButtonVariant.tonal,
      circular: false,
      enabled: enabled,
      hovered: activeHover,
      pressed: false,
      focused: false,
    );
    return PressFeedback(
      enabled: enabled,
      pressedScale: GinkgoButtonRecipes.pressedScaleIcon,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: CupertinoButton(
          padding: const EdgeInsets.all(GinkgoSpacing.sm),
          pressedOpacity: 1.0,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: widget.onPressed,
          child: AnimatedContainer(
            duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
            curve: GinkgoMotion.decelerate,
            decoration: spec.decoration,
            width: GinkgoLayout.desktopToolbarButtonWidth,
            height: GinkgoLayout.desktopToolbarButtonHeight,
            child: Center(
              child: IconTheme.merge(
                data: const IconThemeData(size: 19),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Accessible segmented control that keeps 48dp touch height on mobile, scales
/// labels down before wrapping, dims visibly when disabled, and falls back to
/// [ApplePickerTile] at large text scales so multi-segment Chinese labels never
/// break across narrow screens.
class GinkgoSegmentedControl<T extends Object> extends StatelessWidget {
  const GinkgoSegmentedControl({
    super.key,
    required this.title,
    required this.groupValue,
    required this.values,
    required this.label,
    required this.onChanged,
    this.enabled = true,
    this.allowPickerFallback = true,
    this.itemKey,
  });

  final String title;
  final T groupValue;
  final List<T> values;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final bool allowPickerFallback;
  final Key Function(T)? itemKey;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14);
    if (allowPickerFallback && textScale > 20) {
      final radius = BorderRadius.circular(GinkgoRadii.group);
      return ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
              context,
            ),
            borderRadius: radius,
          ),
          child: ApplePickerTile<T>(
            title: title,
            value: groupValue,
            values: values,
            label: label,
            enabled: enabled,
            onSelected: onChanged,
          ),
        ),
      );
    }
    final isDesktop = GinkgoLayout.isDesktopPlatform(context);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final control = DecoratedBox(
      decoration: GinkgoButtonRecipes.segmentedTrackDecoration(context),
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<T>(
            backgroundColor: const Color(0x00000000),
            groupValue: groupValue,
            onValueChanged: (value) {
              if (enabled && value != null) onChanged(value);
            },
            children: {
              for (final item in values)
                item: ConstrainedBox(
                  key: itemKey?.call(item),
                  constraints: BoxConstraints(
                    minHeight: isDesktop
                        ? GinkgoLayout.desktopToolbarButtonHeight
                        : GinkgoSpacing.touchTarget,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GinkgoSpacing.xs,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedDefaultTextStyle(
                          duration: GinkgoMotion.resolve(
                            context,
                            GinkgoMotion.micro,
                          ),
                          curve: GinkgoMotion.decelerate,
                          style: GinkgoTypography.footnote.copyWith(
                            fontWeight: item == groupValue
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: item == groupValue
                                ? labelColor
                                : secondaryColor,
                          ),
                          child: Text(
                            label(item),
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            },
          ),
        ),
      ),
    );
    if (enabled) return control;
    return Semantics(
      enabled: false,
      child: IgnorePointer(child: Opacity(opacity: 0.45, child: control)),
    );
  }
}
