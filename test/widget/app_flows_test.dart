import 'dart:convert';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/constants/stock_catalog.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/features/market/models/market_mode.dart';
import 'package:trading_app/features/market/providers/market_providers.dart';
import 'package:trading_app/features/market/services/market_data_service.dart';
import 'package:trading_app/providers/app_providers.dart';

Decimal d(String s) => Decimal.parse(s);

/// Pumps the real app with mocked storage and a deterministic, stopped feed.
Future<MarketDataService> pumpApp(WidgetTester tester, {Map<String, Object> stored = const {}}) async {
  tester.view.physicalSize = const Size(1290, 4200); // 430 × 1400 logical
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final market = MarketDataService(random: Random(7), mode: MarketMode.normal);
  addTearDown(market.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        marketDataServiceProvider.overrideWithValue(market),
      ],
      child: const TradingApp(),
    ),
  );
  await tester.pumpAndSettle();
  return market;
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pumpAndSettle();
}

final _marketTab = find.byIcon(Icons.candlestick_chart_outlined);
final _watchlistTab = find.byIcon(Icons.bookmark_border);
final _holdingsTab = find.byIcon(Icons.pie_chart_outline);

void main() {
  testWidgets('Market shows all 10 stocks and reflects live ticks', (tester) async {
    final market = await pumpApp(tester);
    for (final s in StockCatalog.stocks) {
      expect(find.byKey(ValueKey('ltp-${s.symbol}')), findsOneWidget, reason: s.symbol);
    }
    expect(find.text('₹4,120.75'), findsOneWidget);

    market.setPrice('TCS', d('4200'));
    await settle(tester);
    expect(find.text('₹4,200.00'), findsOneWidget);
    expect(find.text('+79.25 (+1.92%)'), findsOneWidget);

    // A full stress tick updates every row.
    market.setMode(MarketMode.stress);
    market.tick();
    await settle(tester);
    for (final q in market.quotes.values) {
      final text = tester.widget<Text>(find.byKey(ValueKey('ltp-${q.symbol}'))).data!;
      expect(text, '₹${Fmt.price(q.price)}', reason: q.symbol);
    }
  });

  testWidgets('Watchlist: add, duplicate prevention, remove, create, validate', (tester) async {
    await pumpApp(tester);
    await tester.tap(_watchlistTab);
    await settle(tester);

    // Default list has RELIANCE, TCS, HDFCBANK, INFY.
    expect(find.byKey(const ValueKey('ltp-TCS')), findsOneWidget);
    expect(find.byKey(const ValueKey('ltp-ITC')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('add-stock-fab')));
    await settle(tester);
    // Already-added stock is disabled in the picker.
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('pick-TCS'))).enabled, isFalse);
    await tester.tap(find.byKey(const ValueKey('pick-ITC')));
    await settle(tester);
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('pick-ITC'))).enabled, isFalse);
    await tester.tapAt(const Offset(20, 20)); // dismiss sheet
    await settle(tester);
    expect(find.byKey(const ValueKey('ltp-ITC')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remove-ITC')));
    await settle(tester);
    expect(find.byKey(const ValueKey('ltp-ITC')), findsNothing);
    expect(find.text('Undo'), findsOneWidget);

    // Create a new watchlist.
    await tester.tap(find.byTooltip('New watchlist'));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('watchlist-name-field')), 'Banking');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('Banking (0)'), findsOneWidget);
    expect(find.text('Banking is empty'), findsOneWidget);

    // Duplicate names are rejected inline.
    await tester.tap(find.byTooltip('New watchlist'));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('watchlist-name-field')), 'banking');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('A watchlist with this name already exists'), findsOneWidget);
  });

  testWidgets('Buy flow executes at the LTP at confirmation time', (tester) async {
    final market = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('ltp-RELIANCE')));
    await settle(tester);
    expect(find.text('Buy RELIANCE'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('qty-field')), '10');
    await settle(tester);
    expect(find.text('₹29,455.00'), findsOneWidget); // 10 × 2945.50

    await tester.tap(find.byKey(const ValueKey('review-order')));
    await settle(tester);
    expect(find.text('Confirm BUY order'), findsOneWidget);

    // Price moves while the confirmation sheet is open.
    market.setPrice('RELIANCE', d('3000'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('confirm-order')));
    await settle(tester);

    expect(find.text('Order executed'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('executed-price'))).data, '₹3,000.00');
    expect(find.text('₹9,70,000.00'), findsOneWidget); // wallet after

    await tester.tap(find.text('View holdings'));
    await settle(tester);
    expect(find.byKey(const ValueKey('holding-RELIANCE')), findsOneWidget);
  });

  testWidgets('Ticket shows inline validation errors', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('ltp-RELIANCE')));
    await settle(tester);
    final qty = find.byKey(const ValueKey('qty-field'));

    await tester.tap(find.byKey(const ValueKey('review-order')));
    await settle(tester);
    expect(find.text('Enter a quantity'), findsOneWidget);

    for (final (input, message) in [
      ('2.5', 'Quantity must be a whole number'),
      ('0', 'Quantity must be at least 1'),
      ('-3', 'Quantity cannot be negative'),
    ]) {
      await tester.enterText(qty, input);
      await settle(tester);
      expect(find.text(message), findsOneWidget, reason: input);
    }

    await tester.enterText(qty, '1000'); // ₹29.45L > ₹10L
    await settle(tester);
    expect(find.textContaining('Insufficient balance'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('review-order'))).onPressed, isNull);

    await tester.tap(find.text('SELL'));
    await tester.enterText(qty, '1');
    await settle(tester);
    expect(find.text("You don't own any RELIANCE shares"), findsOneWidget);
  });

  testWidgets('Holdings: restored portfolio, live P&L summary, sorting, tap to sell', (tester) async {
    final stored = {
      StorageKeys.portfolio: jsonEncode({
        'walletBalance': '910000',
        'holdings': [
          {'symbol': 'TCS', 'quantity': 10, 'averageCost': '4000'},
          {'symbol': 'ITC', 'quantity': 100, 'averageCost': '500'},
        ],
        'orders': [],
      }),
    };
    final market = await pumpApp(tester, stored: stored);
    await tester.tap(_holdingsTab);
    await settle(tester);

    // TCS: +1,207.50 ; ITC: 46,890 - 50,000 = -3,110 ; total -1,902.50
    expect(find.text('-₹1,902.50 (-2.11%)'), findsOneWidget);
    double top(String s) => tester.getTopLeft(find.byKey(ValueKey('holding-$s'))).dy;
    expect(top('TCS') < top('ITC'), isTrue, reason: 'default P&L high→low');

    // Live update moves the summary and can flip the sort order.
    market.setPrice('ITC', d('600')); // ITC P&L +10,000
    await settle(tester);
    expect(find.text('+₹11,207.50 (+12.45%)'), findsOneWidget);
    expect(top('ITC') < top('TCS'), isTrue);

    await tester.tap(find.byKey(const ValueKey('sort-menu')));
    await settle(tester);
    await tester.tap(find.text('P&L: low to high').last);
    await settle(tester);
    expect(top('TCS') < top('ITC'), isTrue);

    await tester.tap(find.byKey(const ValueKey('holding-TCS')));
    await settle(tester);
    expect(find.text('Sell TCS'), findsOneWidget);
  });

  testWidgets('Empty states and restart restoration of watchlists', (tester) async {
    final stored = {
      StorageKeys.watchlists: jsonEncode({
        'selectedId': 'w2',
        'watchlists': [
          {
            'id': 'w1',
            'name': 'Tech',
            'symbols': ['TCS', 'INFY'],
          },
          {
            'id': 'w2',
            'name': 'Banks',
            'symbols': ['AXISBANK', 'SBIN', 'HDFCBANK'],
          },
        ],
      }),
    };
    await pumpApp(tester, stored: stored);
    await tester.tap(_holdingsTab);
    await settle(tester);
    expect(find.text('No holdings yet'), findsOneWidget);

    await tester.tap(_watchlistTab);
    await settle(tester);
    expect(find.text('Banks (3)'), findsOneWidget);
    double top(String s) => tester.getTopLeft(find.byKey(ValueKey('ltp-$s'))).dy;
    expect(top('AXISBANK') < top('SBIN') && top('SBIN') < top('HDFCBANK'), isTrue);

    await tester.tap(_marketTab);
    await settle(tester);
    expect(find.text('Market'), findsWidgets);
  });
}
