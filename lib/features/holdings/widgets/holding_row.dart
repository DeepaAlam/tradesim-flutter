import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../market/widgets/price_flash.dart';
import '../models/holding_view.dart';

class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.view, this.onTap});

  final HoldingView view;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = view.holding;
    final pnlColor = AppColors.forChange(view.pnl);
    const muted = TextStyle(color: AppColors.textSecondary, fontSize: 12, fontFeatures: AppTheme.tabular);
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: PriceFlash(
            price: view.ltp,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(h.symbol, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(
                        Fmt.inr(view.pnl, signed: true),
                        style: TextStyle(
                          color: pnlColor,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTheme.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${Fmt.quantity(h.quantity)} sh · Avg ${Fmt.price(h.averageCost)}',
                          style: muted,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      Text(
                        Fmt.percent(view.pnlPercent),
                        style: TextStyle(color: pnlColor, fontSize: 12, fontFeatures: AppTheme.tabular),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'LTP ${Fmt.price(view.ltp)}',
                          style: muted,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      Text('Value ${Fmt.inr(view.currentValue)}', style: muted),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
