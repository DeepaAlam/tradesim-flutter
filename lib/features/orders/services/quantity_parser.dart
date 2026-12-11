import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';

/// Result of parsing the quantity text field.
class QuantityParseResult {
  const QuantityParseResult.valid(int this.quantity) : error = null;
  const QuantityParseResult.invalid(String this.error) : quantity = null;

  final int? quantity;
  final String? error;

  bool get isValid => quantity != null;
}

/// Parses user input into a whole, positive share count.
class QuantityParser {
  QuantityParser._();

  static final _integer = RegExp(r'^[+-]?\d+$');
  static final _decimal = RegExp(r'^[+-]?(\d+[.,]\d*|[.,]\d+)$');

  static QuantityParseResult parse(String input) {
    final text = input.trim();
    if (text.isEmpty) return const QuantityParseResult.invalid('Enter a quantity');
    if (_decimal.hasMatch(text)) {
      return const QuantityParseResult.invalid('Quantity must be a whole number');
    }
    if (!_integer.hasMatch(text)) {
      return const QuantityParseResult.invalid('Enter a valid number');
    }
    if (text.startsWith('-')) {
      return const QuantityParseResult.invalid('Quantity cannot be negative');
    }
    final value = int.tryParse(text);
    if (value == null || value > AppConstants.maxOrderQuantity) {
      return QuantityParseResult.invalid(
        'Max ${Fmt.quantity(AppConstants.maxOrderQuantity)} shares per order',
      );
    }
    if (value == 0) return const QuantityParseResult.invalid('Quantity must be at least 1');
    return QuantityParseResult.valid(value);
  }
}
