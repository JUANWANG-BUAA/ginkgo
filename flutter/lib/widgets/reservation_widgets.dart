import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/widgets/ginkgo_button.dart';

/// The shared reservation action control built on [GinkgoActionButton]:
/// specular primary gradient or layered tonal fill, 48dp minimum hit target,
/// hover/focus states, busy leaf morph, and tactile 0.96 press scale.
class ReservationActionButton extends StatelessWidget {
  const ReservationActionButton({
    super.key,
    this.buttonKey,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.tint,
    this.primary = false,
    this.busy = false,
    this.compact = false,
  });

  final Key? buttonKey;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final CupertinoDynamicColor? tint;
  final bool primary;
  final bool busy;
  final bool compact;

  static const double _reservationPressedScale = 0.96;

  @override
  Widget build(BuildContext context) => GinkgoActionButton(
    buttonKey: buttonKey,
    label: label,
    icon: icon,
    onPressed: onPressed,
    tint: tint,
    variant: primary
        ? GinkgoButtonVariant.primary
        : GinkgoButtonVariant.tinted,
    compact: compact,
    busy: busy,
    pressedScale: _reservationPressedScale,
  );
}
