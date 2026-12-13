/// Validates and normalizes a 13-digit ISBN (`978`/`979` + valid EAN-13
/// check digit), returning digits only or null if invalid.
String? normalizeIsbn13(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > 32) return null;
  final digitsOnly = StringBuffer();
  for (final codeUnit in trimmed.codeUnits) {
    final isDigit = codeUnit >= 0x30 && codeUnit <= 0x39;
    final isHyphen = codeUnit == 0x2D;
    if (!isDigit && !isHyphen) return null;
    if (isDigit) digitsOnly.writeCharCode(codeUnit);
  }
  final digits = digitsOnly.toString();
  if (digits.length != 13 ||
      !(digits.startsWith('978') || digits.startsWith('979'))) {
    return null;
  }
  var sum = 0;
  for (var i = 0; i < 13; i++) {
    final d = digits.codeUnitAt(i) - 0x30;
    sum += i.isEven ? d : d * 3;
  }
  return sum % 10 == 0 ? digits : null;
}
