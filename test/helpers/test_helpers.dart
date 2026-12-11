import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/features/market/models/market_mode.dart';
import 'package:trading_app/features/market/providers/market_providers.dart';
import 'package:trading_app/features/market/services/market_data_service.dart';
import 'package:trading_app/providers/app_providers.dart';

/// A deterministic market: seeded randomness and NOT started, so tests
/// drive prices explicitly with `tick()` / `setPrice()`.
MarketDataService testMarket({MarketMode mode = MarketMode.stress, int seed = 42}) {
  final m = MarketDataService(random: Random(seed), mode: mode);
  addTearDown(m.dispose);
  return m;
}

Future<SharedPreferences> mockPrefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

typedef TestHarness = ({ProviderContainer container, SharedPreferences prefs, MarketDataService market});

Future<TestHarness> makeContainer({Map<String, Object> stored = const {}, MarketDataService? market}) async {
  final prefs = await mockPrefs(stored);
  final m = market ?? testMarket();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      marketDataServiceProvider.overrideWithValue(m),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, prefs: prefs, market: m);
}

/// Lets the broadcast stream deliver and Riverpod flush dependent providers.
Future<void> pumpEvents() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
