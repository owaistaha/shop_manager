import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ShopSettings {
  const ShopSettings({
    required this.shopName,
    required this.address,
    required this.phone,
    required this.currencySymbol,
    required this.lowStockThreshold,
  });

  final String shopName;
  final String address;
  final String phone;
  final String currencySymbol;
  final double lowStockThreshold;

  ShopSettings copyWith({
    String? shopName,
    String? address,
    String? phone,
    String? currencySymbol,
    double? lowStockThreshold,
  }) {
    return ShopSettings(
      shopName: shopName ?? this.shopName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'shopName': shopName,
      'address': address,
      'phone': phone,
      'currencySymbol': currencySymbol,
      'lowStockThreshold': lowStockThreshold,
    };
  }

  factory ShopSettings.fromJson(Map<String, dynamic> json) {
    return ShopSettings(
      shopName: json['shopName'] as String? ?? 'Moonlight Store',
      address: json['address'] as String? ?? 'Main Street',
      phone: json['phone'] as String? ?? '',
      currencySymbol: json['currencySymbol'] as String? ?? '₹',
      lowStockThreshold: (json['lowStockThreshold'] as num?)?.toDouble() ?? 5,
    );
  }

  static const defaults = ShopSettings(
    shopName: 'Moonlight Store',
    address: 'Main Street',
    phone: '',
    currencySymbol: '₹',
    lowStockThreshold: 5,
  );
}

class SettingsRepository {
  Future<File> _file() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/settings.json');
  }

  Future<ShopSettings> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) {
        return ShopSettings.defaults;
      }
      final contents = await file.readAsString();
      final jsonData = jsonDecode(contents) as Map<String, dynamic>;
      return ShopSettings.fromJson(jsonData);
    } catch (_) {
      return ShopSettings.defaults;
    }
  }

  Future<void> save(ShopSettings settings) async {
    final file = await _file();
    await file.writeAsString(jsonEncode(settings.toJson()));
  }
}
