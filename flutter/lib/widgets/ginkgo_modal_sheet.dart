import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

/// Shared modal sheet: adapts to a centered constrained dialog with Escape
/// dismissal on desktop platforms, and a bottom sheet with grabber handle and
/// live finger-following swipe-to-dismiss gesture on mobile.
Future<T?> showGinkgoModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool showGrabber = true,
  bool barrierDismissible = true,
  bool enableBodySwipeDismiss = true,
  double? desktopMaxWidth,
}) {
  if (GinkgoLayout.isDesktopPlatform(context)) {
    return showGinkgoDesktopDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => _GinkgoDesktopModalDialog(
        barrierDismissible: barrierDismissible,
        maxWidth: desktopMaxWidth ?? GinkgoLayout.desktopDialogMaxWidth,
        child: builder(dialogContext),
      ),
    );
  }
  return showCupertinoModalPopup<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (sheetContext) => _GinkgoSwipeDismissSheet(
      showGrabber: showGrabber,
      enableBodySwipeDismiss: enableBodySwipeDismiss,
      child: builder(sheetContext),
    ),
  );
}

class _GinkgoDesktopModalDialog extends StatelessWidget {
  const _GinkgoDesktopModalDialog({
    required this.child,
    required this.barrierDismissible,
    required this.maxWidth,
  });

  final Widget child;
  final bool barrierDismissible;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final panelRadius = AppleDesign.panelRadius(context);
    final radius = BorderRadius.circular(panelRadius);
    return CallbackShortcuts(
      bindings: {
        if (barrierDismissible)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).maybePop(),
      },
      child: FocusScope(
        autofocus: true,
        child: Center(
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                maxHeight: screen.height * 0.86,
              ),
              child: DecoratedBox(
                decoration: GinkgoButtonRecipes.desktopModalDecoration(
                  context,
                  radius: panelRadius,
                ),
                child: ClipRRect(
                  borderRadius: radius,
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

class _GinkgoSwipeDismissSheet extends StatefulWidget {
  const _GinkgoSwipeDismissSheet({
    required this.child,
    required this.showGrabber,
    required this.enableBodySwipeDismiss,
  });

  final Widget child;
  final bool showGrabber;
  final bool enableBodySwipeDismiss;

  @override
  State<_GinkgoSwipeDismissSheet> createState() =>
      _GinkgoSwipeDismissSheetState();
}

class _GinkgoSwipeDismissSheetState extends State<_GinkgoSwipeDismissSheet>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0;
  late final AnimationController _snapController =
      AnimationController(vsync: this, duration: GinkgoMotion.snappy)
        ..addListener(() {
          final progress = Curves.easeOutCubic.transform(_snapController.value);
          setState(() => _dragOffset = _snapStart * (1 - progress));
        });
  double _snapStart = 0;

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    final next = (_dragOffset + delta).clamp(0.0, 420.0);
    if (next != _dragOffset) {
      _snapController.stop();
      setState(() => _dragOffset = next);
    }
  }

  Future<void> _onDragEnd(DragEndDetails details) async {
    if (_dragOffset > 96 || (details.primaryVelocity ?? 0) > 480) {
      final route = ModalRoute.of(context);
      if (route?.isCurrent != true) return;
      await Navigator.of(context).maybePop();
      // maybePop also reports handled when PopScope vetoes dismissal.
      if (!mounted || !route!.isCurrent) {
        await HapticFeedback.lightImpact();
        return;
      }
    }
    _snapBack();
  }

  void _snapBack() {
    if (_dragOffset == 0) return;
    _snapStart = _dragOffset;
    _snapController.forward(from: 0);
  }

  Widget _buildGrabber(BuildContext context) {
    final grabber = Semantics(
      label: '向下拖动关闭面板',
      child: Padding(
        padding: const EdgeInsets.only(
          top: GinkgoSpacing.sm,
          bottom: GinkgoSpacing.xs,
        ),
        child: Center(
          child: Container(
            width: GinkgoSpacing.xxl,
            height: GinkgoSpacing.xs,
            decoration: BoxDecoration(
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              borderRadius: BorderRadius.circular(GinkgoRadii.pill),
            ),
          ),
        ),
      ),
    );
    if (widget.enableBodySwipeDismiss) return grabber;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      onVerticalDragCancel: _snapBack,
      child: grabber,
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = Radius.circular(AppleDesign.panelRadius(context));
    final background = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    final surface = ClipRRect(
      borderRadius: BorderRadius.vertical(top: radius),
      child: ColoredBox(
        color: background,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showGrabber) _buildGrabber(context),
            Flexible(child: widget.child),
          ],
        ),
      ),
    );
    return Transform.translate(
      offset: Offset(0, _dragOffset),
      child: widget.enableBodySwipeDismiss
          ? GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragUpdate: _onDragUpdate,
              onVerticalDragEnd: _onDragEnd,
              onVerticalDragCancel: _snapBack,
              child: surface,
            )
          : surface,
    );
  }
}
