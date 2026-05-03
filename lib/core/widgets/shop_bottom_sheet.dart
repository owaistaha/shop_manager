import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';

Future<T?> showShopBottomSheet<T>(
  BuildContext context, {
  required Widget child,
  double initialChildSize = 0.7,
  double minChildSize = 0.5,
  double maxChildSize = 0.95,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    barrierDismissible: true,
    builder: (context) {
      return SafeArea(
        child: DraggableScrollableSheet(
          initialChildSize: initialChildSize,
          minChildSize: minChildSize,
          maxChildSize: maxChildSize,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: ShopColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                controller: scrollController,
                child: child,
              ),
            );
          },
        ),
      );
    },
  );
}
