import 'package:flutter/cupertino.dart';

import '../theme/shop_text_styles.dart';

class ShopBadge extends StatelessWidget {
  const ShopBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: ShopTextStyles.caption(
          size: 11,
          weight: FontWeight.w700,
        ).copyWith(color: color),
      ),
    );
  }
}
