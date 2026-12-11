import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/features/holdings/models/holding.dart';
import 'package:trading_app/features/holdings/models/holding_view.dart';
import 'package:trading_app/features/holdings/providers/holdings_providers.dart';
import 'package:trading_app/features/holdings/services/holdings_calculator.dart';
import 'package:trading_app/features/orders/models/order.dart';
import 'package:trading_app/features/portfolio/providers/portfolio_providers.dart';

import '../helpers/test_helpers.dart';

Decimal d(String s) => Decimal.parse(s);

Holding h(String s, int q, String avg) => Holding(symbol: s, quantity: q, averageCost: d(avg));

void main() {
  group('HoldingView P&L', () {
    test('profit', () {
      final v = HoldingView(holding: h('TCS', 10, '100'), ltp: d('110'));
      expect(v.investedValue, d('1000'));
      expect(v.currentValue, d('1100'));
      expect(v.pnl, d('100'));
      expect(v.pnlPercent, d('10'));
    });

    test('loss with fractional percentage', () {
      final v = HoldingView(holding: h('ITC', 3, '468.90'), ltp: d('455.35'));
      expect(v.pnl, d('-40.65'));
      // -40.65 / 1406.70 × 100 = -2.88974...
      expect(v.pnlPercent, d('-2.8897'));
    });
  });

  group('HoldingsCalculator', () {
    final holdings = [h('TCS', 10, '100'), h('INFY', 5, '200'), h('ITC', 20, '50'), h('LT', 1, '1000')];
    final ltp = {'TCS': d('120'), 'INFY': d('190'), 'ITC': d('50'), 'LT': d('1100')};

    HoldingsData compute(HoldingsSort sort) =>
        HoldingsCalculator.compute(holdings: holdings, ltpOf: (s) => ltp[s]!, sort: sort);

    test('summary equals the sum of rows', () {
      final data = compute(HoldingsSort.pnlDesc);
      expect(data.summary.investedValue, d('4000'));
      expect(data.summary.currentValue, d('4250'));
      expect(data.summary.pnl, d('250'));
      expect(data.summary.pnlPercent, d('6.25'));
      expect(data.summary.pnl, data.rows.fold<Decimal>(Decimal.zero, (a, r) => a + r.pnl));
    });

    test('sorts by P&L desc (default), asc, symbol, current value', () {
      // P&L: TCS +200, LT +100, ITC 0, INFY -50
      expect(compute(HoldingsSort.pnlDesc).rows.map((r) => r.symbol), ['TCS', 'LT', 'ITC', 'INFY']);
      expect(compute(HoldingsSort.pnlAsc).rows.map((r) => r.symbol), ['INFY', 'ITC', 'LT', 'TCS']);
      expect(compute(HoldingsSort.symbol).rows.map((r) => r.symbol), ['INFY', 'ITC', 'LT', 'TCS']);
      // Value: TCS 1200, LT 1100, ITC 1000, INFY 950
      expect(compute(HoldingsSort.currentValue).rows.map((r) => r.symbol), ['TCS', 'LT', 'ITC', 'INFY']);
    });

    test('ties are broken by symbol for a stable order', () {
      final data = HoldingsCalculator.compute(
        holdings: [h('SBIN', 1, '10'), h('AXISBANK', 1, '10')],
        ltpOf: (_) => d('10'),
        sort: HoldingsSort.pnlDesc,
      );
      expect(data.rows.map((r) => r.symbol), ['AXISBANK', 'SBIN']);
    });

    test('zero-quantity holdings are excluded; empty summary is zero', () {
      final data = HoldingsCalculator.compute(
        holdings: [h('TCS', 0, '100')],
        ltpOf: (_) => d('1'),
        sort: HoldingsSort.pnlDesc,
      );
      expect(data.rows, isEmpty);
      expect(data.summary.pnl, Decimal.zero);
      expect(data.summary.pnlPercent, Decimal.zero);
    });
  });

  group('holdingsDataProvider (live)', () {
    test('updates and re-sorts when prices change; sold-out holding disappears', () async {
      final t = await makeContainer();
      final n = t.container.read(portfolioProvider.notifier);
      t.market.setPrice('TCS', d('100'));
      t.market.setPrice('INFY', d('100'));
      n.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
      n.placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 10);
      t.container.listen(holdingsDataProvider, (_, _) {});

      t.market.setPrice('TCS', d('110'));
      t.market.setPrice('INFY', d('105'));
      await pumpEvents();
      var data = t.container.read(holdingsDataProvider);
      expect(data.rows.map((r) => r.symbol), ['TCS', 'INFY']);
      expect(data.summary.pnl, d('150'));

      t.market.setPrice('INFY', d('130')); // INFY overtakes TCS
      await pumpEvents();
      data = t.container.read(holdingsDataProvider);
      expect(data.rows.map((r) => r.symbol), ['INFY', 'TCS']);
      expect(data.summary.currentValue, d('2400'));

      n.placeOrder(symbol: 'INFY', side: OrderSide.sell, quantity: 10);
      data = t.container.read(holdingsDataProvider);
      expect(data.rows.map((r) => r.symbol), ['TCS']);
    });

    test('holdings persist across restart', () async {
      final t = await makeContainer();
      t.market.setPrice('LT', d('3600'));
      t.container.read(portfolioProvider.notifier).placeOrder(symbol: 'LT', side: OrderSide.buy, quantity: 2);
      final saved = t.prefs.getString(StorageKeys.portfolio)!;

      final t2 = await makeContainer(stored: {StorageKeys.portfolio: saved});
      final rows = t2.container.read(holdingsDataProvider).rows;
      expect(rows.single.symbol, 'LT');
      expect(rows.single.holding.averageCost, d('3600'));
    });
  });
}
