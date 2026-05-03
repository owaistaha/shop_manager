import 'package:flutter/cupertino.dart';

import '../theme/shop_text_styles.dart';

class AnimatedTotal extends StatelessWidget {
  const AnimatedTotal({
    super.key,
    required this.value,
    required this.formatter,
    this.textStyle,
  });

  final double value;
  final String Function(double) formatter;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 450),
      tween: Tween(begin: 0, end: value),
      builder: (context, current, child) {
        return Text(
          formatter(current),
          style: textStyle ?? ShopTextStyles.number(size: 24),
        );
      },
    );
  }
}
