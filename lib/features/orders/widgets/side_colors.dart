import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/order.dart';

extension OrderSideColor on OrderSide {
  Color get color => this == OrderSide.buy ? AppColors.gain : AppColors.loss;
}
