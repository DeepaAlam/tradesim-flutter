import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

enum OrderSide {
  buy('BUY'),
  sell('SELL');

  const OrderSide(this.label);
  final String label;
}

/// An executed (filled) order. Named TradeOrder to avoid clashing with
/// Flutter/Dart types.
@immutable
class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// LTP at the exact moment of submission.
  final Decimal price;
  final DateTime executedAt;

  Decimal get value => price * Decimal.fromInt(quantity);

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'side': side.name,
    'quantity': quantity,
    'price': price.toString(),
    'executedAt': executedAt.toIso8601String(),
  };

  factory TradeOrder.fromJson(Map<String, dynamic> json) => TradeOrder(
    id: json['id'] as String,
    symbol: json['symbol'] as String,
    side: OrderSide.values.byName(json['side'] as String),
    quantity: json['quantity'] as int,
    price: Decimal.parse(json['price'] as String),
    executedAt: DateTime.parse(json['executedAt'] as String),
  );
}
