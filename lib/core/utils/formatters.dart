import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Formatting helpers. All money values stay as [Decimal] until the very
/// last step (string output), so no floating-point error can leak into the UI.
class Fmt {
  Fmt._();

  /// ₹12,34,567.89 (Indian digit grouping).
  static String inr(Decimal value, {bool signed = false}) {
    final rounded = value.round(scale: 2);
    final negative = rounded < Decimal.zero;
    final fixed = rounded.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final sign = negative ? '-' : (signed && rounded > Decimal.zero ? '+' : '');
    return '$sign₹${_groupIndian(parts[0])}.${parts[1]}';
  }

  /// 1,234.50 without the currency symbol (used for prices in dense rows).
  static String price(Decimal value) {
    final parts = value.round(scale: 2).abs().toStringAsFixed(2).split('.');
    final sign = value.round(scale: 2) < Decimal.zero ? '-' : '';
    return '$sign${_groupIndian(parts[0])}.${parts[1]}';
  }

  /// +12.35 / -3.10 / 0.00
  static String change(Decimal value) {
    final r = value.round(scale: 2);
    final s = r.abs().toStringAsFixed(2);
    if (r > Decimal.zero) return '+$s';
    if (r < Decimal.zero) return '-$s';
    return s;
  }

  /// +1.23% / -0.40% / 0.00%
  static String percent(Decimal value) => '${change(value)}%';

  static String quantity(int qty) => _groupIndian(qty.toString());

  static String time(DateTime t) => DateFormat('HH:mm:ss').format(t);

  static String dateTime(DateTime t) => DateFormat('dd MMM yyyy, HH:mm:ss').format(t);

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$last3';
  }
}
