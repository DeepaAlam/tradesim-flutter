import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../routing/routes.dart';
import '../../portfolio/providers/portfolio_providers.dart';
import '../models/order.dart';
import '../widgets/side_colors.dart';

/// Wallet + order history. Doesn't depend on prices, so it never rebuilds
/// on market ticks.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(portfolioProvider.select((s) => s.orders));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (_) => _reset(context, ref),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reset',
                child: ListTile(leading: Icon(Icons.restart_alt), title: Text('Reset portfolio')),
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
            sliver: SliverToBoxAdapter(child: _WalletCard()),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Text(
                'ORDER HISTORY',
                style: TextStyle(fontSize: 12, letterSpacing: 1.1, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (orders.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.receipt_long,
                title: 'No orders yet',
                message: 'Orders you place will appear here.',
              ),
            )
          else
            SliverList.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
              itemBuilder: (context, i) => _OrderTile(order: orders[i]),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Reset portfolio?',
      message:
          'Wallet goes back to ₹10,00,000 and all holdings and order history are cleared. Watchlists are kept.',
      confirmLabel: 'Reset',
    );
    if (ok) ref.read(portfolioProvider.notifier).reset();
  }
}

class _WalletCard extends ConsumerWidget {
  const _WalletCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(walletBalanceProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Text('Available balance', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              Fmt.inr(balance),
              key: const ValueKey('orders-wallet'),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabular,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.gain),
                    onPressed: () => context.push(Routes.trade(side: OrderSide.buy)),
                    child: const Text('BUY'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.loss),
                    onPressed: () => context.push(Routes.trade(side: OrderSide.sell)),
                    child: const Text('SELL'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      onTap: () => context.push(Routes.order(order.id)),
      leading: Container(
        width: 46,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: order.side.color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          order.side.label,
          textAlign: TextAlign.center,
          style: TextStyle(color: order.side.color, fontWeight: FontWeight.w700, fontSize: 11),
        ),
      ),
      title: Text(order.symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        '${Fmt.quantity(order.quantity)} @ ${Fmt.inr(order.price)} · ${Fmt.dateTime(order.executedAt)}',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: Text(
        Fmt.inr(order.value),
        style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: AppTheme.tabular),
      ),
    );
  }
}
