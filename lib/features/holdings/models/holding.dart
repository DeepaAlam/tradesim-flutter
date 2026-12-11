import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class Holding {
  const Holding({required this.symbol, required this.quantity, required this.averageCost});

  final String symbol;
  final int quantity;

  /// Weighted average purchase price (stored to 4 decimal places).
  final Decimal averageCost;

  Decimal get investedValue => averageCost * Decimal.fromInt(quantity);

  Holding copyWith({int? quantity, Decimal? averageCost}) => Holding(
    symbol: symbol,
    quantity: quantity ?? this.quantity,
    averageCost: averageCost ?? this.averageCost,
  );

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'quantity': quantity,
    'averageCost': averageCost.toString(), // string keeps exact precision
  };

  factory Holding.fromJson(Map<String, dynamic> json) => Holding(
    symbol: json['symbol'] as String,
    quantity: json['quantity'] as int,
    averageCost: Decimal.parse(json['averageCost'] as String),
  );

  @override
  bool operator ==(Object other) =>
      other is Holding &&
      other.symbol == symbol &&
      other.quantity == quantity &&
      other.averageCost == averageCost;

  @override
  int get hashCode => Object.hash(symbol, quantity, averageCost);
}
