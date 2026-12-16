import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_surfaces.dart';

import 'metric_primitives.dart';

/// Full-width Apple HIG metric hero card built on [AppleSection], replacing
/// skeuomorphic glass vials with honest hierarchy and automatic reflow.
class MetricHeroCard extends StatelessWidget {
  const MetricHeroCard({
    super.key,
    required this.eyebrow,
    this.trailing,
    this.headerExtension,
    required this.primaryValue,
    this.primaryUnit,
    this.primaryColor,
    this.subtitle,
    this.visual,
    this.visualLeadingCaption,
    this.visualTrailingCaption,
    this.breakdown = const [],
    this.footer,
    this.sectionFooter,
    this.semanticLabel,
    this.compactPrimary = false,
  });

  final String eyebrow;
  final Widget? trailing;
  final Widget? headerExtension;
  final String primaryValue;
  final String? primaryUnit;
  final Color? primaryColor;
  final String? subtitle;
  final Widget? visual;
  final String? visualLeadingCaption;
  final String? visualTrailingCaption;
  final List<MetricBreakdownItem> breakdown;
  final Widget? footer;
  final Widget? sectionFooter;
  final String? semanticLabel;
  final bool compactPrimary;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final dividerColor = GinkgoSurfaceTokens.dividerColor(context);

    final primaryStyle =
        (compactPrimary
                ? GinkgoTypography.title
                : const TextStyle(
                    inherit: false,
                    fontFamily: GinkgoTypography.font,
                    fontFamilyFallback: GinkgoTypography.fallback,
                    fontSize: GinkgoTypography.metricProminentSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ))
            .copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: GinkgoTypography.tabularDigits,
              color: primaryColor ?? labelColor,
            );

    final content = Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  eyebrow,
                  style: GinkgoTypography.footnote.copyWith(
                    fontWeight: FontWeight.w500,
                    color: secondary,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                Flexible(flex: 0, child: trailing!),
              ],
            ],
          ),
          if (headerExtension != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            headerExtension!,
          ],
          const SizedBox(height: GinkgoSpacing.small),
          if (primaryUnit != null && primaryUnit!.isNotEmpty)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: primaryValue, style: primaryStyle),
                  TextSpan(
                    text: ' ${primaryUnit!}',
                    style: GinkgoTypography.callout.copyWith(
                      fontWeight: FontWeight.w500,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Text(primaryValue, style: primaryStyle),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: GinkgoSpacing.xs),
            Text(
              subtitle!,
              style: GinkgoTypography.footnote.copyWith(
                fontFeatures: GinkgoTypography.tabularDigits,
                color: secondary,
              ),
            ),
          ],
          if (visual != null) ...[
            const SizedBox(height: GinkgoSpacing.md),
            visual!,
            if (visualLeadingCaption != null ||
                visualTrailingCaption != null) ...[
              const SizedBox(height: GinkgoSpacing.small),
              Row(
                children: [
                  if (visualLeadingCaption != null)
                    Expanded(
                      child: Text(
                        visualLeadingCaption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GinkgoTypography.caption.copyWith(
                          fontFeatures: GinkgoTypography.tabularDigits,
                          color: secondary,
                        ),
                      ),
                    ),
                  if (visualTrailingCaption != null) ...[
                    const SizedBox(width: GinkgoSpacing.sm),
                    Text(
                      visualTrailingCaption!,
                      style: GinkgoTypography.caption.copyWith(
                        fontFeatures: GinkgoTypography.tabularDigits,
                        color: secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: GinkgoSpacing.inset),
            ColoredBox(
              color: dividerColor,
              child: const SizedBox(height: GinkgoSpacing.hairline),
            ),
            const SizedBox(height: GinkgoSpacing.md),
            MetricBreakdownRow(items: breakdown),
          ],
          if (footer != null) ...[
            const SizedBox(height: GinkgoSpacing.inset),
            ColoredBox(
              color: dividerColor,
              child: const SizedBox(height: GinkgoSpacing.hairline),
            ),
            const SizedBox(height: GinkgoSpacing.md),
            footer!,
          ],
        ],
      ),
    );

    return AppleSection(
      compactHeader: true,
      footer: sectionFooter,
      children: [
        if (semanticLabel != null)
          Semantics(
            container: true,
            label: semanticLabel,
            child: content,
          )
        else
          content,
      ],
    );
  }
}

/// Non-blocking inline warning/error banner that preserves stale data below.
class InlineStatusBanner extends StatelessWidget {
  const InlineStatusBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.retryKey,
    this.isError = true,
  });

  final String message;
  final VoidCallback? onRetry;
  final Key? retryKey;
  final bool isError;

  static const EdgeInsets _margin = EdgeInsets.only(
    left: GinkgoSpacing.pageInset,
    top: GinkgoSpacing.md,
    right: GinkgoSpacing.pageInset,
  );
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: GinkgoSpacing.md,
    vertical: GinkgoSpacing.small,
  );
  static const double _iconSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final fg = isError
        ? GinkgoColors.statusDanger.resolveFrom(context)
        : GinkgoColors.statusPending.resolveFrom(context);
    final bg =
        (isError
                ? (dark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
                : (dark ? const Color(0xFFF59E0B) : const Color(0xFFD97706)))
            .withValues(alpha: dark ? 0.16 : 0.08);

    return Padding(
      padding: _margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(GinkgoRadii.panel),
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              Icon(
                CupertinoIcons.exclamationmark_triangle_fill,
                size: _iconSize,
                color: fg,
              ),
              const SizedBox(width: GinkgoSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: GinkgoTypography.footnote.copyWith(color: fg),
                ),
              ),
              if (onRetry != null)
                CupertinoButton(
                  key: retryKey,
                  padding: const EdgeInsets.symmetric(
                    horizontal: GinkgoSpacing.sm,
                  ),
                  minimumSize: GinkgoButtonTokens.minTarget,
                  onPressed: onRetry,
                  child: Text(
                    '重试',
                    style: GinkgoTypography.footnote.copyWith(
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unified above-the-fold freshness caption aligned right under the navbar.
class DataFreshnessHeader extends StatelessWidget {
  const DataFreshnessHeader({
    super.key,
    required this.text,
    this.isStale = false,
  });

  final String text;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    final color = isStale
        ? GinkgoColors.statusPending.resolveFrom(context)
        : CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsFreshnessHeader,
      child: Text(
        text,
        style: GinkgoTypography.footnote.copyWith(
          fontFeatures: GinkgoTypography.tabularDigits,
          color: color,
        ),
      ),
    );
  }
}

/// Consistent freshness caption footer aligned with inset grouped cards.
class DataFreshnessFooter extends StatelessWidget {
  const DataFreshnessFooter({super.key, required this.text});

  final String text;

  static const EdgeInsets _padding = EdgeInsets.only(
    left: GinkgoSpacing.xxl,
    top: GinkgoSpacing.sm,
    right: GinkgoSpacing.xxl,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: _padding,
    child: Text(
      text,
      style: GinkgoTypography.footnote.copyWith(
        color: CupertinoColors.secondaryLabel.resolveFrom(context),
      ),
    ),
  );
}
