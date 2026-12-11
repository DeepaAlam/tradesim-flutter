import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../holdings/models/holding.dart';
import '../../orders/models/order.dart';

/// Wallet + holdings + order history in ONE immutable object.
///
/// Keeping them together means an order is applied by swapping a single
/// value (in memory) and writing a single key (on disk), so the wallet can
/// never be debited without the holding being created, or vice versa.
@immutable
class PortfolioState {
  PortfolioState({
    required this.walletBalance,
    Map<String, Holding> holdings = const {},
    List<TradeOrder> orders = const [],
  }) : holdings = Map.unmodifiable(holdings),
       orders = List.unmodifiable(orders);

  factory PortfolioState.initial() => PortfolioState(walletBalance: AppConstants.initialWalletBalance);

  final Decimal walletBalance;

  /// Keyed by symbol. A holding with quantity 0 is never stored.
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<TradeOrder> orders;

  int quantityOf(String symbol) => holdings[symbol]?.quantity ?? 0;

  TradeOrder? orderById(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  PortfolioState copyWith({
    Decimal? walletBalance,
    Map<String, Holding>? holdings,
    List<TradeOrder>? orders,
  }) => PortfolioState(
    walletBalance: walletBalance ?? this.walletBalance,
    holdings: holdings ?? this.holdings,
    orders: orders ?? this.orders,
  );

  Map<String, dynamic> toJson() => {
    'walletBalance': walletBalance.toString(),
    'holdings': holdings.values.map((h) => h.toJson()).toList(),
    'orders': orders.map((o) => o.toJson()).toList(),
  };

  factory PortfolioState.fromJson(Map<String, dynamic> json) {
    final holdings = <String, Holding>{};
    for (final raw in (json['holdings'] as List)) {
      final h = Holding.fromJson(Map<String, dynamic>.from(raw as Map));
      if (h.quantity > 0) holdings[h.symbol] = h;
    }
    return PortfolioState(
      walletBalance: Decimal.parse(json['walletBalance'] as String),
      holdings: holdings,
      orders: [
        for (final raw in (json['orders'] as List))
          TradeOrder.fromJson(Map<String, dynamic>.from(raw as Map)),
      ],
    );
  }
}
