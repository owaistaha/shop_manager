import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_text_styles.dart';

class ShopEmptyState extends StatelessWidget {
  const ShopEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
  });

  final String title;
  final String subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, color: ShopColors.textSecondary, size: 32),
          const SizedBox(height: 12),
          Text(title, style: ShopTextStyles.title(size: 16)),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: ShopTextStyles.caption(),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
