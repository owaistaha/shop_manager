import 'package:flutter/cupertino.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_spacing.dart';
import '../theme/shop_text_styles.dart';
import '../utils/layout.dart';

class ShopShell extends StatelessWidget {
  const ShopShell({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onSelect,
  });

  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  static const _items = <_NavItemData>[
    _NavItemData('Dashboard', LucideIcons.home),
    _NavItemData('Items', LucideIcons.package),
    _NavItemData('Orders', LucideIcons.receipt),
    _NavItemData('Ledger', LucideIcons.wallet),
    _NavItemData('Reports', LucideIcons.lineChart),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (isDesktop(width)) {
      return Row(
        children: [
          _Sidebar(
            currentIndex: currentIndex,
            onSelect: onSelect,
            extended: true,
          ),
          Expanded(child: child),
        ],
      );
    }

    if (isTablet(width)) {
      return Row(
        children: [
          _Sidebar(
            currentIndex: currentIndex,
            onSelect: onSelect,
            extended: false,
          ),
          Expanded(child: child),
        ],
      );
    }

    return Column(
      children: [
        Expanded(child: child),
        _BottomNav(currentIndex: currentIndex, onSelect: onSelect),
      ],
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x2),
      decoration: const BoxDecoration(
        color: ShopColors.card,
        border: Border(top: BorderSide(color: ShopColors.outline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(ShopShell._items.length, (index) {
          final item = ShopShell._items[index];
          final selected = index == currentIndex;
          return GestureDetector(
            onTap: () => onSelect(index),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  item.icon,
                  color: selected
                      ? ShopColors.accent
                      : ShopColors.textSecondary,
                ),
                const SizedBox(height: 4),
                Text(
                  item.label,
                  style: ShopTextStyles.caption(size: 11).copyWith(
                    color: selected
                        ? ShopColors.accent
                        : ShopColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.currentIndex,
    required this.onSelect,
    required this.extended,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 220 : 90,
      padding: const EdgeInsets.symmetric(vertical: ShopSpacing.x3),
      decoration: const BoxDecoration(
        color: ShopColors.card,
        border: Border(right: BorderSide(color: ShopColors.outline)),
      ),
      child: Column(
        children: [
          Text(
            'Shop Manager',
            style: ShopTextStyles.title(size: extended ? 18 : 14),
          ),
          const SizedBox(height: ShopSpacing.x3),
          Expanded(
            child: ListView.builder(
              itemCount: ShopShell._items.length,
              itemBuilder: (context, index) {
                final item = ShopShell._items[index];
                final selected = index == currentIndex;
                return GestureDetector(
                  onTap: () => onSelect(index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: ShopSpacing.x2,
                      vertical: ShopSpacing.x1,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: ShopSpacing.x2,
                      vertical: ShopSpacing.x2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? ShopColors.accent.withValues(alpha: 0.2)
                          : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.icon,
                          color: selected
                              ? ShopColors.accent
                              : ShopColors.textSecondary,
                          size: 20,
                        ),
                        if (extended) ...[
                          const SizedBox(width: ShopSpacing.x2),
                          Expanded(
                            child: Text(
                              item.label,
                              style:
                                  ShopTextStyles.body(
                                    size: 14,
                                    weight: FontWeight.w600,
                                  ).copyWith(
                                    color: selected
                                        ? ShopColors.accent
                                        : ShopColors.textSecondary,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData(this.label, this.icon);

  final String label;
  final IconData icon;
}
