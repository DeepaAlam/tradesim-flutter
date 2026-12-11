import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/decimal_math.dart';
import 'package:trading_app/core/utils/formatters.dart';

Decimal d(String s) => Decimal.parse(s);

void main() {
  test('INR uses Indian digit grouping', () {
    expect(Fmt.inr(d('1000000')), '₹10,00,000.00');
    expect(Fmt.inr(d('1234567.891')), '₹12,34,567.89');
    expect(Fmt.inr(d('999')), '₹999.00');
    expect(Fmt.inr(d('-45210.5')), '-₹45,210.50');
    expect(Fmt.inr(d('12.5'), signed: true), '+₹12.50');
    expect(Fmt.inr(Decimal.zero, signed: true), '₹0.00');
  });

  test('change and percent are signed', () {
    expect(Fmt.change(d('3.456')), '+3.46');
    expect(Fmt.change(d('-0.004')), '0.00');
    expect(Fmt.percent(d('-1.2')), '-1.20%');
    expect(Fmt.price(d('2945.5')), '2,945.50');
  });

  test('divide and percentOf', () {
    expect(divide(d('1'), d('3'), scale: 4), d('0.3333'));
    expect(divide(d('2'), d('3'), scale: 4), d('0.6667'));
    expect(percentOf(d('5'), Decimal.zero), Decimal.zero);
    expect(() => divide(d('1'), Decimal.zero), throwsArgumentError);
  });
}
