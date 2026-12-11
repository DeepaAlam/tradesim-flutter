import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/market_mode.dart';
import '../providers/market_providers.dart';

/// Header card: feed mode toggle, measured update rate and market breadth.
class MarketStatusBar extends ConsumerWidget {
  const MarketStatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(marketModeProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _LiveDot(),
                const SizedBox(width: 8),
                const Text('Live feed', style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                const _UpdateRateMeter(),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<MarketMode>(
                showSelectedIcon: false,
                segments: [
                  for (final m in MarketMode.values)
                    ButtonSegment(
                      value: m,
                      label: Text(
                        '${m.label} · ${m.ticksPerSecondPerStock.toStringAsFixed(m == MarketMode.normal ? 1 : 0)}/s',
                      ),
                      icon: Icon(m == MarketMode.stress ? Icons.bolt : Icons.show_chart, size: 18),
                    ),
                ],
                selected: {mode},
                onSelectionChanged: (s) => ref.read(marketModeProvider.notifier).setMode(s.first),
              ),
            ),
            const SizedBox(height: 12),
            const _BreadthRow(),
          ],
        ),
      ),
    );
  }
}

class _BreadthRow extends ConsumerWidget {
  const _BreadthRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(marketBreadthProvider);
    final total = b.up + b.down + b.flat;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Row(
              children: [
                if (b.up > 0)
                  Expanded(
                    flex: b.up,
                    child: Container(color: AppColors.gain),
                  ),
                if (b.flat > 0)
                  Expanded(
                    flex: b.flat,
                    child: Container(color: AppColors.textMuted),
                  ),
                if (b.down > 0)
                  Expanded(
                    flex: b.down,
                    child: Container(color: AppColors.loss),
                  ),
                if (total == 0) const Expanded(child: SizedBox()),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('${b.up} advancing', style: const TextStyle(color: AppColors.gain, fontSize: 12)),
            const Spacer(),
            Text('${b.down} declining', style: const TextStyle(color: AppColors.loss, fontSize: 12)),
          ],
        ),
      ],
    );
  }
}

/// Shows measured price updates per second. Samples the service counter once
/// a second with its own lightweight timer (UI-only; it does not drive data).
class _UpdateRateMeter extends ConsumerStatefulWidget {
  const _UpdateRateMeter();

  @override
  ConsumerState<_UpdateRateMeter> createState() => _UpdateRateMeterState();
}

class _UpdateRateMeterState extends ConsumerState<_UpdateRateMeter> {
  Timer? _timer;
  int _lastCount = 0;
  int _rate = 0;

  @override
  void initState() {
    super.initState();
    final service = ref.read(marketDataServiceProvider);
    _lastCount = service.priceUpdateCount;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final count = service.priceUpdateCount;
      if (!mounted) return;
      setState(() {
        _rate = count - _lastCount;
        _lastCount = count;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$_rate updates/s',
        style: const TextStyle(fontSize: 12, color: AppColors.primary, fontFeatures: AppTheme.tabular),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(color: AppColors.gain, shape: BoxShape.circle),
    );
  }
}
