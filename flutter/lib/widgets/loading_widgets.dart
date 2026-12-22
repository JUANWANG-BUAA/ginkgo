import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_activity.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_button.dart';

export 'package:ginkgo_mirror/widgets/ginkgo_activity.dart';

/// Unified first-load feedback: a branded leaf plus one stable live-region
/// announcement. It never implies a measured percentage or fake progress.
class GinkgoLoadingView extends StatelessWidget {
  const GinkgoLoadingView({
    super.key,
    required this.label,
    this.detail,
    this.compact = false,
  });

  final String label;
  final String? detail;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: detail == null ? label : '$label，$detail',
    excludeSemantics: true,
    child: Padding(
      padding: EdgeInsets.symmetric(
        vertical: compact ? GinkgoSpacing.base : GinkgoSpacing.xxl,
        horizontal: GinkgoSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GinkgoActivity(size: compact ? 24 : 36),
          SizedBox(height: compact ? GinkgoSpacing.sm : GinkgoSpacing.md),
          Text(
            label,
            textAlign: TextAlign.center,
            style:
                (compact
                        ? GinkgoTypography.subheadline
                        : GinkgoTypography.callout)
                    .copyWith(
                      fontWeight: FontWeight.w500,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
          ),
          if (detail != null) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: GinkgoTypography.footnote.copyWith(
                color: AppleDesign.statusInactive.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Stable, inline status: stale content stays in place during refresh/failure.
class SectionFeedback extends StatelessWidget {
  const SectionFeedback({
    super.key,
    required this.loading,
    required this.label,
    required this.hasData,
    this.error,
    this.onRetry,
    this.retryKey,
    this.quietWhenRefreshing = false,
  });
  final bool loading, hasData;
  final String label;
  final String? error;
  final VoidCallback? onRetry;
  final Key? retryKey;
  final bool quietWhenRefreshing;

  @override
  Widget build(BuildContext context) {
    if ((!loading && error == null) ||
        (loading && hasData && quietWhenRefreshing)) {
      return const SizedBox.shrink();
    }
    final message = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(loading ? label : error!),
        if (hasData) ...[
          const SizedBox(height: GinkgoSpacing.xs),
          Text(
            '保留上次结果',
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ],
    );
    final indicator = loading
        ? const GinkgoActivity()
        : Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: GinkgoIconTokens.glyphLg,
            color: AppleDesign.statusPending.resolveFrom(context),
          );
    final retry = !loading && onRetry != null
        ? GinkgoActionButton(
            buttonKey: retryKey,
            label: '重试',
            icon: CupertinoIcons.arrow_clockwise,
            variant: GinkgoButtonVariant.tinted,
            onPressed: onRetry,
          )
        : null;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsFocusRow,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 260 ||
                MediaQuery.textScalerOf(context).scale(17) > 22;
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  indicator,
                  const SizedBox(height: GinkgoSpacing.sm),
                  message,
                  if (retry != null)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: retry,
                    ),
                ],
              );
            }
            return Row(
              children: [
                indicator,
                const SizedBox(width: GinkgoSpacing.md),
                Expanded(child: message),
                ?retry,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A new snapshot settles into place once. Rebuilding the same section
/// (for a minute tick, refresh or selection) never restarts the animation.
class SectionReveal extends StatelessWidget {
  const SectionReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enabled =
        !GinkgoMotion.isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: enabled ? 0 : 1, end: 1),
      duration: enabled ? GinkgoMotion.pane : Duration.zero,
      curve: GinkgoMotion.glide,
      builder: (context, value, child) {
        final t = enabled ? value : 1.0;
        return Transform.translate(
          offset: Offset(0, (1 - t) * 10),
          child: Opacity(opacity: 0.42 + 0.58 * t, child: child),
        );
      },
      child: child,
    );
  }
}

/// Desktop refresh lives in the focused page, including its search fields.
class PageRefreshShortcut extends StatelessWidget {
  const PageRefreshShortcut({super.key, required this.child, this.onRefresh});
  final Widget child;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (!AppleDesign.desktop(context)) return child;
    void refresh() => onRefresh?.call();
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): refresh,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): refresh,
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
