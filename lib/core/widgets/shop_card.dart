import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_shadows.dart';
import '../theme/shop_spacing.dart';

class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.withGlow = true,
  });

  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final bool withGlow;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding ?? const EdgeInsets.all(ShopSpacing.x2),
      decoration: BoxDecoration(
        color: ShopColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: withGlow ? ShopShadows.softGlow() : null,
      ),
      child: child,
    );

    if (onTap == null) {
      return content;
    }

    return GestureDetector(onTap: onTap, child: content);
  }
}
