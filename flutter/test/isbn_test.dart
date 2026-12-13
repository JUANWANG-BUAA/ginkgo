import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/shared/isbn.dart';

void main() {
  test('normalizes valid 978 and 979 ISBN-13 inputs', () {
    expect(normalizeIsbn13('9787111421900'), '9787111421900');
    expect(normalizeIsbn13(' 978-7-111-42190-0 '), '9787111421900');
    expect(normalizeIsbn13('9791032305690'), '9791032305690');
  });

  test('rejects invalid check digits, non-ISBN EAN-13, and malformed strings', () {
    expect(normalizeIsbn13('9787111421901'), isNull);
    expect(normalizeIsbn13('4006381333931'), isNull);
    expect(normalizeIsbn13('978711142190'), isNull);
    expect(normalizeIsbn13('1234567890'), isNull);
    expect(normalizeIsbn13('9787111421900a'), isNull);
    expect(normalizeIsbn13(''), isNull);
  });
}
