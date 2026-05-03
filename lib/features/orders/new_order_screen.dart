import 'package:drift/drift.dart' as drift;
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lottie/lottie.dart';

import '../../core/providers/database_providers.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_input.dart';
import '../../core/widgets/shop_toggle.dart';
import '../../core/widgets/shop_toast.dart';
import '../../db/database.dart';
import '../../db/models.dart';
import '../settings/print_invoice.dart';

class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key, required this.isSale});

  final bool isSale;

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  int _step = 0;
  bool _saving = false;
  bool _success = false;
  int? _orderId;
  Customer? _selectedCustomer;
  final _supplierController = TextEditingController();
  final _noteController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _customerAddressController = TextEditingController();
  final List<_OrderLine> _lines = [];
  String _paymentStatus = 'paid';
  String _paymentMode = 'cash';

  @override
  void dispose() {
    _supplierController.dispose();
    _noteController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _customerAddressController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  double get _grandTotal {
    return _lines.fold(0, (sum, line) => sum + line.total);
  }

  bool get _hasInvalidLine {
    return _lines.any((line) => line.quantity <= 0 || line.unitPrice <= 0);
  }

  bool get _canProceedFromCustomerStep {
    if (widget.isSale) return true;
    return _supplierController.text.trim().isNotEmpty;
  }

  bool get _canProceedFromItemsStep {
    return _lines.isNotEmpty && !_hasInvalidLine;
  }

  bool get _canSaveOrder {
    final needsCustomer =
        widget.isSale &&
        _paymentStatus == 'credit' &&
        _selectedCustomer == null;
    return _canProceedFromItemsStep && !needsCustomer;
  }

  bool get _isStepActionEnabled {
    if (_saving) return false;
    if (_step == 0) return _canProceedFromCustomerStep;
    if (_step == 1) return _canProceedFromItemsStep;
    return _canSaveOrder;
  }

  Future<void> _addCustomer() async {
    final name = _customerNameController.text.trim();
    final phone = _customerPhoneController.text.trim();
    final address = _customerAddressController.text.trim();
    if (name.isEmpty || phone.isEmpty) {
      showShopToast(context, 'Enter name and phone');
      return;
    }

    final db = ref.read(databaseProvider);
    final id = await db.addCustomer(
      CustomersCompanion.insert(
        name: name,
        phone: phone,
        address: address.isEmpty
            ? const drift.Value.absent()
            : drift.Value(address),
      ),
    );
    final customer = Customer(
      id: id,
      name: name,
      phone: phone,
      address: address.isEmpty ? null : address,
      balance: 0,
      createdAt: DateTime.now(),
    );
    setState(() => _selectedCustomer = customer);
    showShopToast(context, 'Customer added');
  }

  void _addLine(Item item) {
    final existingIndex = _lines.indexWhere((line) => line.item.id == item.id);
    if (existingIndex != -1) {
      showShopToast(context, 'Item already added');
      return;
    }
    setState(() {
      _lines.add(_OrderLine(item));
    });
  }

  Future<void> _saveOrder() async {
    if (_lines.isEmpty) {
      showShopToast(context, 'Add at least one item');
      return;
    }

    if (_hasInvalidLine) {
      showShopToast(context, 'Enter valid qty and price');
      return;
    }

    if (widget.isSale &&
        _paymentStatus == 'credit' &&
        _selectedCustomer == null) {
      showShopToast(context, 'Select a customer for credit');
      return;
    }

    if (!widget.isSale && _supplierController.text.trim().isEmpty) {
      showShopToast(context, 'Enter supplier name');
      return;
    }

    setState(() => _saving = true);

    final db = ref.read(databaseProvider);
    final lines = _lines
        .map(
          (line) => OrderLineInput(
            itemId: line.item.id,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
          ),
        )
        .toList();

    final total = _grandTotal;
    final status = widget.isSale ? _paymentStatus : 'received';
    final payment =
        widget.isSale && _paymentStatus == 'paid' && _selectedCustomer != null
        ? PaymentInput(
            customerId: _selectedCustomer!.id,
            amount: total,
            mode: _paymentMode,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
          )
        : null;

    final orderId = await db.createOrderWithItems(
      type: widget.isSale ? 'sale' : 'purchase',
      customerId: widget.isSale ? _selectedCustomer?.id : null,
      supplierName: widget.isSale ? null : _supplierController.text.trim(),
      lines: lines,
      totalAmount: total,
      status: status,
      notes: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      payment: payment,
    );

    setState(() {
      _saving = false;
      _success = true;
      _orderId = orderId;
    });
  }

  void _reset() {
    setState(() {
      _step = 0;
      _success = false;
      _orderId = null;
      _selectedCustomer = null;
      _lines.clear();
      _supplierController.clear();
      _noteController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(itemsStreamProvider);
    final customersAsync = ref.watch(customersStreamProvider);

    if (_success) {
      return _SuccessScreen(
        isSale: widget.isSale,
        orderId: _orderId,
        onHome: () => context.go('/dashboard'),
        onNew: _reset,
      );
    }

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: Column(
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
                    widget.isSale ? 'New Sale' : 'New Purchase',
                    style: ShopTextStyles.title(size: 18),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
              child: Row(
                children: [
                  _StepDot(active: _step >= 0, label: 'Customer'),
                  const SizedBox(width: 8),
                  _StepDot(active: _step >= 1, label: 'Items'),
                  const SizedBox(width: 8),
                  _StepDot(active: _step >= 2, label: 'Payment'),
                ],
              ),
            ),
            const SizedBox(height: ShopSpacing.x2),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _step == 0
                    ? _CustomerStep(
                        isSale: widget.isSale,
                        selectedCustomer: _selectedCustomer,
                        customersAsync: customersAsync,
                        onSelectCustomer: (customer) =>
                            setState(() => _selectedCustomer = customer),
                        supplierController: _supplierController,
                        customerNameController: _customerNameController,
                        customerPhoneController: _customerPhoneController,
                        customerAddressController: _customerAddressController,
                        onAddCustomer: _addCustomer,
                      )
                    : _step == 1
                    ? _ItemsStep(
                        itemsAsync: itemsAsync,
                        lines: _lines,
                        onAdd: _addLine,
                        onRemove: (line) {
                          setState(() => _lines.remove(line));
                        },
                        onChanged: () => setState(() {}),
                      )
                    : _PaymentStep(
                        isSale: widget.isSale,
                        total: _grandTotal,
                        paymentStatus: _paymentStatus,
                        paymentMode: _paymentMode,
                        noteController: _noteController,
                        onStatusChanged: (value) =>
                            setState(() => _paymentStatus = value),
                        onModeChanged: (value) =>
                            setState(() => _paymentMode = value),
                      ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              decoration: const BoxDecoration(
                color: ShopColors.card,
                border: Border(top: BorderSide(color: ShopColors.outline)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Grand Total', style: ShopTextStyles.caption()),
                      Text(
                        formatCurrency(_grandTotal),
                        style: ShopTextStyles.number(size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  Row(
                    children: [
                      if (_step > 0)
                        Expanded(
                          child: ShopButton(
                            label: 'Back',
                            isPrimary: false,
                            onTap: () => setState(() => _step -= 1),
                          ),
                        ),
                      if (_step > 0) const SizedBox(width: ShopSpacing.x2),
                      Expanded(
                        child: ShopButton(
                          label: _step == 2 ? 'Save' : 'Next',
                          isLoading: _saving,
                          onTap: _isStepActionEnabled
                              ? () {
                                  if (_step == 2) {
                                    _saveOrder();
                                  } else {
                                    setState(() => _step += 1);
                                  }
                                }
                              : null,
                        ),
                      ),
                    ],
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

class _StepDot extends StatelessWidget {
  const _StepDot({required this.active, required this.label});

  final bool active;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? ShopColors.accent : ShopColors.outline,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: ShopTextStyles.caption()),
      ],
    );
  }
}

class _CustomerStep extends StatelessWidget {
  const _CustomerStep({
    required this.isSale,
    required this.selectedCustomer,
    required this.customersAsync,
    required this.onSelectCustomer,
    required this.supplierController,
    required this.customerNameController,
    required this.customerPhoneController,
    required this.customerAddressController,
    required this.onAddCustomer,
  });

  final bool isSale;
  final Customer? selectedCustomer;
  final AsyncValue<List<Customer>> customersAsync;
  final ValueChanged<Customer?> onSelectCustomer;
  final TextEditingController supplierController;
  final TextEditingController customerNameController;
  final TextEditingController customerPhoneController;
  final TextEditingController customerAddressController;
  final VoidCallback onAddCustomer;

  @override
  Widget build(BuildContext context) {
    if (!isSale) {
      return Padding(
        padding: const EdgeInsets.all(ShopSpacing.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Supplier Name', style: ShopTextStyles.caption()),
            const SizedBox(height: ShopSpacing.x2),
            ShopInput(
              controller: supplierController,
              placeholder: 'Supplier name',
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(ShopSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Customer', style: ShopTextStyles.caption()),
          const SizedBox(height: ShopSpacing.x2),
          TypeAheadField<Customer>(
            suggestionsCallback: (pattern) async {
              final customers = customersAsync.value ?? [];
              return customers
                  .where(
                    (customer) =>
                        customer.name.toLowerCase().contains(
                          pattern.toLowerCase(),
                        ) ||
                        customer.phone.contains(pattern),
                  )
                  .toList();
            },
            builder: (context, controller, focusNode) {
              return ShopInput(
                controller: controller,
                placeholder: 'Search customers',
                onChanged: (_) {},
                suffix: const Icon(
                  LucideIcons.search,
                  color: ShopColors.textSecondary,
                ),
              );
            },
            itemBuilder: (context, customer) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Text(customer.name, style: ShopTextStyles.body()),
              );
            },
            onSelected: (customer) => onSelectCustomer(customer),
          ),
          const SizedBox(height: ShopSpacing.x2),
          GestureDetector(
            onTap: () => onSelectCustomer(null),
            child: Row(
              children: [
                Icon(
                  selectedCustomer == null
                      ? LucideIcons.checkCircle2
                      : LucideIcons.circle,
                  color: ShopColors.accent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text('Walk-in Customer', style: ShopTextStyles.body()),
              ],
            ),
          ),
          const SizedBox(height: ShopSpacing.x3),
          Text('Quick Add Customer', style: ShopTextStyles.caption()),
          const SizedBox(height: ShopSpacing.x2),
          ShopInput(controller: customerNameController, placeholder: 'Name'),
          const SizedBox(height: ShopSpacing.x2),
          ShopInput(controller: customerPhoneController, placeholder: 'Phone'),
          const SizedBox(height: ShopSpacing.x2),
          ShopInput(
            controller: customerAddressController,
            placeholder: 'Address',
          ),
          const SizedBox(height: ShopSpacing.x2),
          ShopButton(
            label: 'Add Customer',
            onTap: onAddCustomer,
            isPrimary: false,
          ),
        ],
      ),
    );
  }
}

class _ItemsStep extends StatelessWidget {
  const _ItemsStep({
    required this.itemsAsync,
    required this.lines,
    required this.onAdd,
    required this.onRemove,
    required this.onChanged,
  });

  final AsyncValue<List<Item>> itemsAsync;
  final List<_OrderLine> lines;
  final ValueChanged<Item> onAdd;
  final ValueChanged<_OrderLine> onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ShopSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TypeAheadField<Item>(
            suggestionsCallback: (pattern) async {
              final items = itemsAsync.value ?? [];
              return items
                  .where(
                    (item) =>
                        item.name.toLowerCase().contains(pattern.toLowerCase()),
                  )
                  .toList();
            },
            builder: (context, controller, focusNode) {
              return ShopInput(
                controller: controller,
                placeholder: 'Search items',
                suffix: const Icon(
                  LucideIcons.search,
                  color: ShopColors.textSecondary,
                ),
              );
            },
            itemBuilder: (context, item) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(item.name, style: ShopTextStyles.body()),
                    ),
                    Text(
                      formatCurrency(item.pricePerUnit),
                      style: ShopTextStyles.caption(),
                    ),
                  ],
                ),
              );
            },
            onSelected: onAdd,
          ),
          const SizedBox(height: ShopSpacing.x2),
          Expanded(
            child: ListView.separated(
              itemCount: lines.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: ShopSpacing.x2),
              itemBuilder: (context, index) {
                final line = lines[index];
                return ShopCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              line.item.name,
                              style: ShopTextStyles.body(),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => onRemove(line),
                            child: const Icon(
                              LucideIcons.x,
                              color: ShopColors.danger,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      Row(
                        children: [
                          Expanded(
                            child: ShopInput(
                              controller: line.qtyController,
                              placeholder: 'Qty',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => onChanged(),
                            ),
                          ),
                          const SizedBox(width: ShopSpacing.x2),
                          Expanded(
                            child: ShopInput(
                              controller: line.priceController,
                              placeholder: 'Unit price',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => onChanged(),
                            ),
                          ),
                          const SizedBox(width: ShopSpacing.x2),
                          Text(line.item.unit, style: ShopTextStyles.caption()),
                        ],
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Row Total', style: ShopTextStyles.caption()),
                          Text(
                            formatCurrency(line.total),
                            style: ShopTextStyles.number(size: 14),
                          ),
                        ],
                      ),
                    ],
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

class _PaymentStep extends StatelessWidget {
  const _PaymentStep({
    required this.isSale,
    required this.total,
    required this.paymentStatus,
    required this.paymentMode,
    required this.noteController,
    required this.onStatusChanged,
    required this.onModeChanged,
  });

  final bool isSale;
  final double total;
  final String paymentStatus;
  final String paymentMode;
  final TextEditingController noteController;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String> onModeChanged;

  @override
  Widget build(BuildContext context) {
    if (!isSale) {
      return Padding(
        padding: const EdgeInsets.all(ShopSpacing.x3),
        child: ShopInput(controller: noteController, placeholder: 'Notes'),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(ShopSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payment', style: ShopTextStyles.caption()),
          const SizedBox(height: ShopSpacing.x2),
          ShopToggle(
            options: const ['paid', 'credit'],
            value: paymentStatus,
            onChanged: onStatusChanged,
          ),
          const SizedBox(height: ShopSpacing.x2),
          if (paymentStatus == 'paid')
            Wrap(
              spacing: ShopSpacing.x1,
              children: ['cash', 'upi', 'bank']
                  .map(
                    (mode) => GestureDetector(
                      onTap: () => onModeChanged(mode),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: paymentMode == mode
                              ? ShopColors.accent.withValues(alpha: 0.2)
                              : ShopColors.card,
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(color: ShopColors.outline),
                        ),
                        child: Text(
                          mode.toUpperCase(),
                          style: ShopTextStyles.caption().copyWith(
                            color: paymentMode == mode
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
            placeholder: 'Notes (optional)',
          ),
          const SizedBox(height: ShopSpacing.x2),
          Text(
            'Total: ${formatCurrency(total)}',
            style: ShopTextStyles.number(size: 18),
          ),
        ],
      ),
    );
  }
}

class _SuccessScreen extends ConsumerWidget {
  const _SuccessScreen({
    required this.isSale,
    required this.orderId,
    required this.onHome,
    required this.onNew,
  });

  final bool isSale;
  final int? orderId;
  final VoidCallback onHome;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: ShopSpacing.x5),
            Lottie.asset(
              'assets/lottie/success.json',
              height: 140,
              repeat: false,
            ),
            const SizedBox(height: ShopSpacing.x3),
            Text(
              isSale ? 'Sale saved' : 'Purchase saved',
              style: ShopTextStyles.title(size: 20),
            ),
            const SizedBox(height: ShopSpacing.x2),
            if (orderId != null)
              Text('Order #$orderId', style: ShopTextStyles.caption()),
            const SizedBox(height: ShopSpacing.x4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
              child: Column(
                children: [
                  ShopButton(
                    label: isSale ? 'Print Invoice' : 'Print Summary',
                    onTap: orderId == null
                        ? null
                        : () => printInvoice(context, ref, orderId!),
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  ShopButton(
                    label: 'Share WhatsApp',
                    isPrimary: false,
                    onTap: () => Share.share('Order #$orderId is ready.'),
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  ShopButton(
                    label: isSale ? 'New Sale' : 'New Purchase',
                    isPrimary: false,
                    onTap: onNew,
                  ),
                  const SizedBox(height: ShopSpacing.x2),
                  ShopButton(label: 'Go Home', isPrimary: false, onTap: onHome),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderLine {
  _OrderLine(this.item)
    : qtyController = TextEditingController(text: '1'),
      priceController = TextEditingController(
        text: item.pricePerUnit.toStringAsFixed(2),
      );

  final Item item;
  final TextEditingController qtyController;
  final TextEditingController priceController;

  double get quantity => double.tryParse(qtyController.text) ?? 0;
  double get unitPrice => double.tryParse(priceController.text) ?? 0;
  double get total => quantity * unitPrice;

  void dispose() {
    qtyController.dispose();
    priceController.dispose();
  }
}
