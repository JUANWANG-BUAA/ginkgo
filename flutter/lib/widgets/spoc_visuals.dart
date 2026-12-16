import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import 'package:ginkgo_mirror/design/apple_design.dart';

/// Subject-matched icon and accent color pair for a SPOC course.
class SpocCourseVisual {
  const SpocCourseVisual({required this.icon, required this.color});

  final IconData icon;
  final Color color;
}

/// Curated accent palette shared across SPOC course cards, detail heroes,
/// and homework category indicators.
const List<Color> _coursePalette = [
  GinkgoColors.accent,
  GinkgoColors.resourceBlue,
  GinkgoColors.resourceTeal,
  GinkgoColors.resourcePurple,
  Color(0xFF059669),
  Color(0xFF4F46E5),
];

/// Resolves a deterministic accent color and subject-appropriate Cupertino
/// icon for a SPOC course without resorting to character monograms.
SpocCourseVisual spocCourseVisual(String seed, String courseName) {
  final effectiveSeed = seed.trim().isNotEmpty ? seed.trim() : courseName.trim();
  var hash = 0;
  for (final code in effectiveSeed.codeUnits) {
    hash = (hash * 31 + code) & 0x7fffffff;
  }
  final color = _coursePalette[hash % _coursePalette.length];

  final lower = courseName.toLowerCase();
  final IconData icon;
  if (_containsAny(lower, const ['保密', '安全', '防护', '密码', '隐私'])) {
    icon = CupertinoIcons.lock_shield_fill;
  } else if (_containsAny(lower, const ['机器人', '控制', '自动', '飞行', '制导', '导航'])) {
    icon = CupertinoIcons.gear_alt_fill;
  } else if (_containsAny(lower, const [
    '嵌入式',
    '操作系统',
    '并发',
    '软件',
    '计算机',
    '程序',
    '算法',
    '编译',
    '缺陷',
  ])) {
    icon = CupertinoIcons.chevron_left_slash_chevron_right;
  } else if (_containsAny(lower, const ['互联网', '网络', '通信', '物联网', '信号'])) {
    icon = CupertinoIcons.antenna_radiowaves_left_right;
  } else if (_containsAny(lower, const ['人工智能', '智能', '模型', '视觉', '机器学习'])) {
    icon = CupertinoIcons.sparkles;
  } else if (_containsAny(lower, const ['矩阵', '数值', '微积分', '代数', '概率', '统计', '数学'])) {
    icon = CupertinoIcons.function;
  } else if (_containsAny(lower, const ['伦理', '现代化', '思政', '理论', '历史', '哲学', '文化'])) {
    icon = CupertinoIcons.compass_fill;
  } else if (_containsAny(lower, const ['实验', '物理', '化学', '力学', '材料'])) {
    icon = CupertinoIcons.lab_flask_solid;
  } else {
    icon = CupertinoIcons.book_fill;
  }

  return SpocCourseVisual(icon: icon, color: color);
}

bool _containsAny(String haystack, List<String> needles) {
  for (final needle in needles) {
    if (haystack.contains(needle)) return true;
  }
  return false;
}

/// Visual icon, dynamic color, and short badge text for a course file or
/// assignment attachment.
class SpocFileVisual {
  const SpocFileVisual({
    required this.icon,
    required this.color,
    required this.badge,
  });

  final IconData icon;
  final Color color;
  final String badge;
}

const _pptColor = CupertinoDynamicColor.withBrightness(
  color: Color(0xFFD97706),
  darkColor: Color(0xFFF59E0B),
);

const _pdfColor = CupertinoDynamicColor.withBrightness(
  color: Color(0xFFDC2626),
  darkColor: Color(0xFFF87171),
);

const _sheetColor = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF059669),
  darkColor: Color(0xFF34D399),
);

/// Resolves file iconography from both filename suffix and optional extension.
SpocFileVisual spocFileVisual(String name, [String? extension]) {
  final lowerName = name.trim().toLowerCase();
  final lowerExt = (extension ?? '').trim().toLowerCase().replaceFirst('.', '');
  bool matches(List<String> suffixes) =>
      suffixes.any((s) => lowerName.endsWith('.$s') || lowerExt == s);

  if (matches(const ['ppt', 'pptx', 'key', 'odp'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.rectangle_stack_fill,
      color: _pptColor,
      badge: 'PPT',
    );
  }
  if (matches(const ['pdf'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.doc_richtext,
      color: _pdfColor,
      badge: 'PDF',
    );
  }
  if (matches(const ['doc', 'docx'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.doc_text_fill,
      color: GinkgoColors.resourceBlue,
      badge: 'DOC',
    );
  }
  if (matches(const ['xls', 'xlsx', 'csv'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.table_fill,
      color: _sheetColor,
      badge: '表格',
    );
  }
  if (matches(const ['zip', 'rar', '7z', 'gz', 'tar'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.archivebox_fill,
      color: GinkgoColors.resourcePurple,
      badge: '压缩包',
    );
  }
  if (matches(const ['mp4', 'mov', 'mkv', 'avi'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.film_fill,
      color: GinkgoColors.resourceTeal,
      badge: '视频',
    );
  }
  if (matches(const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'svg'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.photo_fill,
      color: GinkgoColors.resourceTeal,
      badge: '图片',
    );
  }
  if (matches(const ['txt', 'md'])) {
    return const SpocFileVisual(
      icon: CupertinoIcons.doc_plaintext,
      color: GinkgoColors.resourceBlue,
      badge: '文本',
    );
  }
  return const SpocFileVisual(
    icon: CupertinoIcons.doc_fill,
    color: GinkgoColors.resourceBlue,
    badge: '文件',
  );
}

final _teacherSplitPattern = RegExp(r'[,，;；]+');
final _orphanMarkerPattern = RegExp(r'^(\d+[.、)）])\s*\n+\s*', multiLine: true);
final _extraBlankLinesPattern = RegExp(r'\n{3,}');
final _scorePrefixPattern = RegExp(r'^满分\s*[:：]?\s*');
final _numericScorePattern = RegExp(r'^\d+(?:\.\d+)?$');

/// Strips redundant leading `满分:` prefixes from upstream score strings and
/// formats a clean badge label like `满分 100`.
String? formatSpocScoreBadge(String? raw) {
  final cleaned = raw?.trim().replaceFirst(_scorePrefixPattern, '').trim();
  if (cleaned == null || cleaned.isEmpty) return null;
  return '满分 $cleaned';
}

/// Formats an upstream assignment score value for detail metadata rows
/// (e.g. `100` -> `100 分`, `满分:100` -> `100 分`).
String formatSpocScoreValue(String? raw) {
  final cleaned = raw?.trim().replaceFirst(_scorePrefixPattern, '').trim();
  if (cleaned == null || cleaned.isEmpty) return '未公布';
  return _numericScorePattern.hasMatch(cleaned) ? '$cleaned 分' : cleaned;
}

/// Formats comma-separated upstream teacher strings with ideographic pauses.
String formatSpocTeachers(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) return '未提供';
  final parts = trimmed
      .split(_teacherSplitPattern)
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  return parts.isEmpty ? '未提供' : parts.join('、');
}

/// Formats file size limits in everyday MB/KB/B units for students.
String formatSpocByteSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    final mb = bytes / (1024 * 1024);
    final decimals = bytes % (1024 * 1024) == 0 ? 0 : 1;
    return '${mb.toStringAsFixed(decimals)} MB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  return '$bytes B';
}

/// Presentation-side fallback cleanup for cached assignment body strings.
String formatHomeworkBody(String raw) {
  var text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  text = text.replaceAllMapped(_orphanMarkerPattern, (m) => '${m.group(1)} ');
  text = text.replaceAll(_extraBlankLinesPattern, '\n\n');
  return text.trim();
}

/// Pure-Cupertino selectable text wrapper that allows long-press copy without
/// intercepting parent vertical scroll gestures or requiring MaterialLocalizations.
class SpocSelectableText extends StatelessWidget {
  const SpocSelectableText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final controls = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.android =>
        cupertinoTextSelectionHandleControls,
      _ => cupertinoDesktopTextSelectionHandleControls,
    };
    return SelectableRegion(
      selectionControls: controls,
      contextMenuBuilder: (context, state) =>
          CupertinoAdaptiveTextSelectionToolbar.buttonItems(
            anchors: state.contextMenuAnchors,
            buttonItems: state.contextMenuButtonItems,
          ),
      child: Text(text, textAlign: textAlign, softWrap: true, style: style),
    );
  }
}

/// Unified iOS LabeledContent metadata row with secondary left label and
/// prominent right-aligned value, automatically stacking on narrow widths,
/// accessibility text scales, or long values.
class SpocMetadataRow extends StatelessWidget {
  const SpocMetadataRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.iconColor,
    this.valueColor,
    this.selectable = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? iconColor;
  final Color? valueColor;
  final bool selectable;

  static const double _stackBreakpoint = 300.0;
  static const double _largeScaleThreshold = 1.3;
  static const int _longValueLength = 24;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final labelColor = valueColor ?? CupertinoColors.label.resolveFrom(context);
    final resolvedIconColor = iconColor ?? secondary;
    final labelStyle = GinkgoTypography.subheadline.copyWith(color: secondary);
    final valueStyle = GinkgoTypography.bodyCondensed.copyWith(
      textBaseline: TextBaseline.alphabetic,
      fontWeight: FontWeight.w500,
      fontFeatures: GinkgoTypography.tabularDigits,
      color: labelColor,
      height: 1.35,
    );

    return Padding(
      padding: GinkgoSpacing.edgeInsetsFact,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final stacked =
              constraints.maxWidth < _stackBreakpoint ||
              scale >= _largeScaleThreshold ||
              value.length > _longValueLength ||
              value.contains('\n');

          final labelWidget = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: GinkgoIconTokens.glyphSm,
                  color: resolvedIconColor,
                ),
                const SizedBox(width: GinkgoSpacing.sm),
              ],
              Flexible(child: Text(label, style: labelStyle)),
            ],
          );

          final valueWidget = selectable
              ? SpocSelectableText(
                  value,
                  textAlign: stacked ? TextAlign.start : TextAlign.end,
                  style: valueStyle,
                )
              : Text(
                  value,
                  textAlign: stacked ? TextAlign.start : TextAlign.end,
                  softWrap: true,
                  style: valueStyle,
                );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                labelWidget,
                const SizedBox(height: GinkgoSpacing.xs),
                valueWidget,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              labelWidget,
              const SizedBox(width: GinkgoSpacing.md),
              Expanded(child: valueWidget),
            ],
          );
        },
      ),
    );
  }
}
