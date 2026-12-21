import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

/// Opens a desktop-native modal picker dialog for discrete selections.
Future<T?> showDesktopPickerDialog<T>(
  BuildContext context, {
  required String title,
  required List<T> values,
  required String Function(T) label,
  T? selected,
}) {
  if (values.isEmpty) return Future<T?>.value();
  return showGinkgoDesktopDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭选择器',
    builder: (dialogContext) => _DesktopPickerDialog<T>(
      title: title,
      values: values,
      label: label,
      selected: selected,
    ),
  );
}

class _DesktopPickerDialog<T> extends StatefulWidget {
  const _DesktopPickerDialog({
    required this.title,
    required this.values,
    required this.label,
    required this.selected,
  });

  final String title;
  final List<T> values;
  final String Function(T) label;
  final T? selected;

  @override
  State<_DesktopPickerDialog<T>> createState() =>
      _DesktopPickerDialogState<T>();
}

class _DesktopPickerDialogState<T> extends State<_DesktopPickerDialog<T>> {
  final _searchController = TextEditingController();
  String _query = '';

  bool get _showSearch => widget.values.length > 10;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<T> get _filteredValues {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return widget.values;
    return [
      for (final value in widget.values)
        if (widget.label(value).toLowerCase().contains(needle)) value,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredValues;
    final accent = CupertinoTheme.of(context).primaryColor;
    final divider = Container(
      height: GinkgoSpacing.hairline,
      color: GinkgoSurfaceTokens.dividerColor(context),
    );
    return Center(
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsCard,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: GinkgoLayout.desktopPickerMaxWidth,
            maxHeight: GinkgoLayout.desktopPickerMaxHeight,
          ),
          child: Focus(
            autofocus: !_showSearch,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    Navigator.of(context).pop(),
              },
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(GinkgoRadii.panel),
                child: DecoratedBox(
                  decoration: GinkgoSurfaceTokens.cardDecoration(
                    context,
                    radius: GinkgoRadii.panel,
                    elevated: true,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.title,
                                style: GinkgoTypography.headline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            CupertinoButton(
                              key: const Key('desktop-picker-close'),
                              padding: EdgeInsets.zero,
                              minimumSize: Size.square(GinkgoSpacing.xxl),
                              onPressed: () => Navigator.of(context).pop(),
                              child: Icon(
                                CupertinoIcons.xmark,
                                size: GinkgoIconTokens.glyphMd,
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                                semanticLabel: '关闭',
                              ),
                            ),
                          ],
                        ),
                      ),
                      divider,
                      if (_showSearch) ...[
                        Padding(
                          padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
                          child: CupertinoSearchTextField(
                            key: const Key('desktop-picker-search'),
                            controller: _searchController,
                            autofocus: true,
                            placeholder: '搜索选项…',
                            onChanged: (value) =>
                                setState(() => _query = value),
                          ),
                        ),
                        divider,
                      ],
                      Flexible(
                        child: items.isEmpty
                            ? Padding(
                                padding: GinkgoSpacing.edgeInsetsCard,
                                child: Text(
                                  '没有匹配的选项',
                                  style: GinkgoTypography.desktopSubtitle
                                      .copyWith(
                                        color: CupertinoColors.secondaryLabel
                                            .resolveFrom(context),
                                      ),
                                ),
                              )
                            : CupertinoScrollbar(
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  padding: GinkgoSpacing.edgeInsetsFocusMargin,
                                  itemCount: items.length,
                                  itemBuilder: (context, index) {
                                    final value = items[index];
                                    return _DesktopPickerRow(
                                      label: widget.label(value),
                                      selected: value == widget.selected,
                                      accent: accent,
                                      onTap: () =>
                                          Navigator.of(context).pop(value),
                                    );
                                  },
                                ),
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

class _DesktopPickerRow extends StatefulWidget {
  const _DesktopPickerRow({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_DesktopPickerRow> createState() => _DesktopPickerRowState();
}

class _DesktopPickerRowState extends State<_DesktopPickerRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final background = widget.selected
        ? widget.accent.withValues(alpha: 0.12)
        : (_hovered
              ? CupertinoColors.tertiarySystemFill.resolveFrom(context)
              : CupertinoColors.systemBackground
                    .resolveFrom(context)
                    .withValues(alpha: 0));
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: widget.onTap,
        child: AnimatedContainer(
          duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
          curve: GinkgoMotion.decelerate,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(GinkgoRadii.button),
          ),
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsDesktopPickerRow,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.label,
                    style: GinkgoTypography.desktopBody.copyWith(
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: widget.selected
                          ? widget.accent
                          : CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                if (widget.selected) ...[
                  const SizedBox(width: GinkgoSpacing.sm),
                  Icon(
                    CupertinoIcons.checkmark_alt,
                    size: GinkgoIconTokens.glyphMd,
                    color: widget.accent,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
