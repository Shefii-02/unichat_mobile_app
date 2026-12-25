import 'package:flutter_test/flutter_test.dart';
import 'package:unichat_mobile_app/core/utils/to_num.dart';

void main() {
  test('numbers pass through', () {
    expect(toNum(12), 12);
    expect(toNum(12.5), 12.5);
  });

  test('numeric strings from the server are read (this crashed My Earnings)', () {
    expect(toNum('1500.00'), 1500);
    expect(toNum(' 42 '), 42);
    expect(toNum('0.5'), 0.5);
    expect(toNum('-30'), -30);
  });

  test('anything else is 0, never an exception', () {
    expect(toNum(null), 0);
    expect(toNum(''), 0);
    expect(toNum('abc'), 0);
    expect(toNum(const {'a': 1}), 0);
    expect(toNum(true), 0);
  });

  test('a rupee amount arrives as a string and rounds to a whole number', () {
    expect(toNum('12631.50').round(), 12632);
  });
}
