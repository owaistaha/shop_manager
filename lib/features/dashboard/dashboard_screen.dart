import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/providers/settings_provider.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_total.dart';
import '../../core/widgets/order_status_badge.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../core/widgets/shop_loader.dart';
import '../../core/widgets/shop_stat_card.dart';
import '../../core/widgets/staggered_fade_in.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider).value;
    final shopName = settings?.shopName ?? 'Shop Manager';
    final todaySales = ref.watch(todaySalesTotalStreamProvider);
    final todayOrders = ref.watch(todayOrdersCountStreamProvider);
    final pendingDues = ref.watch(pendingDuesTotalStreamProvider);
    final items = ref.watch(itemsStreamProvider);
    final recentOrders = ref.watch(recentOrdersStreamProvider);
    final topItems = ref.watch(topItemsThisWeekStreamProvider);
    final customers = ref.watch(customersStreamProvider);

    final lowStockThreshold = settings?.lowStockThreshold ?? 5;

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () async {}),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(ShopSpacing.x3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(shopName, style: ShopTextStyles.title(size: 20)),
                    GestureDetector(
                      onTap: () => context.push('/settings'),
                      child: const Icon(
                        LucideIcons.settings,
                        color: ShopColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
                child: ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TODAY\'S SALES', style: ShopTextStyles.caption()),
                      const SizedBox(height: ShopSpacing.x1),
                      todaySales.when(
                        data: (value) => AnimatedTotal(
                          value: value,
                          formatter: (amount) => formatCurrency(amount),
                          textStyle: ShopTextStyles.number(size: 32),
                        ),
                        loading: () => const ShopLoader(count: 1),
                        error: (_, __) => Text(
                          '₹0.00',
                          style: ShopTextStyles.number(size: 32),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: ShopSpacing.x2,
                  crossAxisSpacing: ShopSpacing.x2,
                  childAspectRatio: 1.1,
                ),
                delegate: SliverChildListDelegate([
                  ShopStatCard(
                    label: 'Today\'s Orders',
                    value: todayOrders.when(
                      data: (value) => value.toString(),
                      loading: () => '--',
                      error: (_, __) => '0',
                    ),
                    icon: LucideIcons.receipt,
                    onTap: () => context.go('/orders'),
                  ),
                  ShopStatCard(
                    label: 'Pending Dues',
                    value: pendingDues.when(
                      data: (value) => formatCurrency(value),
                      loading: () => '--',
                      error: (_, __) => formatCurrency(0),
                    ),
                    icon: LucideIcons.wallet,
                    onTap: () => context.go('/ledger'),
                  ),
                  ShopStatCard(
                    label: 'Low Stock',
                    value: items.when(
                      data: (items) => items
                          .where((item) => item.stockQty < lowStockThreshold)
                          .length
                          .toString(),
                      loading: () => '--',
                      error: (_, __) => '0',
                    ),
                    icon: LucideIcons.alertTriangle,
                    onTap: () => context.go('/items'),
                  ),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Orders',
                      style: ShopTextStyles.title(size: 16),
                    ),
                    const SizedBox(height: ShopSpacing.x2),
                    SizedBox(
                      height: 140,
                      child: recentOrders.when(
                        data: (orders) {
                          if (orders.isEmpty) {
                            return const ShopEmptyState(
                              title: 'No orders yet',
                              subtitle: 'Your recent orders will appear here.',
                            );
                          }

                          final customerMap = {
                            for (final customer in customers.value ?? [])
                              customer.id: customer.name,
                          };

                          return ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: orders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: ShopSpacing.x2),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              return SizedBox(
                                width: 220,
                                child: StaggeredFadeIn(
                                  index: index,
                                  child: ShopCard(
                                    onTap: () =>
                                        context.go('/orders/${order.id}'),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Order #${order.id}',
                                          style: ShopTextStyles.body(),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          customerMap[order.customerId] ??
                                              order.supplierName ??
                                              'Walk-in',
                                          style: ShopTextStyles.caption(),
                                        ),
                                        const Spacer(),
                                        OrderStatusBadge(status: order.status),
                                        const SizedBox(height: 8),
                                        Text(
                                          formatCurrency(order.totalAmount),
                                          style: ShopTextStyles.number(
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        loading: () => const ShopLoader(count: 2),
                        error: (_, __) => const ShopEmptyState(
                          title: 'Unable to load',
                          subtitle: 'Check your data connection.',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(ShopSpacing.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Best Sellers (7d)',
                      style: ShopTextStyles.title(size: 16),
                    ),
                    const SizedBox(height: ShopSpacing.x2),
                    topItems.when(
                      data: (items) {
                        if (items.isEmpty) {
                          return const ShopEmptyState(
                            title: 'No sales yet',
                            subtitle: 'Start selling to see best sellers.',
                          );
                        }
                        return Column(
                          children: items
                              .asMap()
                              .entries
                              .map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: ShopSpacing.x2,
                                  ),
                                  child: StaggeredFadeIn(
                                    index: entry.key,
                                    child: ShopCard(
                                      child: Row(
                                        children: [
                                          const Icon(
                                            LucideIcons.star,
                                            color: ShopColors.gold,
                                          ),
                                          const SizedBox(width: ShopSpacing.x2),
                                          Expanded(
                                            child: Text(
                                              entry.value.name,
                                              style: ShopTextStyles.body(),
                                            ),
                                          ),
                                          Text(
                                            '${entry.value.quantity.toStringAsFixed(1)} ${entry.value.unit}',
                                            style: ShopTextStyles.caption(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                      loading: () => const ShopLoader(count: 3),
                      error: (_, __) => const ShopEmptyState(
                        title: 'Unable to load',
                        subtitle: 'Please try again.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
