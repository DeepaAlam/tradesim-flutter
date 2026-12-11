import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/holdings/screens/holdings_screen.dart';
import '../features/market/screens/market_screen.dart';
import '../features/orders/models/order.dart';
import '../features/orders/screens/order_success_screen.dart';
import '../features/orders/screens/order_ticket_screen.dart';
import '../features/orders/screens/orders_screen.dart';
import '../features/watchlist/screens/watchlist_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createRouter({String initialLocation = Routes.market}) => GoRouter(
  navigatorKey: _rootKey,
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.market, builder: (_, _) => const MarketScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.watchlist, builder: (_, _) => const WatchlistScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.orders, builder: (_, _) => const OrdersScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.holdings, builder: (_, _) => const HoldingsScreen())],
        ),
      ],
    ),
    // Full-screen routes above the bottom navigation.
    GoRoute(
      path: Routes.tradePath,
      parentNavigatorKey: _rootKey,
      builder: (_, state) {
        final params = state.uri.queryParameters;
        final side = params['side'] == OrderSide.sell.name ? OrderSide.sell : OrderSide.buy;
        return OrderTicketScreen(initialSymbol: params['symbol'], initialSide: side);
      },
    ),
    GoRoute(
      path: Routes.orderPath,
      parentNavigatorKey: _rootKey,
      builder: (_, state) => OrderSuccessScreen(orderId: state.pathParameters['id']!),
    ),
  ],
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});
