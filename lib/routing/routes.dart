import '../features/orders/models/order.dart';

/// Route paths in one place so screens don't hard-code strings.
class Routes {
  Routes._();

  static const market = '/market';
  static const watchlist = '/watchlist';
  static const orders = '/orders';
  static const holdings = '/holdings';
  static const tradePath = '/trade';
  static const orderPath = '/order/:id';

  static String trade({String? symbol, OrderSide side = OrderSide.buy}) =>
      Uri(path: tradePath, queryParameters: {'symbol': ?symbol, 'side': side.name}).toString();

  static String order(String id) => '/order/$id';
}
