import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_text_styles.dart';

class ShopAvatar extends StatelessWidget {
  const ShopAvatar({super.key, required this.label, this.radius = 22});

  final String label;
  final double radius;

  String _initials(String text) {
    final parts = text.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1)
      return parts.first.characters.take(2).toString().toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: ShopColors.accent.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(label),
        style: ShopTextStyles.body(
          size: 12,
          weight: FontWeight.w700,
        ).copyWith(color: ShopColors.accent),
      ),
    );
  }
}
