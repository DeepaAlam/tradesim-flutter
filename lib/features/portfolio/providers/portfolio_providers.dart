import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/id_generator.dart';
import '../../../providers/app_providers.dart';
import '../../market/providers/market_providers.dart';
import '../../orders/models/order.dart';
import '../../orders/services/order_executor.dart';
import '../models/portfolio_state.dart';
import '../repositories/portfolio_repository.dart';

class PortfolioNotifier extends Notifier<PortfolioState> {
  late PortfolioRepository _repo;

  @override
  PortfolioState build() {
    _repo = ref.watch(portfolioRepositoryProvider);
    return _repo.load() ?? PortfolioState.initial();
  }

  /// Executes a market order at the LTP *at this exact moment*.
  ///
  /// The price is read straight from the market service inside this
  /// synchronous method – not from the ticket screen – so a price that was
  /// shown seconds ago can never be used. Dart runs this method to
  /// completion without interleaving, so no tick can land between reading
  /// the price and applying the new state.
  OrderResult placeOrder({required String symbol, required OrderSide side, required int quantity}) {
    final ltp = ref.read(marketDataServiceProvider).quoteOf(symbol).price;
    final result = OrderExecutor.execute(
      state: state,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: ltp,
      at: ref.read(clockProvider)(),
      orderId: IdGenerator.next('ORD'),
    );
    if (result is OrderSuccess) {
      state = result.state; // single atomic swap
      _repo.save(result.state); // single key write
    }
    return result;
  }

  /// Demo helper: back to a fresh ₹10L wallet with no holdings/orders.
  void reset() {
    state = PortfolioState.initial();
    _repo.save(state);
  }
}

final portfolioProvider = NotifierProvider<PortfolioNotifier, PortfolioState>(PortfolioNotifier.new);

final walletBalanceProvider = Provider((ref) => ref.watch(portfolioProvider.select((s) => s.walletBalance)));
