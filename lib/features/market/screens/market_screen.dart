import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/stock_catalog.dart';
import '../../../routing/routes.dart';
import '../widgets/market_status_bar.dart';
import '../widgets/quote_row.dart';

/// Market overview: all 10 stocks streaming live.
///
/// The list itself is static (the catalog never changes), so this screen
/// never rebuilds on ticks – each [QuoteRow] rebuilds independently.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const stocks = StockCatalog.stocks;
    return Scaffold(
      appBar: AppBar(title: const Text('Market')),
      body: CustomScrollView(
        slivers: [
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            sliver: SliverToBoxAdapter(child: MarketStatusBar()),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
            sliver: SliverToBoxAdapter(
              child: Text(
                'NIFTY LEADERS',
                style: TextStyle(fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: stocks.length,
            itemBuilder: (context, i) {
              final symbol = stocks[i].symbol;
              return QuoteRow(
                key: ValueKey(symbol),
                symbol: symbol,
                onTap: () => context.push(Routes.trade(symbol: symbol)),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}
