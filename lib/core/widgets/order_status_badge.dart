import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import 'shop_badge.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'paid':
        color = ShopColors.success;
        break;
      case 'credit':
        color = ShopColors.warning;
        break;
      case 'received':
        color = ShopColors.info;
        break;
      default:
        color = ShopColors.textSecondary;
    }

    return ShopBadge(label: status.toUpperCase(), color: color);
  }
}
