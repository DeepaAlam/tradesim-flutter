import 'package:decimal/decimal.dart';

class AppConstants {
  AppConstants._();

  /// Starting virtual cash for a fresh install: ₹10,00,000.
  static final Decimal initialWalletBalance = Decimal.parse('1000000');

  /// Guard against absurd orders / int overflow.
  static const int maxOrderQuantity = 100000;

  /// Smallest allowed price movement on NSE.
  static final Decimal tickSize = Decimal.parse('0.05');
}

/// SharedPreferences keys. Versioned so the schema can evolve safely.
class StorageKeys {
  StorageKeys._();

  static const String watchlists = 'watchlists_v1';
  static const String portfolio = 'portfolio_v1';
}
