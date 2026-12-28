import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/tokens.dart';

/// Animate the decoration only. The wrapped control continues to own taps,
/// tab traversal and the semantics tree.
class DesktopFeedback extends StatefulWidget {
  const DesktopFeedback({
    super.key,
    required this.child,
    required this.builder,
    this.duration = GinkgoMotion.standard,
  });

  final Widget child;
  final Widget Function(BuildContext, double, Widget) builder;
  final Duration duration;

  @override
  State<DesktopFeedback> createState() => _DesktopFeedbackState();
}

class _DesktopFeedbackState extends State<DesktopFeedback> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: Focus(
      canRequestFocus: false,
      includeSemantics: false,
      onFocusChange: (value) => setState(() => _focus = value),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _hover || _focus ? 1 : 0),
        curve: GinkgoMotion.glide,
        duration: GinkgoMotion.resolve(context, widget.duration),
        child: widget.child,
        builder: (context, t, child) => widget.builder(context, t, child!),
      ),
    ),
  );
}

/// The selected list row remains identifiable when the pointer moves into
/// its detail pane. Keep one child tree while the highlight comes and goes.
class DesktopMasterSelection extends StatelessWidget {
  const DesktopMasterSelection({
    super.key,
    required this.selected,
    required this.child,
  });
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoTheme.of(context).primaryColor;
    return Semantics(
      selected: selected,
      child: AnimatedContainer(
        duration: GinkgoMotion.resolve(context, GinkgoMotion.quick),
        curve: GinkgoMotion.glide,
        foregroundDecoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              width: GinkgoLayout.desktopSidebarIndicatorWidth,
              color: accent.withValues(alpha: selected ? 1 : 0),
            ),
          ),
        ),
        color: accent.withValues(alpha: selected ? .105 : 0),
        child: child,
      ),
    );
  }
}
