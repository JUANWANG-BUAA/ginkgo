/// Formats a CNY amount stored in minor units (fen, 1/100 yuan) for display.
///
/// When [visible] is false, returns a fixed masked placeholder instead of
/// revealing the numeric amount. Set [spaced] to false for compact telemetry
/// readouts (e.g. `¥12.34` instead of `¥ 12.34`).
String formatCnyMinor(
  int? minor, {
  bool visible = true,
  String empty = '--',
  bool spaced = true,
}) {
  if (!visible) return spaced ? '¥ ••••' : '¥••••';
  if (minor == null) return empty;
  final cents = minor.abs();
  final whole = cents ~/ 100;
  final fraction = (cents % 100).toString().padLeft(2, '0');
  final gap = spaced ? ' ' : '';
  return '${minor < 0 ? '-' : ''}¥$gap$whole.$fraction';
}
