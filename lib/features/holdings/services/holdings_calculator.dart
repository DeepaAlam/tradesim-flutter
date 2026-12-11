import 'package:decimal/decimal.dart';

import '../models/holding.dart';
import '../models/holding_view.dart';

/// Pure functions that turn holdings + prices into sorted rows and totals.
class HoldingsCalculator {
  HoldingsCalculator._();

  static HoldingsData compute({
    required Iterable<Holding> holdings,
    required Decimal Function(String symbol) ltpOf,
    required HoldingsSort sort,
  }) {
    final rows = [
      for (final h in holdings)
        if (h.quantity > 0) HoldingView(holding: h, ltp: ltpOf(h.symbol)),
    ];
    sortRows(rows, sort);
    return HoldingsData(rows: List.unmodifiable(rows), summary: HoldingsSummary.fromRows(rows));
  }

  /// Sorts in place. Ties fall back to symbol so the order is stable and
  /// rows don't swap places randomly when values are equal.
  static void sortRows(List<HoldingView> rows, HoldingsSort sort) {
    int bySymbol(HoldingView a, HoldingView b) => a.symbol.compareTo(b.symbol);
    int Function(HoldingView, HoldingView) primary;
    switch (sort) {
      case HoldingsSort.pnlDesc:
        primary = (a, b) => b.pnl.compareTo(a.pnl);
      case HoldingsSort.pnlAsc:
        primary = (a, b) => a.pnl.compareTo(b.pnl);
      case HoldingsSort.symbol:
        primary = bySymbol;
      case HoldingsSort.currentValue:
        primary = (a, b) => b.currentValue.compareTo(a.currentValue);
    }
    rows.sort((a, b) {
      final c = primary(a, b);
      return c != 0 ? c : bySymbol(a, b);
    });
  }
}
