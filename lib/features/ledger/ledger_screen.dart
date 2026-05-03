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
import '../../core/utils/debouncer.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/shop_bottom_sheet.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../core/widgets/shop_search_bar.dart';
import '../../core/widgets/shop_input.dart';
import '../../core/widgets/shop_toast.dart';
import '../../core/widgets/staggered_fade_in.dart';
import '../../db/database.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final _searchController = TextEditingController();
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 300));
  String _query = '';

  Future<void> _showAddCustomer() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    await showShopBottomSheet(
      context,
      child: Padding(
        padding: const EdgeInsets.all(ShopSpacing.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add Customer', style: ShopTextStyles.title(size: 18)),
            const SizedBox(height: ShopSpacing.x3),
            ShopInput(controller: nameController, placeholder: 'Name'),
            const SizedBox(height: ShopSpacing.x2),
            ShopInput(
              controller: phoneController,
              placeholder: 'Phone',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: ShopSpacing.x2),
            ShopInput(controller: addressController, placeholder: 'Address'),
            const SizedBox(height: ShopSpacing.x3),
            ShopButton(
              label: 'Save Customer',
              onTap: () async {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                if (name.isEmpty || phone.isEmpty) {
                  showShopToast(context, 'Enter name and phone');
                  return;
                }
                await ref
                    .read(databaseProvider)
                    .addCustomer(
                      CustomersCompanion.insert(
                        name: name,
                        phone: phone,
                        address: addressController.text.trim().isEmpty
                            ? const drift.Value.absent()
                            : drift.Value(addressController.text.trim()),
                      ),
                    );
                if (context.mounted) {
                  Navigator.of(context).pop();
                  showShopToast(context, 'Customer added');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersStreamProvider);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ShopSpacing.x3),
                  child: Text(
                    'Customer Ledger',
                    style: ShopTextStyles.title(size: 20),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ShopSpacing.x3,
                  ),
                  child: ShopSearchBar(
                    controller: _searchController,
                    placeholder: 'Search customers',
                    onChanged: (value) =>
                        _debouncer.run(() => setState(() => _query = value)),
                  ),
                ),
                const SizedBox(height: ShopSpacing.x2),
                Expanded(
                  child: customersAsync.when(
                    data: (customers) {
                      final filtered = customers
                          .where(
                            (customer) =>
                                customer.name.toLowerCase().contains(
                                  _query.toLowerCase(),
                                ) ||
                                customer.phone.contains(_query),
                          )
                          .toList();

                      if (filtered.isEmpty) {
                        return const ShopEmptyState(
                          title: 'No customers',
                          subtitle: 'Add customers to manage ledger.',
                          icon: LucideIcons.user,
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(ShopSpacing.x3),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: ShopSpacing.x2),
                        itemBuilder: (context, index) {
                          final customer = filtered[index];
                          final balanceColor = customer.balance > 0
                              ? ShopColors.warning
                              : ShopColors.success;
                          return StaggeredFadeIn(
                            index: index,
                            child: ShopCard(
                              onTap: () => context.go('/ledger/${customer.id}'),
                              child: Row(
                                children: [
                                  const Icon(
                                    LucideIcons.user,
                                    color: ShopColors.accent,
                                  ),
                                  const SizedBox(width: ShopSpacing.x2),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          customer.name,
                                          style: ShopTextStyles.body(),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          customer.phone,
                                          style: ShopTextStyles.caption(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatCurrency(customer.balance),
                                    style: ShopTextStyles.number(
                                      size: 14,
                                    ).copyWith(color: balanceColor),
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
              child: GestureDetector(
                onTap: _showAddCustomer,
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
                  child: const Icon(
                    LucideIcons.plus,
                    color: ShopColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
