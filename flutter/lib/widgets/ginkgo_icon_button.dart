import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/press_feedback.dart';

export 'package:ginkgo_mirror/design/tokens/buttons.dart'
    show GinkgoIconButtonVariant;

/// Compact 36dp visual icon button inside a guaranteed 48dp hit target,
/// featuring desktop hover plate, focus ring, and tactile press spring.
class GinkgoIconButton extends StatefulWidget {
  const GinkgoIconButton({
    super.key,
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.variant = GinkgoIconButtonVariant.ghost,
    this.circular = false,
    this.tint,
    this.iconSize = GinkgoButtonRecipes.iconGlyphSize,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final GinkgoIconButtonVariant variant;
  final bool circular;
  final Color? tint;
  final double iconSize;

  @override
  State<GinkgoIconButton> createState() => _GinkgoIconButtonState();
}

class _GinkgoIconButtonState extends State<GinkgoIconButton>
    with PressMotion<GinkgoIconButton> {
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  @override
  bool get pressEnabled => _enabled;

  @override
  void didUpdateWidget(GinkgoIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _hovered = false;
      _focused = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = GinkgoButtonRecipes.resolveIconButton(
      context,
      variant: widget.variant,
      circular: widget.circular,
      enabled: _enabled,
      hovered: _hovered && _enabled,
      pressed: isPressed && _enabled,
      focused: _focused && _enabled,
      tint: widget.tint,
    );

    final plate = AnimatedContainer(
      duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
      curve: GinkgoMotion.decelerate,
      width: GinkgoButtonRecipes.iconPlateSize,
      height: GinkgoButtonRecipes.iconPlateSize,
      decoration: spec.decoration,
      alignment: Alignment.center,
      child: Icon(widget.icon, size: widget.iconSize, color: spec.foreground),
    );

    final control = pressSurface(
      scale: GinkgoButtonRecipes.pressedScaleIcon,
      child: MouseRegion(
        cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) {
          if (_enabled && !_hovered) setState(() => _hovered = true);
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
          onPressed: widget.onPressed,
          child: plate,
        ),
      ),
    );

    return Semantics(
      container: true,
      label: widget.label,
      button: true,
      enabled: _enabled,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: Tooltip(message: widget.label, child: control),
    );
  }
}
