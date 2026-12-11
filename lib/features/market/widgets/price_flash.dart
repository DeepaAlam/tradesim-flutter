import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Briefly tints its background green (price up) or red (price down)
/// whenever [price] changes, then fades back.
///
/// It compares old/new values in [didUpdateWidget], so it needs no
/// subscription of its own – the parent row already watches the price.
class PriceFlash extends StatefulWidget {
  const PriceFlash({
    super.key,
    required this.price,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.duration = const Duration(milliseconds: 450),
  });

  final Decimal price;
  final Widget child;
  final BorderRadius borderRadius;
  final Duration duration;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash> {
  Color? _flash;
  Timer? _timer;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    final c = widget.price.compareTo(oldWidget.price);
    if (c == 0) return;
    // Setting the field directly is fine here: build() always follows.
    _flash = c > 0 ? AppColors.gain : AppColors.loss;
    _timer?.cancel();
    _timer = Timer(widget.duration, () {
      if (mounted) setState(() => _flash = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: _flash?.withValues(alpha: 0.16) ?? Colors.transparent,
        borderRadius: widget.borderRadius,
      ),
      child: widget.child,
    );
  }
}
