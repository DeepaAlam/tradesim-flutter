import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/holdings/models/holding.dart';
import 'package:trading_app/features/orders/models/order.dart';
import 'package:trading_app/features/orders/services/order_executor.dart';
import 'package:trading_app/features/orders/services/ticket_evaluator.dart';
import 'package:trading_app/features/portfolio/models/portfolio_state.dart';

Decimal d(String s) => Decimal.parse(s);

OrderResult run(PortfolioState s, OrderSide side, int qty, String price, {String symbol = 'TCS'}) =>
    OrderExecutor.execute(
      state: s,
      symbol: symbol,
      side: side,
      quantity: qty,
      price: d(price),
      at: DateTime(2026, 1, 1),
      orderId: 'o${s.orders.length + 1}',
    );

PortfolioState ok(OrderResult r) {
  expect(r, isA<OrderSuccess>(), reason: r is OrderFailure ? r.message : null);
  return (r as OrderSuccess).state;
}

void main() {
  final fresh = PortfolioState(walletBalance: d('100000'));

  group('Buy', () {
    test('deducts wallet, creates holding, records order', () {
      final r = run(fresh, OrderSide.buy, 10, '4120.75');
      final s = ok(r);
      expect(s.walletBalance, d('58792.5')); // 100000 - 41207.5
      expect(s.holdings['TCS'], Holding(symbol: 'TCS', quantity: 10, averageCost: d('4120.75')));
      expect(s.orders.single.value, d('41207.5'));
      expect(s.orders.single.side, OrderSide.buy);
      expect((r as OrderSuccess).order.price, d('4120.75'));
    });

    test('average cost: (10×100 + 5×130) / 15 = 110', () {
      var s = ok(run(fresh, OrderSide.buy, 10, '100'));
      s = ok(run(s, OrderSide.buy, 5, '130'));
      expect(s.holdings['TCS']!.quantity, 15);
      expect(s.holdings['TCS']!.averageCost, d('110'));
      expect(s.walletBalance, d('98350'));
      expect(s.orders, hasLength(2));
      expect(s.orders.first.id, 'o2', reason: 'newest first');
    });

    test('average cost is rounded half-up to 4 dp', () {
      var s = ok(run(fresh, OrderSide.buy, 2, '100'));
      s = ok(run(s, OrderSide.buy, 1, '101'));
      expect(s.holdings['TCS']!.averageCost, d('100.3333'));
      expect(
        OrderExecutor.newAverageCost(
          existingQuantity: 1,
          existingAverage: d('100'),
          newQuantity: 2,
          price: d('101'),
        ),
        d('100.6667'),
      );
    });

    test('insufficient balance is rejected and state is untouched', () {
      final r = run(fresh, OrderSide.buy, 25, '4120.75'); // 103018.75 > 100000
      expect(r, isA<OrderFailure>());
      expect((r as OrderFailure).reason, OrderRejection.insufficientFunds);
    });

    test('spending exactly the full balance is allowed', () {
      final s = ok(run(fresh, OrderSide.buy, 100, '1000'));
      expect(s.walletBalance, Decimal.zero);
    });

    test('Decimal arithmetic stays exact', () {
      final s = ok(run(PortfolioState(walletBalance: d('0.3')), OrderSide.buy, 2, '0.1'));
      expect(s.walletBalance, d('0.1')); // with doubles: 0.09999999999999998
    });
  });

  group('Sell', () {
    late PortfolioState owned;
    setUp(() => owned = ok(run(fresh, OrderSide.buy, 10, '100')));

    test('partial sell credits wallet and keeps average cost', () {
      final s = ok(run(owned, OrderSide.sell, 4, '120'));
      expect(s.holdings['TCS']!.quantity, 6);
      expect(s.holdings['TCS']!.averageCost, d('100'));
      expect(s.walletBalance, d('99480')); // 99000 + 480
    });

    test('selling everything removes the holding', () {
      final s = ok(run(owned, OrderSide.sell, 10, '90'));
      expect(s.holdings.containsKey('TCS'), isFalse);
      expect(s.walletBalance, d('99900'));
      expect(s.orders.first.side, OrderSide.sell);
    });

    test('cannot sell more than owned', () {
      final r = run(owned, OrderSide.sell, 11, '100') as OrderFailure;
      expect(r.reason, OrderRejection.insufficientHoldings);
      expect(r.message, contains('at most 10'));
    });

    test('cannot sell a stock you do not own', () {
      final r = run(owned, OrderSide.sell, 1, '100', symbol: 'INFY') as OrderFailure;
      expect(r.reason, OrderRejection.insufficientHoldings);
    });
  });

  test('invalid quantities are rejected by the executor too', () {
    for (final q in [0, -1, 100001]) {
      final r = run(fresh, OrderSide.buy, q, '10');
      expect((r as OrderFailure).reason, OrderRejection.invalidQuantity, reason: '$q');
    }
  });

  group('Ticket evaluation (inline validation)', () {
    test('computes order value from the live LTP', () {
      final e = evaluateTicket(
        quantityInput: '3',
        symbol: 'TCS',
        side: OrderSide.buy,
        ltp: d('100.05'),
        portfolio: fresh,
      );
      expect(e.orderValue, d('300.15'));
      expect(e.canSubmit, isTrue);
    });

    test('flags insufficient funds before submission', () {
      final e = evaluateTicket(
        quantityInput: '1000',
        symbol: 'TCS',
        side: OrderSide.buy,
        ltp: d('4120.75'),
        portfolio: fresh,
      );
      expect(e.failure?.reason, OrderRejection.insufficientFunds);
      expect(e.canSubmit, isFalse);
    });

    test('quantity errors take precedence and have no order value', () {
      final e = evaluateTicket(
        quantityInput: '1.5',
        symbol: 'TCS',
        side: OrderSide.buy,
        ltp: d('10'),
        portfolio: fresh,
      );
      expect(e.quantity.error, contains('whole'));
      expect(e.orderValue, isNull);
      expect(e.canSubmit, isFalse);
    });
  });
}
