import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/providers/database_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/settings_store.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../core/widgets/shop_input.dart';
import '../../core/widgets/shop_toast.dart';
import '../../db/database.dart';
import '../../db/models.dart';

class LedgerDetailScreen extends ConsumerStatefulWidget {
  const LedgerDetailScreen({super.key, required this.customerId});

  final int customerId;

  @override
  ConsumerState<LedgerDetailScreen> createState() => _LedgerDetailScreenState();
}

class _LedgerDetailScreenState extends ConsumerState<LedgerDetailScreen> {
  Future<void> _addPayment() async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    String mode = 'cash';
    DateTime date = DateTime.now();

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: 420,
              padding: const EdgeInsets.all(ShopSpacing.x3),
              color: ShopColors.background,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Payment', style: ShopTextStyles.title(size: 18)),
                  const SizedBox(height: ShopSpacing.x2),
                  ShopInput(
                    controller: amountController,
                    placeholder: 'Amount',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  Wrap(
                    spacing: ShopSpacing.x1,
                    children: ['cash', 'upi', 'bank']
                        .map(
                          (value) => GestureDetector(
                            onTap: () => setModalState(() => mode = value),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: mode == value
                                    ? ShopColors.accent.withValues(alpha: 0.2)
                                    : ShopColors.card,
                                borderRadius: BorderRadius.circular(50),
                                border: Border.all(color: ShopColors.outline),
                              ),
                              child: Text(
                                value.toUpperCase(),
                                style: ShopTextStyles.caption().copyWith(
                                  color: mode == value
                                      ? ShopColors.accent
                                      : ShopColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  ShopInput(
                    controller: noteController,
                    placeholder: 'Note (optional)',
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  GestureDetector(
                    onTap: () async {
                      await showCupertinoModalPopup<void>(
                        context: context,
                        builder: (context) {
                          return Container(
                            color: ShopColors.card,
                            height: 250,
                            child: CupertinoDatePicker(
                              initialDateTime: date,
                              mode: CupertinoDatePickerMode.date,
                              onDateTimeChanged: (value) {
                                setModalState(() => date = value);
                              },
                            ),
                          );
                        },
                      );
                    },
                    child: ShopCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Date', style: ShopTextStyles.body()),
                          Text(
                            formatDate(date),
                            style: ShopTextStyles.caption(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: ShopSpacing.x3),
                  ShopButton(
                    label: 'Save Payment',
                    onTap: () async {
                      final amount = double.tryParse(
                        amountController.text.trim(),
                      );
                      if (amount == null || amount <= 0) {
                        showShopToast(context, 'Enter a valid amount');
                        return;
                      }
                      await ref
                          .read(databaseProvider)
                          .applyPayment(
                            PaymentInput(
                              customerId: widget.customerId,
                              amount: amount,
                              mode: mode,
                              note: noteController.text.trim().isEmpty
                                  ? null
                                  : noteController.text.trim(),
                              date: date,
                            ),
                          );
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        showShopToast(context, 'Payment added');
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _shareStatement(
    String customerName,
    List<_LedgerEntry> entries,
  ) async {
    final settings =
        ref.read(settingsControllerProvider).value ?? ShopSettings.defaults;
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                settings.shopName,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (settings.address.trim().isNotEmpty)
                pw.Text(settings.address.trim()),
              if (settings.phone.trim().isNotEmpty)
                pw.Text('Phone: ${settings.phone.trim()}'),
              pw.SizedBox(height: 12),
              pw.Text(
                'Statement - $customerName',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Table.fromTextArray(
                headers: ['Date', 'Description', 'Debit', 'Credit', 'Balance'],
                data: entries
                    .map(
                      (entry) => [
                        formatDate(entry.date),
                        entry.description,
                        entry.debit == 0 ? '-' : formatCurrency(entry.debit),
                        entry.credit == 0 ? '-' : formatCurrency(entry.credit),
                        formatCurrency(entry.balance),
                      ],
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );

    final temp = await getTemporaryDirectory();
    final file = File('${temp.path}/statement_${widget.customerId}.pdf');
    await file.writeAsBytes(await doc.save());

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Statement for $customerName');
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersStreamProvider);
    final ordersAsync = ref.watch(ordersStreamProvider);
    final paymentsAsync = ref.watch(paymentsStreamProvider(widget.customerId));

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: customersAsync.when(
          data: (customers) {
            Customer? customer;
            for (final entry in customers) {
              if (entry.id == widget.customerId) {
                customer = entry;
                break;
              }
            }

            if (customer == null) {
              return const Center(child: Text('Customer not found'));
            }
            final safeCustomer = customer;

            final orders =
                ordersAsync.value
                    ?.where(
                      (order) =>
                          order.customerId == widget.customerId &&
                          order.type == 'sale',
                    )
                    .toList() ??
                [];
            final payments = paymentsAsync.value ?? [];

            final entries = <_LedgerEntry>[
              for (final order in orders)
                _LedgerEntry(
                  date: order.date,
                  description: 'Sale #${order.id}',
                  debit: order.totalAmount,
                  credit: 0,
                ),
              for (final payment in payments)
                _LedgerEntry(
                  date: payment.date,
                  description: 'Payment (${payment.mode.toUpperCase()})',
                  debit: 0,
                  credit: payment.amount,
                ),
            ]..sort((a, b) => a.date.compareTo(b.date));

            double running = 0;
            for (final entry in entries) {
              running += entry.debit - entry.credit;
              entry.balance = running;
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ShopSpacing.x3),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Icon(
                          LucideIcons.chevronLeft,
                          color: ShopColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: ShopSpacing.x2),
                      Text(
                        safeCustomer.name,
                        style: ShopTextStyles.title(size: 18),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ShopSpacing.x3,
                  ),
                  child: ShopCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Balance', style: ShopTextStyles.body()),
                        Text(
                          formatCurrency(safeCustomer.balance),
                          style: ShopTextStyles.number(size: 18).copyWith(
                            color: safeCustomer.balance > 0
                                ? ShopColors.warning
                                : ShopColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ShopSpacing.x2),
                Expanded(
                  child: entries.isEmpty
                      ? const ShopEmptyState(
                          title: 'No transactions',
                          subtitle: 'Sales and payments will show here.',
                          icon: LucideIcons.wallet,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(ShopSpacing.x3),
                          itemCount: entries.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: ShopSpacing.x2),
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            return ShopCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.description,
                                          style: ShopTextStyles.body(),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          formatDate(entry.date),
                                          style: ShopTextStyles.caption(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        entry.debit == 0
                                            ? '-'
                                            : formatCurrency(entry.debit),
                                        style: ShopTextStyles.caption(),
                                      ),
                                      Text(
                                        entry.credit == 0
                                            ? '-'
                                            : formatCurrency(entry.credit),
                                        style: ShopTextStyles.caption(),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        formatCurrency(entry.balance),
                                        style: ShopTextStyles.number(size: 12),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(ShopSpacing.x3),
                  child: Row(
                    children: [
                      Expanded(
                        child: ShopButton(
                          label: 'Add Payment',
                          onTap: _addPayment,
                        ),
                      ),
                      const SizedBox(width: ShopSpacing.x2),
                      Expanded(
                        child: ShopButton(
                          label: 'Share Statement',
                          isPrimary: false,
                          onTap: () =>
                              _shareStatement(safeCustomer.name, entries),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (_, __) => const Center(child: Text('Unable to load ledger')),
        ),
      ),
    );
  }
}

class _LedgerEntry {
  _LedgerEntry({
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
  });

  final DateTime date;
  final String description;
  final double debit;
  final double credit;
  double balance = 0;
}
