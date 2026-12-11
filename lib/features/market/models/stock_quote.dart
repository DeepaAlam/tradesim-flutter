import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/decimal_math.dart';

enum PriceDirection { up, down, flat }

/// Immutable snapshot of one stock's live price.
///
/// A new instance is created only when that stock ticks, so Riverpod
/// selectors can use identity (`==` is not overridden) to know whether a
/// particular row needs to rebuild.
@immutable
class StockQuote {
  StockQuote({
    required this.symbol,
    required this.name,
    required this.openPrice,
    required this.price,
    required this.previousPrice,
    required this.updatedAt,
  });

  factory StockQuote.initial({
    required String symbol,
    required String name,
    required Decimal price,
    required DateTime at,
  }) => StockQuote(
    symbol: symbol,
    name: name,
    openPrice: price,
    price: price,
    previousPrice: price,
    updatedAt: at,
  );

  final String symbol;
  final String name;

  /// Initial (session reference) price. Day change is measured against it.
  final Decimal openPrice;

  /// Last traded price (LTP).
  final Decimal price;

  /// LTP before the most recent tick – used for the up/down flash.
  final Decimal previousPrice;

  final DateTime updatedAt;

  /// Absolute change vs the initial price.
  late final Decimal change = price - openPrice;

  /// Percentage change vs the initial price.
  late final Decimal changePercent = percentOf(change, openPrice);

  PriceDirection get lastMove {
    final c = price.compareTo(previousPrice);
    if (c > 0) return PriceDirection.up;
    if (c < 0) return PriceDirection.down;
    return PriceDirection.flat;
  }

  /// Returns the quote after a new trade at [newPrice].
  StockQuote tick(Decimal newPrice, DateTime at) => StockQuote(
    symbol: symbol,
    name: name,
    openPrice: openPrice,
    price: newPrice,
    previousPrice: price,
    updatedAt: at,
  );

  @override
  String toString() => 'StockQuote($symbol, $price)';
}
