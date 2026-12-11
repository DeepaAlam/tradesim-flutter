import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/key_value_row.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../routing/routes.dart';
import '../../portfolio/providers/portfolio_providers.dart';
import '../models/order.dart';
import '../widgets/side_colors.dart';

/// Order confirmation shown after a successful execution.
class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(portfolioProvider.select((s) => s.orderById(orderId)));
    final balance = ref.watch(walletBalanceProvider);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Order not found',
          message: 'This order no longer exists. It may have been cleared by a portfolio reset.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.gain.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: AppColors.gain, size: 48),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('Order executed', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '${order.side.label} ${Fmt.quantity(order.quantity)} × ${order.symbol}',
              style: TextStyle(color: order.side.color, fontWeight: FontWeight.w600, fontSize: 16),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _row('Executed price', Fmt.inr(order.price), key: const ValueKey('executed-price')),
                  _row('Quantity', Fmt.quantity(order.quantity)),
                  _row(
                    order.side == OrderSide.buy ? 'Amount debited' : 'Amount credited',
                    Fmt.inr(order.value),
                  ),
                  _row('Wallet balance', Fmt.inr(balance)),
                  const Divider(height: 24),
                  _row('Executed at', Fmt.dateTime(order.executedAt)),
                  _row('Order ID', order.id, small: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.go(Routes.holdings),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('View holdings'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.canPop() ? context.pop() : context.go(Routes.orders),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Key? key, bool small = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: KeyValueRow(label: label, value: value, valueKey: key, small: small),
  );
}
