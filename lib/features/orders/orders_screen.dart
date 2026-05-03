import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/order_status_badge.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../core/widgets/shop_toggle.dart';
import '../../core/widgets/staggered_fade_in.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _type = 'sale';
  _DateRange? _range;

  Future<void> _pickDateRange() async {
    DateTime start =
        _range?.start ?? DateTime.now().subtract(const Duration(days: 7));
    DateTime end = _range?.end ?? DateTime.now();

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return Container(
          height: 380,
          color: ShopColors.card,
          child: Column(
            children: [
              const SizedBox(height: ShopSpacing.x2),
              Text('Select date range', style: ShopTextStyles.title(size: 16)),
              const SizedBox(height: ShopSpacing.x2),
              Expanded(
                child: CupertinoDatePicker(
                  initialDateTime: start,
                  mode: CupertinoDatePickerMode.date,
                  onDateTimeChanged: (value) => start = value,
                ),
              ),
              Expanded(
                child: CupertinoDatePicker(
                  initialDateTime: end,
                  mode: CupertinoDatePickerMode.date,
                  onDateTimeChanged: (value) => end = value,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(ShopSpacing.x2),
                child: CupertinoButton(
                  child: const Text('Apply'),
                  onPressed: () {
                    setState(() => _range = _DateRange(start, end));
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersStreamProvider);
    final customers = ref.watch(customersStreamProvider);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              child: Row(
                children: [
                  Text('Orders', style: ShopTextStyles.title(size: 20)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _pickDateRange,
                    child: const Icon(
                      LucideIcons.calendar,
                      color: ShopColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
              child: ShopToggle(
                options: const ['sale', 'purchase'],
                value: _type,
                onChanged: (value) => setState(() => _type = value),
              ),
            ),
            const SizedBox(height: ShopSpacing.x2),
            Expanded(
              child: ordersAsync.when(
                data: (orders) {
                  final filtered = orders.where((order) {
                    final matchesType = order.type == _type;
                    if (_range == null) return matchesType;
                    return matchesType &&
                        order.date.isAfter(
                          _range!.start.subtract(const Duration(days: 1)),
                        ) &&
                        order.date.isBefore(
                          _range!.end.add(const Duration(days: 1)),
                        );
                  }).toList();

                  if (filtered.isEmpty) {
                    return const ShopEmptyState(
                      title: 'No orders',
                      subtitle: 'Create a sale or purchase to see it here.',
                    );
                  }

                  final customerMap = {
                    for (final customer in customers.value ?? [])
                      customer.id: customer.name,
                  };

                  return ListView.separated(
                    padding: const EdgeInsets.all(ShopSpacing.x3),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: ShopSpacing.x2),
                    itemBuilder: (context, index) {
                      final order = filtered[index];
                      return StaggeredFadeIn(
                        index: index,
                        child: ShopCard(
                          onTap: () => context.go('/orders/${order.id}'),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order #${order.id}',
                                      style: ShopTextStyles.body(),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      customerMap[order.customerId] ??
                                          order.supplierName ??
                                          'Walk-in',
                                      style: ShopTextStyles.caption(),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      formatDate(order.date),
                                      style: ShopTextStyles.caption(),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  OrderStatusBadge(status: order.status),
                                  const SizedBox(height: 8),
                                  Text(
                                    formatCurrency(order.totalAmount),
                                    style: ShopTextStyles.number(size: 16),
                                  ),
                                ],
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
            Padding(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/orders/new?sale=true'),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: ShopColors.accent,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Center(
                          child: Text(
                            'New Sale',
                            style: ShopTextStyles.body(weight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: ShopSpacing.x2),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/orders/new?sale=false'),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: ShopColors.card,
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(color: ShopColors.outline),
                        ),
                        child: Center(
                          child: Text(
                            'New Purchase',
                            style: ShopTextStyles.body(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateRange {
  const _DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;
}
