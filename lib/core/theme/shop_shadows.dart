import 'package:flutter/cupertino.dart';

import 'shop_colors.dart';

class ShopShadows {
  static List<BoxShadow> softGlow() {
    return [
      BoxShadow(
        color: ShopColors.accent.withValues(alpha: 0.15),
        blurRadius: 18,
        spreadRadius: 1,
        offset: const Offset(0, 8),
      ),
    ];
  }
}
