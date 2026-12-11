import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/decimal_math.dart';
import 'holding.dart';

/// A holding joined with its live price, with all P&L figures precomputed.
@immutable
class HoldingView {
  HoldingView({required this.holding, required this.ltp})
    : investedValue = holding.investedValue,
      currentValue = ltp * Decimal.fromInt(holding.quantity) {
    pnl = currentValue - investedValue;
    pnlPercent = percentOf(pnl, investedValue);
  }

  final Holding holding;
  final Decimal ltp;
  final Decimal investedValue;
  final Decimal currentValue;
  late final Decimal pnl;
  late final Decimal pnlPercent;

  String get symbol => holding.symbol;
}

@immutable
class HoldingsSummary {
  const HoldingsSummary({
    required this.investedValue,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });

  /// Summed from the very same rows that are displayed, so the totals can
  /// never disagree with the list.
  factory HoldingsSummary.fromRows(List<HoldingView> rows) {
    var invested = Decimal.zero;
    var current = Decimal.zero;
    for (final r in rows) {
      invested += r.investedValue;
      current += r.currentValue;
    }
    final pnl = current - invested;
    return HoldingsSummary(
      investedValue: invested,
      currentValue: current,
      pnl: pnl,
      pnlPercent: percentOf(pnl, invested),
    );
  }

  final Decimal investedValue;
  final Decimal currentValue;
  final Decimal pnl;
  final Decimal pnlPercent;
}

enum HoldingsSort {
  pnlDesc('P&L: high to low'),
  pnlAsc('P&L: low to high'),
  symbol('Symbol (A–Z)'),
  currentValue('Current value');

  const HoldingsSort(this.label);
  final String label;
}

@immutable
class HoldingsData {
  const HoldingsData({required this.rows, required this.summary});
  final List<HoldingView> rows;
  final HoldingsSummary summary;
}
