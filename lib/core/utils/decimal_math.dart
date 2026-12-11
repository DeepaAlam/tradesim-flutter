import 'package:decimal/decimal.dart';

final Decimal _hundred = Decimal.fromInt(100);

/// Divides [a] by [b], rounding half-up to [scale] decimal places.
///
/// `Decimal / Decimal` yields a `Rational` (e.g. 1/3 has no finite decimal
/// form), so every division in the app goes through this helper to make the
/// rounding rule explicit and consistent.
Decimal divide(Decimal a, Decimal b, {int scale = 6}) {
  if (b == Decimal.zero) {
    throw ArgumentError('Division by zero');
  }
  return (a / b).toDecimal(scaleOnInfinitePrecision: scale, toBigInt: (r) => r.round()).round(scale: scale);
}

/// `part / whole × 100`, or zero when [whole] is zero.
Decimal percentOf(Decimal part, Decimal whole, {int scale = 4}) {
  if (whole == Decimal.zero) return Decimal.zero;
  return divide(part * _hundred, whole, scale: scale);
}
