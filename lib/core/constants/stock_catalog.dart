import 'package:decimal/decimal.dart';

/// Static reference data for one tradable stock.
class StockInfo {
  const StockInfo({required this.symbol, required this.name, required this.initialPrice});

  /// Stable identifier used everywhere in the app (never a list index).
  final String symbol;
  final String name;

  /// Session reference price (₹) as a string so it can be parsed exactly.
  final String initialPrice;

  Decimal get initialPriceDecimal => Decimal.parse(initialPrice);
}

/// The fixed universe of 10 NSE stocks used throughout the app.
///
/// Prices are realistic ballpark values and multiples of the NSE tick
/// size (₹0.05).
class StockCatalog {
  StockCatalog._();

  static const List<StockInfo> stocks = [
    StockInfo(symbol: 'RELIANCE', name: 'Reliance Industries', initialPrice: '2945.50'),
    StockInfo(symbol: 'TCS', name: 'Tata Consultancy Services', initialPrice: '4120.75'),
    StockInfo(symbol: 'INFY', name: 'Infosys', initialPrice: '1875.20'),
    StockInfo(symbol: 'HDFCBANK', name: 'HDFC Bank', initialPrice: '1680.40'),
    StockInfo(symbol: 'ICICIBANK', name: 'ICICI Bank', initialPrice: '1245.60'),
    StockInfo(symbol: 'SBIN', name: 'State Bank of India', initialPrice: '815.35'),
    StockInfo(symbol: 'ITC', name: 'ITC', initialPrice: '468.90'),
    StockInfo(symbol: 'LT', name: 'Larsen & Toubro', initialPrice: '3620.15'),
    StockInfo(symbol: 'BHARTIARTL', name: 'Bharti Airtel', initialPrice: '1590.80'),
    StockInfo(symbol: 'AXISBANK', name: 'Axis Bank', initialPrice: '1150.25'),
  ];

  static final Map<String, StockInfo> _bySymbol = {for (final s in stocks) s.symbol: s};

  static final Set<String> symbols = _bySymbol.keys.toSet();

  static bool contains(String symbol) => _bySymbol.containsKey(symbol);

  static StockInfo? bySymbol(String symbol) => _bySymbol[symbol];
}
