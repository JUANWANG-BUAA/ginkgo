import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_surfaces.dart';
import 'package:ginkgo_mirror/widgets/desktop_picker_dialog.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_modal_sheet.dart';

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
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
        onPressed: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
          ),
          child: SizedBox(width: GinkgoSpacing.touchTarget,
            height: 48,
            child: Center(
              child: IconTheme.merge(
                data: const IconThemeData(size: 20),
                child: child,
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
              : CupertinoColors.inactiveGray,
        ),
      ),
      trailing: Icon(
        CupertinoIcons.chevron_up_chevron_down,
        size: 16,
        color: enabled
            ? CupertinoTheme.of(context).primaryColor
            : CupertinoColors.inactiveGray,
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
    final activeHover = _hovered && widget.onPressed != null;
    return MouseRegion(
      cursor: widget.onPressed != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CupertinoButton(
        padding: const EdgeInsets.all(GinkgoSpacing.sm),
        minimumSize: const Size(48, 48),
        onPressed: widget.onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: activeHover
                ? CupertinoColors.tertiarySystemFill.resolveFrom(context)
                : CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
                    context,
                  ),
            borderRadius: BorderRadius.circular(GinkgoRadii.button),
            border: Border.all(
              color: CupertinoColors.separator
                  .resolveFrom(context)
                  .withValues(alpha: activeHover ? 0.55 : 0.35),
              width: 0.5,
            ),
          ),
          child: SizedBox(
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
