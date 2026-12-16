/// Formats a CNY amount stored in minor units (fen, 1/100 yuan) for display.
///
/// When [visible] is false, returns a fixed masked placeholder instead of
/// revealing the numeric amount. Set [spaced] to false for compact readouts
/// (e.g. `¥12.34` instead of `¥ 12.34`), and [grouped] to true for thousands
/// separators (e.g. `¥3,200.00`).
String formatCnyMinor(
  int? minor, {
  bool visible = true,
  String empty = '--',
  bool spaced = true,
  bool grouped = false,
}) {
  if (!visible) return spaced ? '¥ ••••' : '¥••••';
  if (minor == null) return empty;
  final cents = minor.abs();
  final wholeRaw = (cents ~/ 100).toString();
  final whole = grouped ? _groupThousands(wholeRaw) : wholeRaw;
  final fraction = (cents % 100).toString().padLeft(2, '0');
  final gap = spaced ? ' ' : '';
  return '${minor < 0 ? '-' : ''}¥$gap$whole.$fraction';
}

/// Compact grouped CNY readout (`¥126.50`, `¥3,200.00`, `¥••••`).
String formatCnyCompact(
  int? minor, {
  bool visible = true,
  String empty = '--',
}) => formatCnyMinor(
  minor,
  visible: visible,
  empty: empty,
  spaced: false,
  grouped: true,
);

String _groupThousands(String digits) {
  if (digits.length <= 3) return digits;
  final out = StringBuffer();
  final firstGroup = digits.length % 3;
  var index = 0;
  if (firstGroup > 0) {
    out.write(digits.substring(0, firstGroup));
    index = firstGroup;
  }
  while (index < digits.length) {
    if (out.isNotEmpty) out.write(',');
    out.write(digits.substring(index, index + 3));
    index += 3;
  }
  return out.toString();
}
