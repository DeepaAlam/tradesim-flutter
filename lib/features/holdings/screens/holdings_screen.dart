import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../routing/routes.dart';
import '../../orders/models/order.dart';
import '../models/holding_view.dart';
import '../providers/holdings_providers.dart';
import '../widgets/holding_row.dart';
import '../widgets/holdings_summary_card.dart';

class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(holdingsDataProvider);
    final sort = ref.watch(holdingsSortProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          PopupMenuButton<HoldingsSort>(
            key: const ValueKey('sort-menu'),
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: sort,
            onSelected: (s) => ref.read(holdingsSortProvider.notifier).set(s),
            itemBuilder: (_) => [
              for (final s in HoldingsSort.values) PopupMenuItem(value: s, child: Text(s.label)),
            ],
          ),
        ],
      ),
      body: data.rows.isEmpty
          ? EmptyState(
              icon: Icons.pie_chart_outline,
              title: 'No holdings yet',
              message: 'Buy a stock and it will show up here with live P&L.',
              actionLabel: 'Buy stocks',
              onAction: () => context.push(Routes.trade()),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: HoldingsSummaryCard(summary: data.summary),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Row(
                    children: [
                      Text(
                        '${data.rows.length} HOLDINGS',
                        style: const TextStyle(fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Text(sort.label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                // Keyed by symbol so re-sorting on price changes moves rows
                // (and their flash state) instead of re-binding them.
                for (final row in data.rows)
                  HoldingRow(
                    key: ValueKey('holding-${row.symbol}'),
                    view: row,
                    onTap: () => context.push(Routes.trade(symbol: row.symbol, side: OrderSide.sell)),
                  ),
              ],
            ),
    );
  }
}
