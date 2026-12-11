import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../routing/routes.dart';
import '../../market/widgets/quote_row.dart';
import '../models/watchlist.dart';
import '../providers/watchlist_providers.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_name_dialog.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // This screen rebuilds only on watchlist changes (add/remove/reorder),
    // never on price ticks – rows subscribe to prices themselves.
    final state = ref.watch(watchlistsProvider);
    final selected = state.selected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: [
          IconButton(
            tooltip: 'New watchlist',
            icon: const Icon(Icons.playlist_add),
            onPressed: () => _create(context, ref),
          ),
          if (selected != null)
            PopupMenuButton<String>(
              key: const ValueKey('watchlist-menu'),
              onSelected: (v) =>
                  v == 'rename' ? _rename(context, ref, selected) : _delete(context, ref, selected),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: ListTile(leading: Icon(Icons.edit), title: Text('Rename')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: AppColors.loss),
                    title: Text('Delete'),
                  ),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: selected == null
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey('add-stock-fab'),
              onPressed: () => showStockPicker(context, selected.id),
              icon: const Icon(Icons.add),
              label: const Text('Add stock'),
            ),
      body: selected == null
          ? EmptyState(
              icon: Icons.list_alt,
              title: 'No watchlists yet',
              message: 'Create a watchlist to track the stocks you care about.',
              actionLabel: 'Create watchlist',
              onAction: () => _create(context, ref),
            )
          : Column(
              children: [
                _WatchlistTabs(state: state),
                Expanded(child: _WatchlistBody(watchlist: selected)),
              ],
            ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      validate: notifier.validateName,
    );
    if (name != null) notifier.create(name);
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, Watchlist w) async {
    final notifier = ref.read(watchlistsProvider.notifier);
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialValue: w.name,
      validate: (n) => notifier.validateName(n, excludeId: w.id),
    );
    if (name != null) notifier.rename(w.id, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Watchlist w) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete "${w.name}"?',
      message: 'This removes the watchlist and its ${w.symbols.length} stock(s). This cannot be undone.',
    );
    if (ok) ref.read(watchlistsProvider.notifier).delete(w.id);
  }
}

class _WatchlistTabs extends ConsumerWidget {
  const _WatchlistTabs({required this.state});

  final WatchlistsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = state.selected?.id;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: state.watchlists.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final w = state.watchlists[i];
          return ChoiceChip(
            key: ValueKey('tab-${w.id}'),
            label: Text('${w.name} (${w.symbols.length})'),
            selected: w.id == selectedId,
            showCheckmark: false,
            onSelected: (_) => ref.read(watchlistsProvider.notifier).select(w.id),
          );
        },
      ),
    );
  }
}

class _WatchlistBody extends ConsumerWidget {
  const _WatchlistBody({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (watchlist.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.add_chart,
        title: '${watchlist.name} is empty',
        message: 'Add stocks to see live prices here.',
        actionLabel: 'Add stocks',
        onAction: () => showStockPicker(context, watchlist.id),
      );
    }

    final notifier = ref.read(watchlistsProvider.notifier);
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: watchlist.symbols.length,
      // onReorderItem already adjusts newIndex for the removed item.
      onReorderItem: (oldIndex, newIndex) {
        final symbol = watchlist.symbols[oldIndex];
        notifier.moveStock(watchlist.id, symbol, newIndex);
      },
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        // Keyed by symbol: on reorder Flutter moves the existing element, so
        // a row can never end up showing another stock's price.
        return Dismissible(
          key: ValueKey(symbol),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            color: AppColors.loss.withValues(alpha: 0.2),
            child: const Icon(Icons.delete_outline, color: AppColors.loss),
          ),
          onDismissed: (_) => _remove(context, notifier, symbol, index),
          child: QuoteRow(
            symbol: symbol,
            onTap: () => context.push(Routes.trade(symbol: symbol)),
            leading: ReorderableDragStartListener(
              index: index,
              child: const Icon(Icons.drag_indicator, color: AppColors.textMuted, size: 20),
            ),
            trailing: IconButton(
              key: ValueKey('remove-$symbol'),
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
              onPressed: () => _remove(context, notifier, symbol, index),
            ),
          ),
        );
      },
    );
  }

  void _remove(BuildContext context, WatchlistsNotifier notifier, String symbol, int index) {
    notifier.removeStock(watchlist.id, symbol);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('$symbol removed from ${watchlist.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (notifier.addStock(watchlist.id, symbol) == AddStockResult.added) {
              notifier.moveStock(watchlist.id, symbol, index);
            }
          },
        ),
      ),
    );
  }
}
