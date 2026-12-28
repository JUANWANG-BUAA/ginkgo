import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Tooltip;
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';

/// List and detail keep independent navigation, scroll and focus state.
/// Resizing only changes constraints. The preference lives with this page.
class DesktopSplitPane extends StatefulWidget {
  const DesktopSplitPane({
    super.key,
    required this.master,
    required this.detail,
    this.masterWidth = GinkgoLayout.desktopMasterPaneWidth,
    this.onEscape,
  });

  final Widget master;
  final Widget detail;
  final double masterWidth;
  final VoidCallback? onEscape;

  @override
  State<DesktopSplitPane> createState() => _DesktopSplitPaneState();
}

class _DesktopSplitPaneState extends State<DesktopSplitPane> {
  double? _preferred;
  static const _handleWidth = GinkgoSpacing.md;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final available = constraints.maxWidth - _handleWidth;
      final min = math.min(GinkgoLayout.desktopMasterPaneWidth, available / 2);
      final max = math.max(
        min,
        math.min(
          available * .55,
          available - GinkgoLayout.desktopDetailMinWidth,
        ),
      );
      final width = (_preferred ?? widget.masterWidth).clamp(min, max);
      final escape = widget.onEscape;
      return CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): ?escape},
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: width, child: widget.master),
            SizedBox(
              width: _handleWidth,
              child: _ResizeHandle(
                value: width,
                minimum: min,
                maximum: max,
                adjust: (delta) => setState(
                  () => _preferred =
                      ((_preferred ?? width).clamp(min, max) + delta).clamp(
                        min,
                        max,
                      ),
                ),
                reset: () => setState(() => _preferred = null),
              ),
            ),
            Expanded(
              child: ClipRect(
                child: Focus(
                  key: escape == null ? null : const Key('split-detail-active'),
                  autofocus: escape != null,
                  child: TweenAnimationBuilder<double>(
                    // Dispose the previous detail immediately. It may own a file
                    // preview, request, or a controller tied to that selection.
                    key: ValueKey(widget.detail.key),
                    tween: Tween(
                      begin:
                          escape == null ||
                              GinkgoMotion.isReducedMotion(context)
                          ? 1
                          : 0,
                      end: 1,
                    ),
                    duration: GinkgoMotion.resolve(
                      context,
                      GinkgoMotion.standard,
                    ),
                    curve: GinkgoMotion.glide,
                    child: widget.detail,
                    builder: (context, t, child) => Transform.translate(
                      offset: Offset((1 - t) * GinkgoSpacing.md, 0),
                      child: Opacity(opacity: .76 + .24 * t, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.adjust,
    required this.reset,
  });
  final double value, minimum, maximum;
  final ValueChanged<double> adjust;
  final VoidCallback reset;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  bool _over = false;
  bool _focus = false;
  bool _drag = false;
  void _shrink() => widget.adjust(-GinkgoSpacing.base);
  void _grow() => widget.adjust(GinkgoSpacing.base);

  @override
  Widget build(BuildContext context) {
    final active = _over || _focus || _drag;
    final accent = CupertinoTheme.of(context).primaryColor;
    String widthLabel(double delta) =>
        '${(widget.value + delta).clamp(widget.minimum, widget.maximum).round()} 逻辑像素';
    return Semantics(
      label: '调整列表宽度',
      value: widthLabel(0),
      increasedValue: widthLabel(GinkgoSpacing.base),
      decreasedValue: widthLabel(-GinkgoSpacing.base),
      hint: '左右方向键调节，回车恢复默认宽度',
      onIncrease: widget.value < widget.maximum ? _grow : null,
      onDecrease: widget.value > widget.minimum ? _shrink : null,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): _shrink,
          const SingleActivator(LogicalKeyboardKey.arrowRight): _grow,
          const SingleActivator(LogicalKeyboardKey.enter): widget.reset,
        },
        child: Focus(
          onFocusChange: (v) => setState(() => _focus = v),
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeColumn,
            onEnter: (_) => setState(() => _over = true),
            onExit: (_) => setState(() => _over = false),
            child: Tooltip(
              message: '拖动调整宽度，双击恢复默认',
              excludeFromSemantics: true,
              child: GestureDetector(
                key: const Key('desktop-split-resize'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onDoubleTap: widget.reset,
                onHorizontalDragStart: (_) => setState(() => _drag = true),
                onHorizontalDragUpdate: (e) => widget.adjust(e.delta.dx),
                onHorizontalDragEnd: (_) => setState(() => _drag = false),
                onHorizontalDragCancel: () => setState(() => _drag = false),
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: GinkgoMotion.resolve(
                          context,
                          GinkgoMotion.micro,
                        ),
                        width: active
                            ? GinkgoSpacing.xxs
                            : GinkgoSpacing.hairline,
                        color: active
                            ? accent.withValues(alpha: .45)
                            : GinkgoSurfaceTokens.dividerColor(context),
                      ),
                      AnimatedContainer(
                        duration: GinkgoMotion.resolve(
                          context,
                          GinkgoMotion.quick,
                        ),
                        curve: GinkgoMotion.glide,
                        width: GinkgoSpacing.xs,
                        height: active
                            ? GinkgoSpacing.touchTarget
                            : GinkgoSpacing.xl,
                        decoration: BoxDecoration(
                          color: active
                              ? accent
                              : CupertinoColors.systemGrey3.resolveFrom(
                                  context,
                                ),
                          borderRadius: BorderRadius.circular(GinkgoRadii.bar),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm empty state displayed in the detail pane before an item is selected.
class DesktopDetailEmptyState extends StatelessWidget {
  const DesktopDetailEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: GinkgoSpacing.edgeInsetsDesktopInspector,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: GinkgoLayout.desktopMasterPaneWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: GinkgoIconTokens.lg,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
            const SizedBox(height: GinkgoSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GinkgoTypography.headline.copyWith(
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              description,
              textAlign: TextAlign.center,
              style: GinkgoTypography.desktopSubtitle.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
