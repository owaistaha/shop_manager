import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/shop_colors.dart';

class ShopLoader extends StatelessWidget {
  const ShopLoader({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const itemHeight = 90.0;
        const itemSpacing = 12.0;
        int visibleCount = count;
        if (constraints.maxHeight.isFinite) {
          final maxItems =
              ((constraints.maxHeight + itemSpacing) /
                      (itemHeight + itemSpacing))
                  .floor();
          visibleCount = min(count, max(1, maxItems));
        }

        return Shimmer.fromColors(
          baseColor: ShopColors.card,
          highlightColor: ShopColors.outline,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(visibleCount, (index) {
              return Container(
                height: itemHeight,
                margin: const EdgeInsets.only(bottom: itemSpacing),
                decoration: BoxDecoration(
                  color: ShopColors.card,
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
