import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/stock_catalog.dart';
import 'package:trading_app/features/market/models/market_mode.dart';
import 'package:trading_app/features/market/models/stock_quote.dart';
import 'package:trading_app/features/market/providers/market_providers.dart';
import 'package:trading_app/features/market/services/market_data_service.dart';

import '../helpers/test_helpers.dart';

Decimal d(String s) => Decimal.parse(s);

void main() {
  group('MarketDataService', () {
    test('starts with all 10 catalog stocks at their initial prices', () {
      final m = testMarket();
      expect(m.quotes.keys, StockCatalog.stocks.map((s) => s.symbol));
      for (final s in StockCatalog.stocks) {
        final q = m.quoteOf(s.symbol);
        expect(q.price, s.initialPriceDecimal);
        expect(q.change, Decimal.zero);
        expect(q.changePercent, Decimal.zero);
      }
    });

    test('tick generates a new price for every stock in stress mode', () {
      final m = testMarket(mode: MarketMode.stress);
      final before = Map.of(m.quotes);
      m.tick();
      for (final symbol in before.keys) {
        final q = m.quoteOf(symbol);
        expect(q.price, isNot(before[symbol]!.price), reason: symbol);
        expect(q.previousPrice, before[symbol]!.price);
        // Always on the ₹0.05 tick grid.
        expect((q.price * Decimal.fromInt(20)).isInteger, isTrue, reason: '${q.price}');
      }
      expect(m.priceUpdateCount, 10);
    });

    test('absolute and percentage change are computed against the initial price', () {
      final m = testMarket();
      m.setPrice('TCS', d('4326.79')); // open 4120.75
      final q = m.quoteOf('TCS');
      expect(q.change, d('206.04'));
      // 206.04 / 4120.75 * 100 = 5.00006... -> 4 dp
      expect(q.changePercent, d('5.0001'));
      expect(q.lastMove, PriceDirection.up);

      m.setPrice('TCS', d('4000'));
      expect(m.quoteOf('TCS').change, d('-120.75'));
      expect(m.quoteOf('TCS').lastMove, PriceDirection.down);
    });

    test('emits ONE batched update per tick listing the changed symbols', () async {
      final m = testMarket(mode: MarketMode.stress);
      final events = <MarketUpdate>[];
      final sub = m.updates.listen(events.add);
      m.tick();
      m.tick();
      await Future<void>.delayed(Duration.zero);
      expect(events, hasLength(2));
      expect(events.first.changed, hasLength(10));
      await sub.cancel();
    });

    test('unchanged stocks keep the same StockQuote instance', () {
      final m = testMarket();
      final infyBefore = m.quoteOf('INFY');
      m.setPrice('TCS', d('4200'));
      expect(identical(m.quoteOf('INFY'), infyBefore), isTrue);
    });

    test('multiple subscribers receive identical snapshots', () async {
      final m = testMarket();
      final a = <MarketUpdate>[], b = <MarketUpdate>[];
      final s1 = m.updates.listen(a.add);
      final s2 = m.updates.listen(b.add);
      for (var i = 0; i < 20; i++) {
        m.tick();
      }
      await Future<void>.delayed(Duration.zero);
      expect(a.length, b.length);
      for (var i = 0; i < a.length; i++) {
        expect(identical(a[i].quotes, b[i].quotes), isTrue);
      }
      expect(identical(a.last.quotes, m.quotes), isTrue);
      await s1.cancel();
      await s2.cancel();
    });

    test('stress mode delivers >= 5 ticks/sec per stock (>= 50/sec overall)', () async {
      final m = testMarket(mode: MarketMode.stress);
      expect(MarketMode.stress.ticksPerSecondPerStock, greaterThanOrEqualTo(5));
      var events = 0;
      final sub = m.updates.listen((_) => events++);
      m.start();
      await Future<void>.delayed(const Duration(milliseconds: 1050));
      m.stop();
      await sub.cancel();
      expect(events, greaterThanOrEqualTo(8), reason: 'timer ticks in ~1s');
      expect(m.priceUpdateCount, greaterThanOrEqualTo(50));
    });

    test('10,000 high-frequency ticks keep prices valid and consistent', () {
      final m = testMarket(mode: MarketMode.stress);
      for (var i = 0; i < 10000; i++) {
        m.tick();
      }
      for (final q in m.quotes.values) {
        expect(q.price > Decimal.zero, isTrue);
        expect(q.change, q.price - q.openPrice);
      }
      expect(m.priceUpdateCount, 100000);
    });

    test('setMode restarts the single timer; dispose stops and closes', () async {
      final m = testMarket(mode: MarketMode.normal);
      m.start();
      m.setMode(MarketMode.stress);
      expect(m.isRunning, isTrue);
      expect(m.mode, MarketMode.stress);
      final done = Completer<void>();
      m.updates.listen(null, onDone: done.complete);
      m.dispose();
      expect(m.isRunning, isFalse);
      await done.future; // stream closed
      m.tick(); // no-op after dispose, must not throw
    });
  });

  group('market providers', () {
    test('quoteProvider notifies only for its own symbol', () async {
      final h = await makeContainer();
      var relianceNotifications = 0, tcsNotifications = 0;
      h.container.listen(quoteProvider('RELIANCE'), (_, _) => relianceNotifications++);
      h.container.listen(quoteProvider('TCS'), (_, _) => tcsNotifications++);

      h.market.setPrice('TCS', d('4200'));
      await pumpEvents();
      expect(tcsNotifications, 1);
      expect(relianceNotifications, 0);
      expect(h.container.read(quoteProvider('TCS')).price, d('4200'));
    });

    test('all consumers read the same price from the single feed', () async {
      final h = await makeContainer();
      h.container.listen(quoteProvider('ITC'), (_, _) {});
      h.market.tick();
      await pumpEvents();
      final viaProvider = h.container.read(quoteProvider('ITC')).price;
      final viaAll = h.container.read(marketQuotesProvider)['ITC']!.price;
      expect(viaProvider, h.market.quoteOf('ITC').price);
      expect(viaAll, viaProvider);
    });

    test('market mode provider switches the service mode', () async {
      final h = await makeContainer(market: testMarket(mode: MarketMode.normal));
      h.container.read(marketModeProvider.notifier).setMode(MarketMode.stress);
      expect(h.market.mode, MarketMode.stress);
      expect(h.container.read(marketModeProvider), MarketMode.stress);
    });
  });
}
