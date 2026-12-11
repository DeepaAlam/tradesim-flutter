/// Feed configuration. Only one timer exists app-wide; the mode just changes
/// how often it fires and how prices move.
enum MarketMode {
  /// ~1 tick per second; each stock moves on roughly half the ticks.
  normal(
    label: 'Normal',
    tickInterval: Duration(milliseconds: 1000),
    updateProbability: 0.6,
    volatility: 0.0012,
  ),

  /// 10 ticks per second for every stock (100 price updates/sec overall).
  stress(
    label: 'Stress',
    tickInterval: Duration(milliseconds: 100),
    updateProbability: 1.0,
    volatility: 0.0004,
  );

  const MarketMode({
    required this.label,
    required this.tickInterval,
    required this.updateProbability,
    required this.volatility,
  });

  final String label;

  /// How often the single feed timer fires.
  final Duration tickInterval;

  /// Probability (0–1) that a given stock moves on a given timer tick.
  final double updateProbability;

  /// Standard deviation of the per-tick % move (0.0012 = 0.12%).
  final double volatility;

  double get ticksPerSecondPerStock => 1000 / tickInterval.inMilliseconds * updateProbability;
}
