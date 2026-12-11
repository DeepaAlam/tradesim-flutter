import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/change_text.dart';
import '../providers/market_providers.dart';
import 'price_flash.dart';

/// One live stock row: symbol, name, LTP and change.
///
/// Watches only `quoteProvider(symbol)`, so a tick on another stock never
/// rebuilds this row. Callers must give it `key: ValueKey(symbol)` so that
/// reordering moves the element instead of re-binding prices by index.
class QuoteRow extends ConsumerWidget {
  const QuoteRow({super.key, required this.symbol, this.onTap, this.leading, this.trailing});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(quoteProvider(symbol));
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: PriceFlash(
            price: quote.price,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 8)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(quote.symbol, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(
                          quote.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${Fmt.price(quote.price)}',
                        key: ValueKey('ltp-$symbol'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTheme.tabular,
                        ),
                      ),
                      const SizedBox(height: 3),
                      ChangeText(change: quote.change, percent: quote.changePercent),
                    ],
                  ),
                  if (trailing != null) ...[const SizedBox(width: 4), trailing!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
