import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/features/orders/models/order.dart';
import 'package:trading_app/features/orders/services/order_executor.dart';
import 'package:trading_app/features/portfolio/providers/portfolio_providers.dart';

import '../helpers/test_helpers.dart';

Decimal d(String s) => Decimal.parse(s);

void main() {
  test('fresh install starts with ₹10,00,000 and nothing else', () async {
    final h = await makeContainer();
    final s = h.container.read(portfolioProvider);
    expect(s.walletBalance, AppConstants.initialWalletBalance);
    expect(s.holdings, isEmpty);
    expect(s.orders, isEmpty);
  });

  test('order executes at the LTP at submission time, not when the ticket opened', () async {
    final h = await makeContainer();
    h.market.setPrice('INFY', d('1800'));
    final priceWhenTicketOpened = h.market.quoteOf('INFY').price;

    // Market moves while the user is typing.
    h.market.setPrice('INFY', d('1812.35'));

    final r =
        h.container
                .read(portfolioProvider.notifier)
                .placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 10)
            as OrderSuccess;
    expect(priceWhenTicketOpened, d('1800'));
    expect(r.order.price, d('1812.35'));
    expect(h.container.read(portfolioProvider).walletBalance, d('1000000') - d('18123.5'));
  });

  test('a price rise after review can turn a valid buy into a rejected one', () async {
    final h = await makeContainer();
    h.market.setPrice('TCS', d('4000'));
    // 250 × 4000 = exactly ₹10L: valid at review time.
    h.market.setPrice('TCS', d('4000.05'));
    final r = h.container
        .read(portfolioProvider.notifier)
        .placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 250);
    expect(r, isA<OrderFailure>());
    final s = h.container.read(portfolioProvider);
    expect(s.walletBalance, d('1000000'), reason: 'no partial update');
    expect(s.holdings, isEmpty);
    expect(s.orders, isEmpty);
  });

  test('wallet, holdings and orders persist and restore together', () async {
    final h = await makeContainer();
    final n = h.container.read(portfolioProvider.notifier);
    h.market.setPrice('SBIN', d('800'));
    n.placeOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 10);
    h.market.setPrice('SBIN', d('820'));
    n.placeOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 10);
    n.placeOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 5);
    final before = h.container.read(portfolioProvider);
    final saved = h.prefs.getString(StorageKeys.portfolio)!;

    final h2 = await makeContainer(stored: {StorageKeys.portfolio: saved});
    final after = h2.container.read(portfolioProvider);
    expect(after.walletBalance, before.walletBalance);
    expect(after.walletBalance, d('1000000') - d('8000') - d('8200') + d('4100'));
    expect(after.holdings['SBIN']!.quantity, 15);
    expect(after.holdings['SBIN']!.averageCost, d('810'));
    expect(after.orders.map((o) => o.id), before.orders.map((o) => o.id));
    expect(after.orders.first.side, OrderSide.sell);
  });

  test('corrupted portfolio data falls back to a fresh wallet', () async {
    final h = await makeContainer(stored: {StorageKeys.portfolio: '{"walletBalance": 12'});
    expect(h.container.read(portfolioProvider).walletBalance, AppConstants.initialWalletBalance);
    expect(h.prefs.getString('${StorageKeys.portfolio}_corrupt'), isNotNull);
  });

  test('reset restores the initial wallet', () async {
    final h = await makeContainer();
    final n = h.container.read(portfolioProvider.notifier);
    n.placeOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 1);
    n.reset();
    expect(h.container.read(portfolioProvider).orders, isEmpty);
    expect(h.container.read(portfolioProvider).walletBalance, AppConstants.initialWalletBalance);
  });
}
