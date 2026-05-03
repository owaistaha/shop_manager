import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers/database_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_input.dart';
import '../../core/widgets/shop_toast.dart';
import '../../core/utils/settings_store.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _shopNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _currencyController = TextEditingController();
  final _thresholdController = TextEditingController();
  bool _synced = false;
  late final ProviderSubscription<AsyncValue<ShopSettings>> _settingsSub;

  @override
  void initState() {
    super.initState();
    _settingsSub = ref.listenManual<AsyncValue<ShopSettings>>(
      settingsControllerProvider,
      (_, __) => _syncControllers(),
    );
  }

  @override
  void dispose() {
    _settingsSub.close();
    _shopNameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _currencyController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  void _syncControllers() {
    final settings = ref.read(settingsControllerProvider).value;
    if (settings == null || _synced) return;
    _shopNameController.text = settings.shopName;
    _addressController.text = settings.address;
    _phoneController.text = settings.phone;
    _currencyController.text = settings.currencySymbol;
    _thresholdController.text = settings.lowStockThreshold.toStringAsFixed(0);
    _synced = true;
  }

  Future<void> _save() async {
    final threshold = double.tryParse(_thresholdController.text.trim()) ?? 5;
    final current = ref.read(settingsControllerProvider).value;
    if (current == null) return;
    final updated = current.copyWith(
      shopName: _shopNameController.text.trim(),
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      currencySymbol: _currencyController.text.trim().isEmpty
          ? '₹'
          : _currencyController.text.trim(),
      lowStockThreshold: threshold,
    );

    await ref.read(settingsControllerProvider.notifier).updateSettings(updated);
    if (mounted) showShopToast(context, 'Settings saved');
  }

  Future<void> _exportData() async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(settingsControllerProvider).value;
    final data = await db.exportToJson();
    data['settings'] = settings?.toJson();

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/shop_backup.json');
    await file.writeAsString(jsonEncode(data));

    await Share.shareXFiles([XFile(file.path)], text: 'Shop Manager backup');
  }

  Future<void> _importData() async {
    final controller = TextEditingController();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return Container(
          color: ShopColors.background,
          padding: const EdgeInsets.all(ShopSpacing.x3),
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Restore Backup', style: ShopTextStyles.title(size: 18)),
              const SizedBox(height: ShopSpacing.x2),
              Text('Paste JSON backup below', style: ShopTextStyles.caption()),
              const SizedBox(height: ShopSpacing.x2),
              Expanded(
                child: CupertinoTextField(
                  controller: controller,
                  maxLines: null,
                  expands: true,
                  style: ShopTextStyles.body(),
                  placeholder: '{...}',
                  decoration: BoxDecoration(
                    color: ShopColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ShopColors.outline),
                  ),
                ),
              ),
              const SizedBox(height: ShopSpacing.x2),
              ShopButton(
                label: 'Import',
                onTap: () async {
                  try {
                    final decoded =
                        jsonDecode(controller.text.trim())
                            as Map<String, dynamic>;
                    await ref.read(databaseProvider).importFromJson(decoded);
                    final settingsJson = decoded['settings'];
                    if (settingsJson is Map<String, dynamic>) {
                      await ref
                          .read(settingsControllerProvider.notifier)
                          .updateSettings(ShopSettings.fromJson(settingsJson));
                    }
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      showShopToast(context, 'Data restored');
                      _synced = false;
                      _syncControllers();
                    }
                  } catch (_) {
                    showShopToast(context, 'Invalid JSON');
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsControllerProvider);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: settingsAsync.when(
          data: (_) {
            return ListView(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        LucideIcons.chevronLeft,
                        color: ShopColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: ShopSpacing.x2),
                    Text('Settings', style: ShopTextStyles.title(size: 20)),
                  ],
                ),
                const SizedBox(height: ShopSpacing.x3),
                ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Shop Info', style: ShopTextStyles.title(size: 16)),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopInput(
                        controller: _shopNameController,
                        placeholder: 'Shop name',
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopInput(
                        controller: _addressController,
                        placeholder: 'Address',
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopInput(
                        controller: _phoneController,
                        placeholder: 'Phone',
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x2),
                ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Preferences',
                        style: ShopTextStyles.title(size: 16),
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopInput(
                        controller: _currencyController,
                        placeholder: 'Currency symbol',
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopInput(
                        controller: _thresholdController,
                        placeholder: 'Low stock threshold',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x2),
                ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Data', style: ShopTextStyles.title(size: 16)),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopButton(
                        label: 'Export Backup (JSON)',
                        onTap: _exportData,
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      ShopButton(
                        label: 'Restore Backup',
                        isPrimary: false,
                        onTap: _importData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x2),
                ShopCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('App Version', style: ShopTextStyles.body()),
                      Text('1.0.0', style: ShopTextStyles.caption()),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x3),
                ShopButton(label: 'Save Settings', onTap: _save),
              ],
            );
          },
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (_, __) =>
              const Center(child: Text('Unable to load settings')),
        ),
      ),
    );
  }
}
