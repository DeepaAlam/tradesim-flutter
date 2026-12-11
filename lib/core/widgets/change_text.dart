import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// "+12.35 (+0.42%)" coloured by sign.
class ChangeText extends StatelessWidget {
  const ChangeText({
    super.key,
    required this.change,
    required this.percent,
    this.fontSize = 12.5,
    this.currency = false,
  });

  final Decimal change;
  final Decimal percent;
  final double fontSize;
  final bool currency;

  @override
  Widget build(BuildContext context) {
    final abs = currency ? Fmt.inr(change, signed: true) : Fmt.change(change);
    return Text(
      '$abs (${Fmt.percent(percent)})',
      style: TextStyle(
        color: AppColors.forChange(change),
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        fontFeatures: AppTheme.tabular,
      ),
    );
  }
}
