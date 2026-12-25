import 'package:flutter_test/flutter_test.dart';
import 'package:unichat_mobile_app/core/utils/dial.dart';

void main() {
  test('a country code with no + is dialled with the +', () {
    expect(dialNumber('919876543210'), '+919876543210');
    expect(dialNumber('91 98765 43210'), '+919876543210');
    expect(dialNumber('971501234567'), '+971501234567');
  });
  test('a + is kept, and 00 becomes +', () {
    expect(dialNumber('+91 98765 43210'), '+919876543210');
    expect(dialNumber('0091 98765 43210'), '+919876543210');
  });
  test('a local number is left as it is', () {
    expect(dialNumber('9876543210'), '9876543210');
    expect(dialNumber('09876543210'), '09876543210');
  });
  test('nothing in, nothing out', () {
    expect(dialNumber(null), '');
    expect(dialNumber('  '), '');
    expect(dialUrl(''), '');
    expect(dialUrl('919876543210'), 'tel:+919876543210');
  });
}
