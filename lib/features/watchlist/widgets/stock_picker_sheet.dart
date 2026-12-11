import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/stock_catalog.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/watchlist_providers.dart';

/// Bottom sheet listing all 10 stocks. Stocks already in the watchlist are
/// shown as added and cannot be added again.
Future<void> showStockPicker(BuildContext context, String watchlistId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => _StockPicker(watchlistId: watchlistId, controller: controller),
    ),
  );
}

class _StockPicker extends ConsumerWidget {
  const _StockPicker({required this.watchlistId, required this.controller});

  final String watchlistId;
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlist = ref.watch(watchlistsProvider.select((s) => s.byId(watchlistId)));
    if (watchlist == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'Add to ${watchlist.name}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: controller,
            itemCount: StockCatalog.stocks.length,
            separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
            itemBuilder: (context, i) {
              final stock = StockCatalog.stocks[i];
              final added = watchlist.contains(stock.symbol);
              return ListTile(
                key: ValueKey('pick-${stock.symbol}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(stock.name, style: const TextStyle(color: AppColors.textSecondary)),
                trailing: added
                    ? const Icon(Icons.check_circle, color: AppColors.gain)
                    : const Icon(Icons.add_circle_outline, color: AppColors.primary),
                enabled: !added,
                onTap: added
                    ? null
                    : () {
                        final result = ref
                            .read(watchlistsProvider.notifier)
                            .addStock(watchlistId, stock.symbol);
                        if (result == AddStockResult.duplicate) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${stock.symbol} is already in this watchlist')),
                          );
                        }
                      },
              );
            },
          ),
        ),
      ],
    );
  }
}
