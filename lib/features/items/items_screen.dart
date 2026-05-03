import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/database_providers.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/debouncer.dart';
import '../../core/utils/layout.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../core/widgets/shop_search_bar.dart';
import '../../core/widgets/shop_toast.dart';
import 'item_form_sheet.dart';

const _categories = ['All', 'Grocery', 'Hardware', 'Fabric', 'Other'];

class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key});

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
  final _searchController = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 300));
  String _query = '';
  String _category = _categories.first;
  bool _selectionMode = false;
  final Set<int> _selected = {};

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _toggleSelection(int id) {
    setState(() {
      _selectionMode = true;
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
      if (_selected.isEmpty) {
        _selectionMode = false;
      }
    });
  }

  Future<void> _bulkDelete() async {
    final db = ref.read(databaseProvider);
    for (final id in _selected) {
      await db.deleteItemById(id);
    }
    setState(() {
      _selected.clear();
      _selectionMode = false;
    });
    if (mounted) {
      showShopToast(context, 'Items deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(itemsStreamProvider);
    final width = MediaQuery.sizeOf(context).width;
    final columns = isDesktop(width)
        ? 3
        : (MediaQuery.orientationOf(context) == Orientation.landscape ? 3 : 2);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ShopSpacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Items', style: ShopTextStyles.title(size: 20)),
                          const Spacer(),
                          if (_selectionMode)
                            GestureDetector(
                              onTap: _bulkDelete,
                              child: const Icon(
                                LucideIcons.trash2,
                                color: ShopColors.danger,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopSearchBar(
                        controller: _searchController,
                        placeholder: 'Search items',
                        onChanged: (value) {
                          _debouncer.run(() {
                            setState(() => _query = value.trim().toLowerCase());
                          });
                        },
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: ShopSpacing.x1),
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            final selected = _category == category;
                            return GestureDetector(
                              onTap: () => setState(() => _category = category),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? ShopColors.accent.withValues(alpha: 0.2)
                                      : ShopColors.card,
                                  borderRadius: BorderRadius.circular(50),
                                  border: Border.all(color: ShopColors.outline),
                                ),
                                child: Text(
                                  category,
                                  style: ShopTextStyles.caption().copyWith(
                                    color: selected
                                        ? ShopColors.accent
                                        : ShopColors.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: itemsAsync.when(
                    data: (items) {
                      final filtered = items.where((item) {
                        final matchesQuery = item.name.toLowerCase().contains(
                          _query,
                        );
                        final matchesCategory =
                            _category == 'All' || item.category == _category;
                        return matchesQuery && matchesCategory;
                      }).toList();

                      if (filtered.isEmpty) {
                        return const ShopEmptyState(
                          title: 'No items',
                          subtitle: 'Add items to start tracking stock.',
                          icon: LucideIcons.package,
                        );
                      }

                      return GridView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: ShopSpacing.x3,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: ShopSpacing.x2,
                          mainAxisSpacing: ShopSpacing.x2,
                          childAspectRatio: 0.95,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final stockColor = item.stockQty > 20
                              ? ShopColors.success
                              : item.stockQty > 5
                              ? ShopColors.warning
                              : ShopColors.danger;

                          return Dismissible(
                            key: ValueKey(item.id),
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(
                                left: ShopSpacing.x3,
                              ),
                              color: ShopColors.accent.withValues(alpha: 0.2),
                              child: const Icon(
                                LucideIcons.edit3,
                                color: ShopColors.accent,
                              ),
                            ),
                            secondaryBackground: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(
                                right: ShopSpacing.x3,
                              ),
                              color: ShopColors.danger.withValues(alpha: 0.2),
                              child: const Icon(
                                LucideIcons.trash2,
                                color: ShopColors.danger,
                              ),
                            ),
                            confirmDismiss: (direction) async {
                              if (direction == DismissDirection.startToEnd) {
                                await showItemFormSheet(
                                  context,
                                  ref: ref,
                                  item: item,
                                );
                                return false;
                              }

                              return await showCupertinoDialog<bool>(
                                    context: context,
                                    builder: (context) => CupertinoAlertDialog(
                                      title: const Text('Delete item?'),
                                      content: const Text(
                                        'This action cannot be undone.',
                                      ),
                                      actions: [
                                        CupertinoDialogAction(
                                          onPressed: () =>
                                              Navigator.of(context).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        CupertinoDialogAction(
                                          isDestructiveAction: true,
                                          onPressed: () =>
                                              Navigator.of(context).pop(true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  ) ??
                                  false;
                            },
                            onDismissed: (_) async {
                              await ref
                                  .read(databaseProvider)
                                  .deleteItemById(item.id);
                              if (mounted) {
                                showShopToast(context, 'Item deleted');
                              }
                            },
                            child: GestureDetector(
                              onLongPress: () => _toggleSelection(item.id),
                              onTap: _selectionMode
                                  ? () => _toggleSelection(item.id)
                                  : null,
                              child: Stack(
                                children: [
                                  ShopCard(
                                    onTap: _selectionMode
                                        ? () => _toggleSelection(item.id)
                                        : () => showItemFormSheet(
                                            context,
                                            ref: ref,
                                            item: item,
                                          ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                style: ShopTextStyles.body(
                                                  size: 15,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: stockColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${formatCurrency(item.pricePerUnit)}/${item.unit}',
                                          style: ShopTextStyles.caption(),
                                        ),
                                        const Spacer(),
                                        Text(
                                          'Stock: ${item.stockQty.toStringAsFixed(1)}',
                                          style: ShopTextStyles.caption()
                                              .copyWith(color: stockColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_selected.contains(item.id))
                                    Positioned(
                                      right: 12,
                                      top: 12,
                                      child: Container(
                                        width: 18,
                                        height: 18,
                                        decoration: const BoxDecoration(
                                          color: ShopColors.accent,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          LucideIcons.check,
                                          size: 12,
                                          color: ShopColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CupertinoActivityIndicator()),
                    error: (_, __) => const ShopEmptyState(
                      title: 'Unable to load',
                      subtitle: 'Please try again later.',
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: ShopSpacing.x3,
              bottom: ShopSpacing.x3,
              child: _AddButton(
                onTap: () => showItemFormSheet(context, ref: ref),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatefulWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.94 : 1,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: ShopColors.accent,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: ShopColors.accent.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(LucideIcons.plus, color: ShopColors.textPrimary),
        ),
      ),
    );
  }
}
