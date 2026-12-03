import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/widgets/academic_widgets.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

import 'cgyy_models.dart';

/// Venue card content shared by the hub page and the day query page.
Widget cgyySiteContent(CgyySite site, {bool chevron = false}) {
  final tint = site.campus.contains('沙河')
      ? CupertinoColors.systemBlue
      : CupertinoColors.systemTeal;
  return CgyyTileContent(
    icon: CupertinoIcons.building_2_fill,
    tint: tint,
    title: site.name.isEmpty ? site.venue : site.name,
    detail: [
      site.venue,
      site.campus,
    ].where((value) => value.isNotEmpty && value != site.name).join(' · '),
    badges: [
      if (site.seats != null)
        AcademicBadge(
          '${site.seats} 座',
          tint: tint,
          icon: CupertinoIcons.person_2,
        ),
    ],
    chevron: chevron,
  );
}

/// Two-action confirmation dialog shared by every CGYY write. The route guard
/// keeps a stale dialog from popping a screen the user already left.
class CgyyConfirmDialog extends StatelessWidget {
  const CgyyConfirmDialog({
    super.key,
    required this.title,
    required this.content,
    required this.cancelLabel,
    required this.confirmLabel,
    this.confirmKey,
    this.destructive = false,
    this.isDefault = false,
  });
  final String title, content, cancelLabel, confirmLabel;
  final Key? confirmKey;
  final bool destructive, isDefault;
  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
    title: Text(title),
    content: Text(content),
    actions: [
      CupertinoDialogAction(
        onPressed: () {
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.pop(context, false);
          }
        },
        child: Text(cancelLabel),
      ),
      CupertinoDialogAction(
        key: confirmKey,
        isDestructiveAction: destructive,
        isDefaultAction: isDefault,
        onPressed: () {
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.pop(context, true);
          }
        },
        child: Text(confirmLabel),
      ),
    ],
  );
}

/// Shows a CGYY confirmation and resolves to true only after an explicit
/// confirm tap. Dismissing the dialog is never a confirmation.
Future<bool> showCgyyConfirmDialog(
  BuildContext context, {
  required String title,
  required String content,
  required String cancelLabel,
  required String confirmLabel,
  Key? confirmKey,
  bool destructive = false,
  bool isDefault = false,
}) async {
  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CgyyConfirmDialog(
      title: title,
      content: content,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      confirmKey: confirmKey,
      destructive: destructive,
      isDefault: isDefault,
    ),
  );
  return confirmed == true;
}

/// Inset rows inherit Cupertino press feedback and add a quiet pointer state.
/// The whole row remains a single action with its full readable label.
class CgyyInteractiveRow extends StatefulWidget {
  const CgyyInteractiveRow({
    super.key,
    required this.child,
    required this.onTap,
  });
  final Widget child;
  final VoidCallback onTap;
  @override
  State<CgyyInteractiveRow> createState() => _CgyyInteractiveRowState();
}

class _CgyyInteractiveRowState extends State<CgyyInteractiveRow> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 140),
      color: CupertinoColors.systemTeal
          .resolveFrom(context)
          .withValues(alpha: hovered ? 0.045 : 0),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: widget.onTap,
        child: widget.child,
      ),
    ),
  );
}

class CgyyTileContent extends StatelessWidget {
  const CgyyTileContent({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    required this.detail,
    this.badges = const [],
    this.chevron = false,
  });
  final IconData icon;
  final CupertinoDynamicColor tint;
  final String title, detail;
  final List<Widget> badges;
  final bool chevron;
  @override
  Widget build(BuildContext context) {
    final color = tint.resolveFrom(context);
    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(GinkgoRadii.panel),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: GinkgoSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GinkgoTypography.headline.copyWith(
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: GinkgoSpacing.compact),
                  Text(
                    detail,
                    style: GinkgoTypography.footnote.copyWith(
                      height: 1.45,
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                ],
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: GinkgoSpacing.sm),
                  Wrap(
                    spacing: GinkgoSpacing.sm,
                    runSpacing: GinkgoSpacing.sm,
                    children: badges,
                  ),
                ],
              ],
            ),
          ),
          if (chevron) ...[
            const SizedBox(width: GinkgoSpacing.small),
            Padding(
              padding: const EdgeInsets.only(top: GinkgoSpacing.sm),
              child: Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class CgyySlotRow extends StatelessWidget {
  const CgyySlotRow({super.key, required this.time, required this.status});
  final String time, status;
  @override
  Widget build(BuildContext context) {
    final (tint, icon) = switch (status) {
      '空闲' => (AppleDesign.statusSuccess, CupertinoIcons.checkmark_circle),
      '不可预约' => (AppleDesign.statusInactive, CupertinoIcons.minus_circle),
      _ => (AppleDesign.statusUncertain, CupertinoIcons.question_circle),
    };
    return Padding(
      padding: GinkgoSpacing.edgeInsetsFocusRow,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final label = Text(
            time,
            style: GinkgoTypography.headline.copyWith(
              color: CupertinoColors.label.resolveFrom(context),
              fontFeatures: GinkgoTypography.tabularDigits,
            ),
          );
          final badge = AcademicBadge(status, tint: tint, icon: icon);
          if (constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.4) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, const SizedBox(height: GinkgoSpacing.sm), badge],
            );
          }
          return Row(
            children: [
              Expanded(child: label),
              const SizedBox(width: GinkgoSpacing.md),
              badge,
            ],
          );
        },
      ),
    );
  }
}

/// Icon with a readable semantics label for icon-only stepper buttons.
class SemanticsLabelIcon extends StatelessWidget {
  const SemanticsLabelIcon({
    super.key,
    required this.label,
    required this.icon,
  });
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) =>
      Semantics(label: label, child: Icon(icon, size: 18));
}
