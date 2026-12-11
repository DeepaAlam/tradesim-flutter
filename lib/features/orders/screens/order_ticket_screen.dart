import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/stock_catalog.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/change_text.dart';
import '../../../routing/routes.dart';
import '../../market/providers/market_providers.dart';
import '../../market/widgets/price_flash.dart';
import '../../portfolio/providers/portfolio_providers.dart';
import '../models/order.dart';
import '../services/order_executor.dart';
import '../services/quantity_parser.dart';
import '../services/ticket_evaluator.dart';
import '../widgets/order_confirm_sheet.dart';
import '../widgets/side_colors.dart';

/// Buy/Sell ticket. Form state (symbol, side, text) is local UI state;
/// validation and execution live in pure services / the portfolio notifier.
class OrderTicketScreen extends ConsumerStatefulWidget {
  const OrderTicketScreen({super.key, this.initialSymbol, this.initialSide = OrderSide.buy});

  final String? initialSymbol;
  final OrderSide initialSide;

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  late String _symbol = StockCatalog.contains(widget.initialSymbol ?? '')
      ? widget.initialSymbol!
      : StockCatalog.stocks.first.symbol;
  late OrderSide _side = widget.initialSide;
  final _qtyController = TextEditingController();
  bool _touched = false; // show "empty" error only after interaction
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  Future<void> _review() async {
    setState(() {
      _touched = true;
      _submitError = null;
    });
    final eval = _evaluateNow();
    if (!eval.canSubmit) return;

    final qty = eval.quantity.quantity!;
    final confirmed = await showOrderConfirmSheet(context, symbol: _symbol, side: _side, quantity: qty);
    if (!confirmed || !mounted) return;

    setState(() => _submitting = true);
    // Price is read inside placeOrder at this instant – not from the UI.
    final result = ref
        .read(portfolioProvider.notifier)
        .placeOrder(symbol: _symbol, side: _side, quantity: qty);
    if (!mounted) return;
    switch (result) {
      case OrderSuccess(:final order):
        context.pushReplacement(Routes.order(order.id));
      case OrderFailure(:final message):
        // e.g. price moved up between review and confirm -> not enough cash.
        setState(() {
          _submitting = false;
          _submitError = message;
        });
    }
  }

  TicketEvaluation _evaluateNow() => evaluateTicket(
    quantityInput: _qtyController.text,
    symbol: _symbol,
    side: _side,
    ltp: ref.read(marketDataServiceProvider).quoteOf(_symbol).price,
    portfolio: ref.read(portfolioProvider),
  );

  @override
  Widget build(BuildContext context) {
    final color = _side.color;
    final parsed = QuantityParser.parse(_qtyController.text);

    return Scaffold(
      appBar: AppBar(title: Text('${_side == OrderSide.buy ? 'Buy' : 'Sell'} $_symbol')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<OrderSide>(
            key: const ValueKey('side-toggle'),
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: color.withValues(alpha: 0.2),
              selectedForegroundColor: color,
            ),
            segments: const [
              ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
              ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
            ],
            selected: {_side},
            onSelectionChanged: (s) => setState(() {
              _side = s.first;
              _submitError = null;
            }),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const ValueKey('stock-dropdown'),
            initialValue: _symbol,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Stock'),
            items: [
              for (final s in StockCatalog.stocks)
                DropdownMenuItem(
                  value: s.symbol,
                  child: Text('${s.symbol} · ${s.name}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() {
              _symbol = v!;
              _submitError = null;
            }),
          ),
          const SizedBox(height: 16),
          _LiveLtpCard(symbol: _symbol),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('qty-field'),
            controller: _qtyController,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 18, fontFeatures: AppTheme.tabular),
            decoration: InputDecoration(
              labelText: 'Quantity (shares)',
              hintText: 'e.g. 10',
              errorText: (_touched || _qtyController.text.isNotEmpty) ? parsed.error : null,
            ),
            onChanged: (_) => setState(() {
              _touched = true;
              _submitError = null;
            }),
            onSubmitted: (_) => _review(),
          ),
          const SizedBox(height: 16),
          _OrderSummary(symbol: _symbol, side: _side, quantityInput: _qtyController.text),
          if (_submitError != null) ...[const SizedBox(height: 12), _ErrorBanner(message: _submitError!)],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _SubmitButton(
            symbol: _symbol,
            side: _side,
            quantityInput: _qtyController.text,
            submitting: _submitting,
            onPressed: _review,
          ),
        ),
      ),
    );
  }
}

class _LiveLtpCard extends ConsumerWidget {
  const _LiveLtpCard({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quoteProvider(symbol));
    return Card(
      child: PriceFlash(
        price: q.price,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.name, style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    const Text('LTP', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Fmt.inr(q.price),
                    key: const ValueKey('ticket-ltp'),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabular,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ChangeText(change: q.change, percent: q.changePercent),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live order value + balance/holding info + inline business errors.
class _OrderSummary extends ConsumerWidget {
  const _OrderSummary({required this.symbol, required this.side, required this.quantityInput});

  final String symbol;
  final OrderSide side;
  final String quantityInput;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ltp = ref.watch(quoteProvider(symbol)).price;
    final portfolio = ref.watch(portfolioProvider);
    final eval = evaluateTicket(
      quantityInput: quantityInput,
      symbol: symbol,
      side: side,
      ltp: ltp,
      portfolio: portfolio,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _line(
              'Order value',
              eval.orderValue == null ? '—' : Fmt.inr(eval.orderValue!),
              key: const ValueKey('order-value'),
              bold: true,
            ),
            const SizedBox(height: 10),
            _line(
              'Available balance',
              Fmt.inr(portfolio.walletBalance),
              key: const ValueKey('wallet-balance'),
            ),
            const SizedBox(height: 10),
            _line('Shares owned', Fmt.quantity(portfolio.quantityOf(symbol))),
            if (eval.failure != null) ...[
              const SizedBox(height: 12),
              _ErrorBanner(message: eval.failure!.message),
            ],
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value, {Key? key, bool bold = false}) =>
      KeyValueRow(label: label, value: value, valueKey: key, bold: bold);
}

class _SubmitButton extends ConsumerWidget {
  const _SubmitButton({
    required this.symbol,
    required this.side,
    required this.quantityInput,
    required this.submitting,
    required this.onPressed,
  });

  final String symbol;
  final OrderSide side;
  final String quantityInput;
  final bool submitting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    // select(): rebuild only when "can submit" flips, not on every tick.
    final canSubmit = ref.watch(
      quoteProvider(symbol).select(
        (q) => evaluateTicket(
          quantityInput: quantityInput,
          symbol: symbol,
          side: side,
          ltp: q.price,
          portfolio: portfolio,
        ).canSubmit,
      ),
    );
    return FilledButton(
      key: const ValueKey('review-order'),
      style: FilledButton.styleFrom(
        backgroundColor: side.color,
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      // Stays tappable when the quantity is empty so the user gets an inline
      // error instead of a silently disabled button.
      onPressed: submitting || (!canSubmit && quantityInput.isNotEmpty) ? null : onPressed,
      child: Text(
        'Review ${side.label} order',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.loss.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.loss.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.loss, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.loss)),
          ),
        ],
      ),
    );
  }
}
