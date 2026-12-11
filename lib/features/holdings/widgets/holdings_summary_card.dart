import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/label_value.dart';
import '../models/holding_view.dart';

class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({super.key, required this.summary});

  final HoldingsSummary summary;

  @override
  Widget build(BuildContext context) {
    final pnlColor = AppColors.forChange(summary.pnl);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: LabelValue(label: 'Invested', value: Fmt.inr(summary.investedValue)),
                ),
                Expanded(
                  child: LabelValue(
                    key: const ValueKey('summary-current'),
                    label: 'Current value',
                    value: Fmt.inr(summary.currentValue),
                    crossAxisAlignment: CrossAxisAlignment.end,
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            KeyValueRow(
              label: 'Total P&L',
              value: '${Fmt.inr(summary.pnl, signed: true)} (${Fmt.percent(summary.pnlPercent)})',
              valueKey: const ValueKey('summary-pnl'),
              valueColor: pnlColor,
              bold: true,
            ),
          ],
        ),
      ),
    );
  }
}
