import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/providers/settings_provider.dart';
import '../../core/providers/streams_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/settings_store.dart';
import '../../db/database.dart';

Future<void> printInvoice(
  BuildContext context,
  WidgetRef ref,
  int orderId,
) async {
  final orders = ref.read(ordersStreamProvider).value ?? [];
  final orderItems = ref.read(orderItemsStreamProvider(orderId)).value ?? [];
  final items = ref.read(itemsStreamProvider).value ?? [];
  final customers = ref.read(customersStreamProvider).value ?? [];
  final settings =
      ref.read(settingsControllerProvider).value ?? ShopSettings.defaults;

  final order = orders.firstWhere((order) => order.id == orderId);
  Customer? customer;
  for (final entry in customers) {
    if (entry.id == order.customerId) {
      customer = entry;
      break;
    }
  }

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
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            if (settings.address.trim().isNotEmpty)
              pw.Text(settings.address.trim()),
            if (settings.phone.trim().isNotEmpty)
              pw.Text('Phone: ${settings.phone.trim()}'),
            pw.SizedBox(height: 12),
            pw.Text(
              'Invoice #${order.id}',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Date: ${formatDate(order.date)}'),
            pw.Text(
              'Customer: ${customer?.name ?? order.supplierName ?? 'Walk-in'}',
            ),
            pw.SizedBox(height: 16),
            pw.Table.fromTextArray(
              headers: ['Item', 'Qty', 'Price', 'Total'],
              data: orderItems.map((orderItem) {
                Item? item;
                for (final entry in items) {
                  if (entry.id == orderItem.itemId) {
                    item = entry;
                    break;
                  }
                }
                return [
                  item?.name ?? 'Item ${orderItem.itemId}',
                  orderItem.quantity.toStringAsFixed(2),
                  formatCurrency(orderItem.unitPrice),
                  formatCurrency(orderItem.total),
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 16),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total: ${formatCurrency(order.totalAmount)}',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  await Printing.layoutPdf(onLayout: (_) => doc.save());
}
