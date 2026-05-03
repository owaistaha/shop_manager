import 'package:flutter/cupertino.dart';

import 'shop_colors.dart';
import 'shop_text_styles.dart';

class ShopTheme {
  static CupertinoThemeData data() {
    return const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: ShopColors.accent,
      barBackgroundColor: ShopColors.card,
      scaffoldBackgroundColor: ShopColors.background,
      textTheme: CupertinoTextThemeData(
        textStyle: TextStyle(color: ShopColors.textPrimary),
      ),
    );
  }

  static TextStyle title() => ShopTextStyles.title(size: 20);
}
