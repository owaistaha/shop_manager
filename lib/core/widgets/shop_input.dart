import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_spacing.dart';
import '../theme/shop_text_styles.dart';

class ShopInput extends StatelessWidget {
  const ShopInput({
    super.key,
    required this.controller,
    required this.placeholder,
    this.keyboardType,
    this.prefix,
    this.suffix,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
    this.errorText,
    this.textStyle,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final String placeholder;
  final TextInputType? keyboardType;
  final Widget? prefix;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? errorText;
  final TextStyle? textStyle;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    final field = Container(
      padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x2),
      decoration: BoxDecoration(
        color: ShopColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShopColors.outline),
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: ShopTextStyles.body(
          size: 14,
          weight: FontWeight.w500,
        ).copyWith(color: ShopColors.textSecondary),
        style:
            textStyle ?? ShopTextStyles.body(size: 15, weight: FontWeight.w600),
        keyboardType: keyboardType,
        prefix: prefix == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(right: ShopSpacing.x1),
                child: prefix,
              ),
        suffix: suffix == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: ShopSpacing.x1),
                child: suffix,
              ),
        decoration: const BoxDecoration(color: Color(0x00000000)),
        padding: const EdgeInsets.symmetric(vertical: ShopSpacing.x2),
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        obscureText: obscureText,
      ),
    );

    if (errorText == null) {
      return field;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        field,
        const SizedBox(height: ShopSpacing.x1),
        Text(
          errorText!,
          style: ShopTextStyles.caption(
            size: 12,
            weight: FontWeight.w600,
          ).copyWith(color: ShopColors.danger),
        ),
      ],
    );
  }
}
