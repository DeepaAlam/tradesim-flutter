import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// "Label ............ value" row that never overflows: the value shrinks
/// (scaled down) on narrow screens instead of breaking layout.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueKey,
    this.bold = false,
    this.small = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final Key? valueKey;
  final bool bold;
  final bool small;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                key: valueKey,
                maxLines: 1,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.w700 : (small ? FontWeight.w500 : FontWeight.w600),
                  fontSize: bold ? 16 : (small ? 12 : 14),
                  color: valueColor,
                  fontFeatures: AppTheme.tabular,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
