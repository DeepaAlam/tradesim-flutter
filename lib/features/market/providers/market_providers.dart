import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/market_mode.dart';
import '../models/stock_quote.dart';
import '../services/market_data_service.dart';

/// The one and only market feed. Not auto-disposed: it starts once when the
/// app first needs prices and keeps running across all navigation.
final marketDataServiceProvider = Provider<MarketDataService>((ref) {
  final service = MarketDataService()..start();
  ref.onDispose(service.dispose);
  return service;
});

/// All quotes, updated once per feed tick through a *single* stream
/// subscription. Widgets should not watch this directly – use
/// [quoteProvider] so only the affected row rebuilds.
class MarketQuotesNotifier extends Notifier<Map<String, StockQuote>> {
  @override
  Map<String, StockQuote> build() {
    final service = ref.watch(marketDataServiceProvider);
    final sub = service.updates.listen((update) => state = update.quotes);
    ref.onDispose(sub.cancel);
    return service.quotes;
  }
}

final marketQuotesProvider = NotifierProvider<MarketQuotesNotifier, Map<String, StockQuote>>(
  MarketQuotesNotifier.new,
);

/// Per-symbol selector. Because untouched stocks keep the *same* StockQuote
/// instance, `select` only notifies when this particular symbol ticks.
/// Auto-disposed: removing a row from the UI removes its subscription.
final quoteProvider = Provider.autoDispose.family<StockQuote, String>((ref, symbol) {
  return ref.watch(
    marketQuotesProvider.select((quotes) {
      final q = quotes[symbol];
      if (q == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown stock');
      return q;
    }),
  );
});

/// Advancers / decliners / unchanged. A record compares by value, so widgets
/// rebuild only when the counts actually change.
final marketBreadthProvider = Provider.autoDispose<({int up, int down, int flat})>((ref) {
  final quotes = ref.watch(marketQuotesProvider);
  var up = 0, down = 0, flat = 0;
  for (final q in quotes.values) {
    final c = q.change.sign;
    if (c > 0) {
      up++;
    } else if (c < 0) {
      down++;
    } else {
      flat++;
    }
  }
  return (up: up, down: down, flat: flat);
});

class MarketModeNotifier extends Notifier<MarketMode> {
  @override
  MarketMode build() => ref.watch(marketDataServiceProvider).mode;

  void setMode(MarketMode mode) {
    ref.read(marketDataServiceProvider).setMode(mode);
    state = mode;
  }
}

final marketModeProvider = NotifierProvider<MarketModeNotifier, MarketMode>(MarketModeNotifier.new);
