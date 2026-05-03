import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_text_styles.dart';
import 'shop_card.dart';

class ShopStatCard extends StatelessWidget {
  const ShopStatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ShopCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) Icon(icon, color: ShopColors.accent, size: 18),
          const SizedBox(height: 8),
          Text(value, style: ShopTextStyles.number(size: 18)),
          const SizedBox(height: 6),
          Text(label, style: ShopTextStyles.caption()),
        ],
      ),
    );
  }
}
