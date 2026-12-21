import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

/// Opens a desktop command palette (`⌘K` / `Ctrl+K`) to jump directly to any
/// workspace destination by title, section, or search alias.
Future<void> showDesktopCommandPalette(
  BuildContext context, {
  required ValueChanged<String> onSelect,
}) => showGinkgoDesktopDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: '关闭快速跳转',
  builder: (dialogContext) => _DesktopCommandPaletteDialog(
    onSelect: (id) {
      Navigator.of(dialogContext).pop();
      onSelect(id);
    },
  ),
);

class _PaletteEntry {
  const _PaletteEntry({
    required this.destination,
    required this.subtitle,
    required this.keywords,
  });

  final WorkspaceDestination destination;
  final String subtitle;
  final List<String> keywords;

  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return destination.title.toLowerCase().contains(needle) ||
        destination.id.toLowerCase().contains(needle) ||
        subtitle.toLowerCase().contains(needle) ||
        keywords.any((word) => word.toLowerCase().contains(needle));
  }
}

class _DesktopCommandPaletteDialog extends StatefulWidget {
  const _DesktopCommandPaletteDialog({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  State<_DesktopCommandPaletteDialog> createState() =>
      _DesktopCommandPaletteDialogState();
}

class _DesktopCommandPaletteDialogState
    extends State<_DesktopCommandPaletteDialog> {
  final _controller = TextEditingController();
  late final List<_PaletteEntry> _entries = _buildEntries();
  String _query = '';
  int _activeIndex = 0;

  static List<_PaletteEntry> _buildEntries() {
    final servicesById = {
      for (final item in searchableServices(workspaceDestinations))
        if (item.destination != null) item.destination!.id: item,
    };
    return [
      for (final destination in workspaceDestinations)
        if (destination.id != 'more')
          _PaletteEntry(
            destination: destination,
            subtitle: destination.section?.title ?? 'Ginkgo',
            keywords: servicesById[destination.id]?.aliases ?? const [],
          ),
    ];
  }

  List<_PaletteEntry> get _filtered =>
      _entries.where((entry) => entry.matches(_query)).toList(growable: false);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moveSelection(int delta, int count) {
    if (count == 0) return;
    setState(() {
      _activeIndex = (_activeIndex + delta) % count;
      if (_activeIndex < 0) _activeIndex += count;
    });
  }

  void _activateCurrent(List<_PaletteEntry> items) {
    if (items.isEmpty) return;
    final index = _activeIndex.clamp(0, items.length - 1);
    widget.onSelect(items[index].destination.id);
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    final accent = CupertinoTheme.of(context).primaryColor;
    final shortcutLabel = defaultTargetPlatform == TargetPlatform.macOS
        ? 'ESC 关闭'
        : 'Esc 关闭';
    return Center(
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsCard,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: GinkgoLayout.desktopCommandPaletteMaxWidth,
            maxHeight: GinkgoLayout.desktopCommandPaletteMaxHeight,
          ),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  Navigator.of(context).pop(),
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  _moveSelection(1, items.length),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  _moveSelection(-1, items.length),
              const SingleActivator(LogicalKeyboardKey.enter): () =>
                  _activateCurrent(items),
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
                            child: CupertinoSearchTextField(
                              key: const Key('desktop-command-palette-input'),
                              controller: _controller,
                              autofocus: true,
                              placeholder: '跳转到功能页面…',
                              onChanged: (value) => setState(() {
                                _query = value;
                                _activeIndex = 0;
                              }),
                              onSubmitted: (_) => _activateCurrent(items),
                            ),
                          ),
                          const SizedBox(width: GinkgoSpacing.sm),
                          Text(
                            shortcutLabel,
                            style: GinkgoTypography.caption2.copyWith(
                              color: CupertinoColors.tertiaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: GinkgoSpacing.hairline,
                      color: GinkgoSurfaceTokens.dividerColor(context),
                    ),
                    Flexible(
                      child: items.isEmpty
                          ? Padding(
                              padding: GinkgoSpacing.edgeInsetsCard,
                              child: Text(
                                '没有匹配的功能入口',
                                style: GinkgoTypography.desktopSubtitle,
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              padding: GinkgoSpacing.edgeInsetsFocusMargin,
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final entry = items[index];
                                final selected = index == _activeIndex;
                                return _PaletteRow(
                                  entry: entry,
                                  selected: selected,
                                  accent: accent,
                                  onHover: () {
                                    if (_activeIndex != index) {
                                      setState(() => _activeIndex = index);
                                    }
                                  },
                                  onTap: () =>
                                      widget.onSelect(entry.destination.id),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.entry,
    required this.selected,
    required this.accent,
    required this.onHover,
    required this.onTap,
  });

  final _PaletteEntry entry;
  final bool selected;
  final Color accent;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => onHover(),
    child: CupertinoButton(
      key: ValueKey('command-palette-${entry.destination.id}'),
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: AnimatedContainer(
        duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
        curve: GinkgoMotion.decelerate,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(GinkgoRadii.button),
          color: selected
              ? accent.withValues(alpha: 0.12)
              : CupertinoColors.systemBackground
                    .resolveFrom(context)
                    .withValues(alpha: 0),
        ),
        child: Padding(
          padding: GinkgoSpacing.edgeInsetsDesktopPickerRow,
          child: Row(
            children: [
              Icon(
                entry.destination.icon,
                size: GinkgoIconTokens.glyphMd,
                color: selected
                    ? accent
                    : CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
              const SizedBox(width: GinkgoSpacing.md),
              Expanded(
                child: Text(
                  entry.destination.title,
                  style: GinkgoTypography.desktopBody.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected
                        ? accent
                        : CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              Text(
                entry.subtitle,
                style: GinkgoTypography.caption2.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
