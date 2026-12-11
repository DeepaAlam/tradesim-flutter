import 'package:decimal/decimal.dart';

import '../../portfolio/models/portfolio_state.dart';
import '../models/order.dart';
import 'order_executor.dart';
import 'quantity_parser.dart';

/// Live validation of the order ticket (what the user sees *before*
/// submitting). Execution re-validates with the latest price anyway.
class TicketEvaluation {
  const TicketEvaluation({required this.quantity, this.orderValue, this.failure});

  final QuantityParseResult quantity;

  /// Quantity × current LTP, when the quantity is valid.
  final Decimal? orderValue;

  /// Balance / holdings problem, when the quantity is valid.
  final OrderFailure? failure;

  bool get canSubmit => quantity.isValid && failure == null;
}

TicketEvaluation evaluateTicket({
  required String quantityInput,
  required String symbol,
  required OrderSide side,
  required Decimal ltp,
  required PortfolioState portfolio,
}) {
  final parsed = QuantityParser.parse(quantityInput);
  final qty = parsed.quantity;
  if (qty == null) return TicketEvaluation(quantity: parsed);
  return TicketEvaluation(
    quantity: parsed,
    orderValue: ltp * Decimal.fromInt(qty),
    failure: OrderExecutor.check(state: portfolio, symbol: symbol, side: side, quantity: qty, price: ltp),
  );
}
