import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_spacing.dart';
import '../theme/shop_text_styles.dart';

class ShopToggle extends StatelessWidget {
  const ShopToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final itemWidth = width / options.length;
        final selectedIndex = options.indexOf(value);

        return Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: ShopColors.card,
            borderRadius: BorderRadius.circular(50),
            border: Border.all(color: ShopColors.outline),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: Alignment(
                  -1 + (2 / (options.length - 1)) * selectedIndex,
                  0,
                ),
                child: Container(
                  width: itemWidth - ShopSpacing.x1,
                  decoration: BoxDecoration(
                    color: ShopColors.accent,
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
              Row(
                children: options.map((option) {
                  final isSelected = option == value;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onChanged(option),
                      child: Center(
                        child: Text(
                          option,
                          style:
                              ShopTextStyles.body(
                                size: 13,
                                weight: FontWeight.w700,
                              ).copyWith(
                                color: isSelected
                                    ? ShopColors.textPrimary
                                    : ShopColors.textSecondary,
                              ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
