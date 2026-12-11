import 'dart:async';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/stock_catalog.dart';
import '../models/market_mode.dart';
import '../models/stock_quote.dart';

/// One batch of price changes produced by a single feed tick.
@immutable
class MarketUpdate {
  const MarketUpdate({required this.quotes, required this.changed});

  /// Full, unmodifiable snapshot of every stock after this tick.
  final Map<String, StockQuote> quotes;

  /// Symbols whose price changed in this tick.
  final Set<String> changed;
}

/// The single source of truth for market prices.
///
/// * Owns exactly one [Timer] and one broadcast [StreamController].
/// * Every screen reads prices from here (through Riverpod) – no screen ever
///   creates its own feed.
/// * Each timer tick updates many stocks but emits **one** [MarketUpdate],
///   so listeners do one state update per tick instead of one per stock.
/// * Prices are [Decimal] and always move in multiples of the ₹0.05 tick size.
class MarketDataService {
  MarketDataService({
    List<StockInfo> catalog = StockCatalog.stocks,
    Random? random,
    DateTime Function()? clock,
    this._mode = MarketMode.normal,
  }) : _random = random ?? Random(),
       _clock = clock ?? DateTime.now {
    final now = _clock();
    _quotes = Map.unmodifiable({
      for (final s in catalog)
        s.symbol: StockQuote.initial(symbol: s.symbol, name: s.name, price: s.initialPriceDecimal, at: now),
    });
  }

  final Random _random;
  final DateTime Function() _clock;
  final StreamController<MarketUpdate> _controller = StreamController<MarketUpdate>.broadcast();

  late Map<String, StockQuote> _quotes;
  MarketMode _mode;
  Timer? _timer;
  int _priceUpdates = 0;
  bool _disposed = false;

  /// Pulls prices back towards their opening level so long stress runs
  /// don't drift to unrealistic values.
  static const double _meanReversion = 0.005;

  Stream<MarketUpdate> get updates => _controller.stream;

  /// Latest snapshot of all quotes (unmodifiable, in catalog order).
  Map<String, StockQuote> get quotes => _quotes;

  MarketMode get mode => _mode;

  bool get isRunning => _timer?.isActive ?? false;

  /// Total individual stock price updates since creation (for the
  /// ticks/sec meter).
  int get priceUpdateCount => _priceUpdates;

  StockQuote quoteOf(String symbol) {
    final q = _quotes[symbol];
    if (q == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown stock');
    return q;
  }

  void start() {
    if (_disposed || isRunning) return;
    _timer = Timer.periodic(_mode.tickInterval, (_) => tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Switches frequency/volatility. Restarts the one timer if it was running.
  void setMode(MarketMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    if (isRunning) {
      stop();
      start();
    }
  }

  /// Generates one round of price updates. Called by the timer; public so
  /// tests can drive the feed deterministically.
  void tick() {
    if (_disposed) return;
    final now = _clock();
    final changed = <String, StockQuote>{};
    for (final quote in _quotes.values) {
      if (_random.nextDouble() >= _mode.updateProbability) continue;
      changed[quote.symbol] = quote.tick(_nextPrice(quote), now);
    }
    _publish(changed);
  }

  /// Forces a price (tests/demo). Still flows through the same stream so all
  /// consumers stay consistent.
  @visibleForTesting
  void setPrice(String symbol, Decimal price) {
    final quote = quoteOf(symbol);
    _publish({symbol: quote.tick(price, _clock())});
  }

  void _publish(Map<String, StockQuote> changed) {
    if (changed.isEmpty || _disposed) return;
    _quotes = Map.unmodifiable({..._quotes, ...changed});
    _priceUpdates += changed.length;
    _controller.add(MarketUpdate(quotes: _quotes, changed: changed.keys.toSet()));
  }

  /// Random walk with slight mean reversion, rounded to whole ₹0.05 steps.
  /// Randomness uses doubles only to pick the number of steps; the price
  /// itself is always computed with Decimal.
  Decimal _nextPrice(StockQuote quote) {
    final price = quote.price.toDouble();
    final open = quote.openPrice.toDouble();
    final drift = -_meanReversion * (price - open) / open;
    final pctMove = _gaussian() * _mode.volatility + drift;
    final tick = AppConstants.tickSize;
    var steps = (price * pctMove / tick.toDouble()).round();
    if (steps == 0) steps = _random.nextBool() ? 1 : -1; // every tick moves
    final next = quote.price + tick * Decimal.fromInt(steps);
    return next < tick ? tick : next;
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1]
    final u2 = _random.nextDouble();
    return sqrt(-2.0 * log(u1)) * cos(2 * pi * u2);
  }

  void dispose() {
    if (_disposed) return;
    stop();
    _disposed = true;
    _controller.close();
  }
}
