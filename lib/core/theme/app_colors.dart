import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const background = Color(0xFF0B0E14);
  static const surface = Color(0xFF131722);
  static const card = Color(0xFF181D2A);
  static const border = Color(0xFF252B3B);
  static const primary = Color(0xFF3D7BFD);
  static const textPrimary = Color(0xFFE6E9F0);
  static const textSecondary = Color(0xFF8A93A6);
  static const textMuted = Color(0xFF5C6478);
  static const gain = Color(0xFF22C55E);
  static const loss = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);

  /// Green for positive, red for negative, neutral grey for zero.
  static Color forChange(Decimal value) {
    final r = value.round(scale: 2);
    if (r > Decimal.zero) return gain;
    if (r < Decimal.zero) return loss;
    return textSecondary;
  }
}
