import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/key_value_row.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../market/providers/market_providers.dart';
import '../../market/widgets/price_flash.dart';
import '../models/order.dart';
import 'side_colors.dart';

/// Review step before execution. Prices keep streaming here; the order fills
/// at whatever the LTP is when "Confirm" is pressed.
Future<bool> showOrderConfirmSheet(
  BuildContext context, {
  required String symbol,
  required OrderSide side,
  required int quantity,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    builder: (_) => _ConfirmSheet(symbol: symbol, side: side, quantity: quantity),
  );
  return result ?? false;
}

class _ConfirmSheet extends ConsumerWidget {
  const _ConfirmSheet({required this.symbol, required this.side, required this.quantity});

  final String symbol;
  final OrderSide side;
  final int quantity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(quoteProvider(symbol));
    final value = quote.price * Decimal.fromInt(quantity);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Confirm ${side.label} order',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: side.color),
            ),
            const SizedBox(height: 16),
            _row('Stock', symbol),
            _row('Quantity', Fmt.quantity(quantity)),
            PriceFlash(price: quote.price, child: _row('Market price (live)', Fmt.inr(quote.price))),
            _row('Estimated value', Fmt.inr(value), bold: true),
            const SizedBox(height: 8),
            const Text(
              'Market order: executes at the last traded price at the moment you confirm.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey('confirm-order'),
              style: FilledButton.styleFrom(
                backgroundColor: side.color,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Confirm ${side.label}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
    child: KeyValueRow(label: label, value: value, bold: bold),
  );
}
