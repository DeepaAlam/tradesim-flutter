import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../market/models/stock_quote.dart';
import '../../market/providers/market_providers.dart';
import '../../portfolio/providers/portfolio_providers.dart';
import '../models/holding_view.dart';
import '../services/holdings_calculator.dart';

class HoldingsSortNotifier extends Notifier<HoldingsSort> {
  @override
  HoldingsSort build() => HoldingsSort.pnlDesc; // default per spec

  void set(HoldingsSort sort) => state = sort;
}

final holdingsSortProvider = NotifierProvider<HoldingsSortNotifier, HoldingsSort>(HoldingsSortNotifier.new);

/// The quotes of held stocks only. Equality is by quote identity, so a tick
/// on a stock you don't own does not trigger any holdings recalculation.
@immutable
class _HeldQuotes {
  const _HeldQuotes(this.quotes);
  final List<StockQuote> quotes;

  @override
  bool operator ==(Object other) {
    if (other is! _HeldQuotes || other.quotes.length != quotes.length) return false;
    for (var i = 0; i < quotes.length; i++) {
      if (!identical(other.quotes[i], quotes[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(quotes.map(identityHashCode));
}

/// Rows + summary computed together from one consistent price snapshot.
final holdingsDataProvider = Provider.autoDispose<HoldingsData>((ref) {
  final holdings = ref.watch(portfolioProvider.select((s) => s.holdings));
  final sort = ref.watch(holdingsSortProvider);
  final symbols = holdings.keys.toList(growable: false);
  final held = ref.watch(
    marketQuotesProvider.select((all) => _HeldQuotes([for (final s in symbols) all[s]!])),
  );
  final ltpBySymbol = {for (final q in held.quotes) q.symbol: q.price};
  return HoldingsCalculator.compute(holdings: holdings.values, ltpOf: (s) => ltpBySymbol[s]!, sort: sort);
});
