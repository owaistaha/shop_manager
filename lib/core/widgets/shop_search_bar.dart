import 'package:flutter/cupertino.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_spacing.dart';
import '../theme/shop_text_styles.dart';
import 'shop_input.dart';

class ShopSearchBar extends StatelessWidget {
  const ShopSearchBar({
    super.key,
    required this.controller,
    required this.placeholder,
    this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return ShopInput(
      controller: controller,
      placeholder: placeholder,
      onChanged: onChanged,
      prefix: Padding(
        padding: const EdgeInsets.only(left: ShopSpacing.x1),
        child: Icon(
          LucideIcons.search,
          color: ShopColors.textSecondary,
          size: 18,
        ),
      ),
      textStyle: ShopTextStyles.body(size: 14, weight: FontWeight.w600),
    );
  }
}
