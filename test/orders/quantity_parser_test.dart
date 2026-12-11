import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/orders/services/quantity_parser.dart';

void main() {
  void rejects(String input, String messageContains) {
    final r = QuantityParser.parse(input);
    expect(r.isValid, isFalse, reason: '"$input" should be rejected');
    expect(r.error, contains(messageContains), reason: input);
  }

  test('accepts positive whole numbers', () {
    expect(QuantityParser.parse('10').quantity, 10);
    expect(QuantityParser.parse(' 7 ').quantity, 7);
    expect(QuantityParser.parse('100000').quantity, 100000);
  });

  test('rejects empty', () {
    rejects('', 'Enter a quantity');
    rejects('   ', 'Enter a quantity');
  });
  test('rejects zero', () => rejects('0', 'at least 1'));
  test('rejects negative', () => rejects('-5', 'negative'));
  test('rejects fractional', () {
    rejects('2.5', 'whole number');
    rejects('1,5', 'whole number');
    rejects('.5', 'whole number');
    rejects('5.0', 'whole number');
  });
  test('rejects non-numeric', () {
    rejects('abc', 'valid number');
    rejects('1e3', 'valid number');
  });
  test('rejects too large / overflow', () {
    rejects('100001', 'Max');
    rejects('99999999999999999999999', 'Max');
  });
}
