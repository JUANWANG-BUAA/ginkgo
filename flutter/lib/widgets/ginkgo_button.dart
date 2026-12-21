import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_activity.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

export 'package:ginkgo_mirror/design/tokens/buttons.dart'
    show GinkgoButtonVariant;

/// High-craft token-driven action button and selectable filter chip.
///
/// Replaces flat color blocks with calibrated specular depth, hairline borders,
/// desktop hover & focus rings, tactile spring press compression, busy morph,
/// crisp disabled contrast, and guaranteed 48dp hit targets.
class GinkgoActionButton extends StatefulWidget {
  const GinkgoActionButton({
    super.key,
    this.buttonKey,
    this.busyKey,
    this.busyLabel,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GinkgoButtonVariant.tinted,
    this.tint,
    this.selected = false,
    this.compact = true,
    this.pill = false,
    this.expanded = false,
    this.busy = false,
    this.busySize = GinkgoButtonRecipes.spinnerSize,
    this.iconAfterLabel = false,
    this.pressedScale = GinkgoButtonRecipes.pressedScaleDefault,
  });

  /// Optional key attached to the inner [CupertinoButton] for legacy selectors.
  final Key? buttonKey;
  final Key? busyKey;
  final String? busyLabel;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GinkgoButtonVariant variant;
  final Color? tint;
  final bool selected;
  final bool compact;
  final bool pill;
  final bool expanded;
  final bool busy;
  final double busySize;
  final bool iconAfterLabel;
  final double pressedScale;

  @override
  State<GinkgoActionButton> createState() => _GinkgoActionButtonState();
}

class _GinkgoActionButtonState extends State<GinkgoActionButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  int? _pointer;
  Offset? _origin;

  bool get _interactive => widget.onPressed != null && !widget.busy;

  void _releasePointer() {
    _pointer = null;
    _origin = null;
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  void didUpdateWidget(GinkgoActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_interactive) {
      _pressed = false;
      _pointer = null;
      _origin = null;
      if (widget.onPressed == null) {
        _hovered = false;
        _focused = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = GinkgoMotion.isReducedMotion(context);
    final radius = widget.pill
        ? GinkgoButtonTokens.chipRadius
        : GinkgoButtonTokens.actionRadius;
    final spec = GinkgoButtonRecipes.resolve(
      context,
      variant: widget.variant,
      radius: radius,
      enabled: _interactive,
      hovered: _hovered && _interactive,
      pressed: _pressed && _interactive,
      focused: _focused && _interactive,
      selected: widget.selected,
      tint: widget.tint,
    );

    final padding = widget.variant == GinkgoButtonVariant.ghost
        ? (widget.compact
              ? GinkgoButtonRecipes.paddingGhostCompact
              : GinkgoButtonRecipes.paddingGhostStandard)
        : widget.pill
        ? GinkgoButtonRecipes.paddingPill
        : widget.compact
        ? GinkgoButtonRecipes.paddingCompact
        : GinkgoButtonRecipes.paddingStandard;

    final minVisualHeight = widget.compact
        ? GinkgoButtonRecipes.compactHeight
        : GinkgoButtonRecipes.standardHeight;

    final glyphSize = widget.compact
        ? GinkgoButtonRecipes.glyphCompact
        : GinkgoButtonRecipes.glyphStandard;

    final textStyle =
        (widget.compact ? GinkgoTypography.footnote : GinkgoTypography.callout)
            .copyWith(fontWeight: FontWeight.w600, color: spec.foreground);

    final leaf = GinkgoActivity(size: widget.busySize);
    final coloredLeaf = widget.variant == GinkgoButtonVariant.primary
        ? ColorFiltered(
            colorFilter: ColorFilter.mode(spec.foreground, BlendMode.srcIn),
            child: leaf,
          )
        : leaf;
    final busyIndicator =
        widget.busyKey != null || widget.busyLabel != null
        ? Semantics(
            key: widget.busyKey,
            liveRegion: widget.busyLabel != null,
            label: widget.busyLabel,
            child: coloredLeaf,
          )
        : coloredLeaf;

    final labelRow = Row(
      key: const ValueKey('button-label'),
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null && !widget.iconAfterLabel) ...[
          Icon(widget.icon, size: glyphSize, color: spec.foreground),
          const SizedBox(width: GinkgoSpacing.small),
        ],
        Flexible(
          child: AnimatedDefaultTextStyle(
            duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
            curve: GinkgoMotion.decelerate,
            style: textStyle,
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (widget.icon != null && widget.iconAfterLabel) ...[
          const SizedBox(width: GinkgoSpacing.small),
          Icon(widget.icon, size: glyphSize, color: spec.foreground),
        ],
      ],
    );

    final innerContent = GinkgoStateSwitcher(
      duration: GinkgoMotion.micro,
      style: GinkgoSwitchStyle.scaleFade,
      alignment: Alignment.center,
      child: widget.busy
          ? Center(
              key: const ValueKey('button-busy'),
              widthFactor: widget.expanded ? null : 1,
              child: busyIndicator,
            )
          : labelRow,
    );

    final visualPlate = ClipRSuperellipse(
      borderRadius: BorderRadius.circular(radius),
      child: AnimatedContainer(
        duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
        curve: GinkgoMotion.decelerate,
        constraints: BoxConstraints(
          minHeight: minVisualHeight,
          minWidth: widget.expanded ? double.infinity : 0,
        ),
        decoration: spec.decoration,
        padding: padding,
        alignment: widget.expanded ? Alignment.center : null,
        child: innerContent,
      ),
    );

    final withFocusRing = AnimatedContainer(
      duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
      curve: GinkgoMotion.decelerate,
      decoration: spec.focusRingColor == null
          ? const BoxDecoration()
          : BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: spec.focusRingColor!,
                  spreadRadius: GinkgoButtonRecipes.focusRingSpread,
                ),
              ],
            ),
      child: visualPlate,
    );

    final scaleDuration = reduced
        ? Duration.zero
        : _pressed
        ? GinkgoMotion.micro
        : GinkgoMotion.smooth;

    final button = Semantics(
      selected: widget.pill || widget.selected ? widget.selected : null,
      child: Listener(
        onPointerDown: (event) {
          if (!_interactive || reduced || _pointer != null) return;
          _pointer = event.pointer;
          _origin = event.position;
          setState(() => _pressed = true);
        },
        onPointerMove: (event) {
          if (event.pointer == _pointer &&
              _origin != null &&
              (event.position - _origin!).distance > GinkgoSpacing.sm) {
            _releasePointer();
          }
        },
        onPointerUp: (event) {
          if (event.pointer == _pointer) _releasePointer();
        },
        onPointerCancel: (event) {
          if (event.pointer == _pointer) _releasePointer();
        },
        child: AnimatedScale(
          scale: _pressed && !reduced && _interactive
              ? widget.pressedScale
              : 1.0,
          duration: scaleDuration,
          curve: _pressed ? GinkgoMotion.decelerate : GinkgoMotion.pressReturn,
          child: MouseRegion(
            cursor: _interactive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) {
              if (_interactive && !_hovered) setState(() => _hovered = true);
            },
            onExit: (_) {
              if (_hovered) setState(() => _hovered = false);
            },
            child: CupertinoButton(
              key: widget.buttonKey,
              padding: EdgeInsets.zero,
              pressedOpacity: 1.0,
              minimumSize: GinkgoButtonTokens.minTarget,
              onFocusChange: (focused) {
                if (_focused != focused) setState(() => _focused = focused);
              },
              onPressed: _interactive ? widget.onPressed : null,
              child: withFocusRing,
            ),
          ),
        ),
      ),
    );

    return widget.expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
