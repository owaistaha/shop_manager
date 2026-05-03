import 'package:drift/drift.dart' as drift;
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/providers/database_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/widgets/shop_bottom_sheet.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_input.dart';
import '../../core/widgets/shop_toast.dart';
import '../../db/database.dart';

const _units = ['kg', 'litre', 'piece', 'box', 'metre'];
const _categories = ['Grocery', 'Hardware', 'Fabric', 'Other'];

Future<void> showItemFormSheet(
  BuildContext context, {
  required WidgetRef ref,
  Item? item,
}) {
  return showShopBottomSheet(
    context,
    child: ItemFormSheet(item: item, ref: ref),
  );
}

class ItemFormSheet extends ConsumerStatefulWidget {
  const ItemFormSheet({super.key, required this.ref, this.item});

  final WidgetRef ref;
  final Item? item;

  @override
  ConsumerState<ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends ConsumerState<ItemFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _barcodeController;
  String _unit = _units.first;
  String _category = _categories.first;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(
      text: item?.pricePerUnit.toStringAsFixed(2) ?? '',
    );
    _stockController = TextEditingController(
      text: item?.stockQty.toStringAsFixed(2) ?? '',
    );
    _barcodeController = TextEditingController(text: item?.barcode ?? '');
    _unit = item?.unit ?? _unit;
    _category = item?.category ?? _category;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _pickUnit() async {
    final index = _units.indexOf(_unit);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return Container(
          height: 220,
          color: ShopColors.card,
          child: CupertinoPicker(
            scrollController: FixedExtentScrollController(initialItem: index),
            itemExtent: 36,
            onSelectedItemChanged: (value) =>
                setState(() => _unit = _units[value]),
            children: _units
                .map(
                  (unit) =>
                      Center(child: Text(unit, style: ShopTextStyles.body())),
                )
                .toList(),
          ),
        );
      },
    );
  }

  Future<void> _scanBarcode() async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return Container(
          height: 380,
          color: ShopColors.background,
          child: Column(
            children: [
              const SizedBox(height: ShopSpacing.x2),
              Text('Scan barcode', style: ShopTextStyles.title(size: 16)),
              const SizedBox(height: ShopSpacing.x2),
              Expanded(
                child: MobileScanner(
                  onDetect: (capture) {
                    if (capture.barcodes.isEmpty) return;
                    final code = capture.barcodes.first.rawValue;
                    if (code == null || code.isEmpty) return;
                    _barcodeController.text = code;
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

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final stock = double.tryParse(_stockController.text.trim());

    if (name.isEmpty || price == null || stock == null) {
      setState(() => _error = 'Please fill all required fields.');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final db = widget.ref.read(databaseProvider);
    if (widget.item == null) {
      await db.addItem(
        ItemsCompanion.insert(
          name: name,
          unit: _unit,
          pricePerUnit: price,
          stockQty: stock,
          category: _category,
          barcode: _barcodeController.text.trim().isEmpty
              ? const drift.Value.absent()
              : drift.Value(_barcodeController.text.trim()),
        ),
      );
    } else {
      final updated = widget.item!.copyWith(
        name: name,
        unit: _unit,
        pricePerUnit: price,
        stockQty: stock,
        category: _category,
        barcode: _barcodeController.text.trim().isEmpty
            ? const drift.Value.absent()
            : drift.Value(_barcodeController.text.trim()),
      );
      await db.updateItemEntry(updated);
    }

    if (mounted) {
      showShopToast(context, 'Item saved');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ShopSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.item == null ? 'Add Item' : 'Edit Item',
            style: ShopTextStyles.title(size: 18),
          ),
          const SizedBox(height: ShopSpacing.x3),
          ShopInput(controller: _nameController, placeholder: 'Item name'),
          const SizedBox(height: ShopSpacing.x2),
          Row(
            children: [
              Expanded(
                child: ShopInput(
                  controller: _priceController,
                  placeholder: 'Price per unit',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textStyle: ShopTextStyles.number(size: 16),
                ),
              ),
              const SizedBox(width: ShopSpacing.x2),
              Expanded(
                child: ShopInput(
                  controller: _stockController,
                  placeholder: 'Stock quantity',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: ShopSpacing.x2),
          ShopInput(
            controller: TextEditingController(text: _unit),
            placeholder: 'Unit',
            readOnly: true,
            onTap: _pickUnit,
            suffix: const Icon(
              LucideIcons.chevronDown,
              color: ShopColors.textSecondary,
            ),
          ),
          const SizedBox(height: ShopSpacing.x2),
          Wrap(
            spacing: ShopSpacing.x1,
            children: _categories
                .map(
                  (category) => GestureDetector(
                    onTap: () => setState(() => _category = category),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: category == _category
                            ? ShopColors.accent.withValues(alpha: 0.2)
                            : ShopColors.card,
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(color: ShopColors.outline),
                      ),
                      child: Text(
                        category,
                        style: ShopTextStyles.caption().copyWith(
                          color: category == _category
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
            controller: _barcodeController,
            placeholder: 'Barcode (optional)',
            suffix: GestureDetector(
              onTap: _scanBarcode,
              child: const Icon(
                LucideIcons.scan,
                color: ShopColors.textSecondary,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: ShopSpacing.x2),
            Text(
              _error!,
              style: ShopTextStyles.caption().copyWith(
                color: ShopColors.danger,
              ),
            ),
          ],
          const SizedBox(height: ShopSpacing.x3),
          ShopButton(
            label: _saving ? 'Saving...' : 'Save Item',
            isLoading: _saving,
            onTap: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
