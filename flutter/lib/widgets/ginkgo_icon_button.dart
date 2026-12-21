import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;

import 'package:ginkgo_mirror/design/apple_design.dart';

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

class _GinkgoIconButtonState extends State<GinkgoIconButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  int? _pointer;
  Offset? _origin;

  bool get _enabled => widget.onPressed != null;

  void _release() {
    _pointer = null;
    _origin = null;
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  void didUpdateWidget(GinkgoIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _pressed = false;
      _hovered = false;
      _focused = false;
      _pointer = null;
      _origin = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = GinkgoMotion.isReducedMotion(context);
    final spec = GinkgoButtonRecipes.resolveIconButton(
      context,
      variant: widget.variant,
      circular: widget.circular,
      enabled: _enabled,
      hovered: _hovered && _enabled,
      pressed: _pressed && _enabled,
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

    final control = Listener(
      onPointerDown: (event) {
        if (!_enabled || reduced || _pointer != null) return;
        _pointer = event.pointer;
        _origin = event.position;
        setState(() => _pressed = true);
      },
      onPointerMove: (event) {
        if (event.pointer == _pointer &&
            _origin != null &&
            (event.position - _origin!).distance > GinkgoSpacing.sm) {
          _release();
        }
      },
      onPointerUp: (event) {
        if (event.pointer == _pointer) _release();
      },
      onPointerCancel: (event) {
        if (event.pointer == _pointer) _release();
      },
      child: AnimatedScale(
        scale: _pressed && !reduced && _enabled
            ? GinkgoButtonRecipes.pressedScaleIcon
            : 1.0,
        duration: reduced
            ? Duration.zero
            : _pressed
            ? GinkgoMotion.micro
            : GinkgoMotion.smooth,
        curve: _pressed ? GinkgoMotion.decelerate : GinkgoMotion.pressReturn,
        child: MouseRegion(
          cursor: _enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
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
