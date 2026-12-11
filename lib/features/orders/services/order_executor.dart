import 'package:decimal/decimal.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/decimal_math.dart';
import '../../../core/utils/formatters.dart';
import '../../holdings/models/holding.dart';
import '../../portfolio/models/portfolio_state.dart';
import '../models/order.dart';

enum OrderRejection { invalidQuantity, invalidPrice, insufficientFunds, insufficientHoldings }

sealed class OrderResult {
  const OrderResult();
}

class OrderSuccess extends OrderResult {
  const OrderSuccess({required this.state, required this.order});
  final PortfolioState state;
  final TradeOrder order;
}

class OrderFailure extends OrderResult {
  const OrderFailure(this.reason, this.message);
  final OrderRejection reason;
  final String message;
}

/// Pure order-matching logic: (old state + order) -> new state.
///
/// No I/O, no Riverpod, no clock – which makes it trivial to unit test and
/// guarantees all-or-nothing behaviour: on failure the input state is
/// untouched; on success every change is in the returned state.
class OrderExecutor {
  OrderExecutor._();

  /// Average cost is stored to 4 decimals (half-up), like most brokers.
  static const int averageCostScale = 4;

  /// Pre-trade checks shared by the ticket UI (inline errors) and execution.
  static OrderFailure? check({
    required PortfolioState state,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Decimal price,
  }) {
    if (quantity <= 0 || quantity > AppConstants.maxOrderQuantity) {
      return const OrderFailure(OrderRejection.invalidQuantity, 'Enter a valid quantity');
    }
    if (price <= Decimal.zero) {
      return const OrderFailure(OrderRejection.invalidPrice, 'Price unavailable');
    }
    switch (side) {
      case OrderSide.buy:
        final value = price * Decimal.fromInt(quantity);
        if (value > state.walletBalance) {
          return OrderFailure(
            OrderRejection.insufficientFunds,
            'Insufficient balance: need ${Fmt.inr(value)}, available ${Fmt.inr(state.walletBalance)}',
          );
        }
      case OrderSide.sell:
        final owned = state.quantityOf(symbol);
        if (quantity > owned) {
          return OrderFailure(
            OrderRejection.insufficientHoldings,
            owned == 0
                ? 'You don\'t own any $symbol shares'
                : 'You can sell at most ${Fmt.quantity(owned)} $symbol shares',
          );
        }
    }
    return null;
  }

  static OrderResult execute({
    required PortfolioState state,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Decimal price,
    required DateTime at,
    required String orderId,
  }) {
    final failure = check(state: state, symbol: symbol, side: side, quantity: quantity, price: price);
    if (failure != null) return failure;

    final order = TradeOrder(
      id: orderId,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      executedAt: at,
    );
    final value = order.value;
    final holdings = Map<String, Holding>.of(state.holdings);
    final existing = holdings[symbol];

    final Decimal newBalance;
    switch (side) {
      case OrderSide.buy:
        newBalance = state.walletBalance - value;
        if (existing == null) {
          holdings[symbol] = Holding(symbol: symbol, quantity: quantity, averageCost: price);
        } else {
          final totalQty = existing.quantity + quantity;
          holdings[symbol] = existing.copyWith(
            quantity: totalQty,
            averageCost: newAverageCost(
              existingQuantity: existing.quantity,
              existingAverage: existing.averageCost,
              newQuantity: quantity,
              price: price,
            ),
          );
        }
      case OrderSide.sell:
        newBalance = state.walletBalance + value;
        final remaining = existing!.quantity - quantity;
        if (remaining == 0) {
          holdings.remove(symbol); // fully sold -> holding disappears
        } else {
          // Selling does not change the average cost of what remains.
          holdings[symbol] = existing.copyWith(quantity: remaining);
        }
    }

    return OrderSuccess(
      order: order,
      state: PortfolioState(walletBalance: newBalance, holdings: holdings, orders: [order, ...state.orders]),
    );
  }

  /// (Qe × Ae + Qn × P) / (Qe + Qn)
  static Decimal newAverageCost({
    required int existingQuantity,
    required Decimal existingAverage,
    required int newQuantity,
    required Decimal price,
  }) {
    final totalCost =
        Decimal.fromInt(existingQuantity) * existingAverage + Decimal.fromInt(newQuantity) * price;
    return divide(totalCost, Decimal.fromInt(existingQuantity + newQuantity), scale: averageCostScale);
  }
}
