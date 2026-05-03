import 'package:drift/drift.dart' as drift;
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/database_providers.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/order_status_badge.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_toast.dart';
import '../../db/database.dart';
import '../settings/print_invoice.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersStreamProvider);
    final orderItemsAsync = ref.watch(orderItemsStreamProvider(orderId));
    final itemsAsync = ref.watch(itemsStreamProvider);
    final customersAsync = ref.watch(customersStreamProvider);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: ordersAsync.when(
          data: (orders) {
            final order = orders.firstWhere((order) => order.id == orderId);
            Customer? customer;
            final customers = customersAsync.value ?? [];
            for (final entry in customers) {
              if (entry.id == order.customerId) {
                customer = entry;
                break;
              }
            }
            final items = itemsAsync.value ?? [];

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ShopSpacing.x3),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: const Icon(
                          LucideIcons.chevronLeft,
                          color: ShopColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: ShopSpacing.x2),
                      Text(
                        'Order #${order.id}',
                        style: ShopTextStyles.title(size: 18),
                      ),
                      const Spacer(),
                      OrderStatusBadge(status: order.status),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(ShopSpacing.x3),
                    children: [
                      ShopCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Customer', style: ShopTextStyles.caption()),
                            const SizedBox(height: 6),
                            Text(
                              customer?.name ?? order.supplierName ?? 'Walk-in',
                              style: ShopTextStyles.body(),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatDate(order.date),
                              style: ShopTextStyles.caption(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      Text('Items', style: ShopTextStyles.title(size: 16)),
                      const SizedBox(height: ShopSpacing.x2),
                      orderItemsAsync.when(
                        data: (orderItems) {
                          return Column(
                            children: orderItems.map((orderItem) {
                              final item = items.firstWhere(
                                (item) => item.id == orderItem.itemId,
                                orElse: () => Item(
                                  id: orderItem.itemId,
                                  name: 'Item ${orderItem.itemId}',
                                  unit: '-',
                                  pricePerUnit: orderItem.unitPrice,
                                  stockQty: 0,
                                  category: '',
                                  barcode: null,
                                  createdAt: DateTime.now(),
                                ),
                              );
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: ShopSpacing.x2,
                                ),
                                child: ShopCard(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: ShopTextStyles.body(),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              '${orderItem.quantity} ${item.unit} x ${formatCurrency(orderItem.unitPrice)}',
                                              style: ShopTextStyles.caption(),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        formatCurrency(orderItem.total),
                                        style: ShopTextStyles.number(size: 14),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const CupertinoActivityIndicator(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total', style: ShopTextStyles.body()),
                            Text(
                              formatCurrency(order.totalAmount),
                              style: ShopTextStyles.number(size: 18),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ShopSpacing.x3),
                      Row(
                        children: [
                          Expanded(
                            child: ShopButton(
                              label: 'Edit',
                              isPrimary: false,
                              onTap: () async {
                                final controller = TextEditingController(
                                  text: order.notes ?? '',
                                );
                                await showCupertinoModalPopup<void>(
                                  context: context,
                                  builder: (context) {
                                    return Container(
                                      height: 240,
                                      color: ShopColors.card,
                                      padding: const EdgeInsets.all(
                                        ShopSpacing.x3,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            'Edit Notes',
                                            style: ShopTextStyles.title(
                                              size: 16,
                                            ),
                                          ),
                                          const SizedBox(
                                            height: ShopSpacing.x2,
                                          ),
                                          CupertinoTextField(
                                            controller: controller,
                                          ),
                                          const SizedBox(
                                            height: ShopSpacing.x2,
                                          ),
                                          ShopButton(
                                            label: 'Save',
                                            onTap: () async {
                                              final updated = order.copyWith(
                                                notes: drift.Value(
                                                  controller.text,
                                                ),
                                              );
                                              await ref
                                                  .read(databaseProvider)
                                                  .updateOrderEntry(updated);
                                              if (context.mounted)
                                                Navigator.of(context).pop();
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: ShopSpacing.x2),
                          Expanded(
                            child: ShopButton(
                              label: 'Mark Paid',
                              onTap: order.status == 'credit'
                                  ? () async {
                                      await ref
                                          .read(databaseProvider)
                                          .markOrderPaid(order.id);
                                      if (context.mounted) {
                                        showShopToast(
                                          context,
                                          'Order marked paid',
                                        );
                                      }
                                    }
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      Row(
                        children: [
                          Expanded(
                            child: ShopButton(
                              label: 'Print',
                              isPrimary: false,
                              onTap: () => printInvoice(context, ref, order.id),
                            ),
                          ),
                          const SizedBox(width: ShopSpacing.x2),
                          Expanded(
                            child: ShopButton(
                              label: 'Delete',
                              isPrimary: false,
                              onTap: () async {
                                final confirmed =
                                    await showCupertinoDialog<bool>(
                                      context: context,
                                      builder: (context) =>
                                          CupertinoAlertDialog(
                                            title: const Text('Delete order?'),
                                            content: const Text(
                                              'This action cannot be undone.',
                                            ),
                                            actions: [
                                              CupertinoDialogAction(
                                                onPressed: () => Navigator.of(
                                                  context,
                                                ).pop(false),
                                                child: const Text('Cancel'),
                                              ),
                                              CupertinoDialogAction(
                                                isDestructiveAction: true,
                                                onPressed: () => Navigator.of(
                                                  context,
                                                ).pop(true),
                                                child: const Text('Delete'),
                                              ),
                                            ],
                                          ),
                                    ) ??
                                    false;
                                if (!confirmed) return;
                                await ref
                                    .read(databaseProvider)
                                    .deleteOrderWithAdjustments(order.id);
                                if (context.mounted) {
                                  showShopToast(context, 'Order deleted');
                                  context.pop();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (_, __) => const Center(child: Text('Order not found')),
        ),
      ),
    );
  }
}
