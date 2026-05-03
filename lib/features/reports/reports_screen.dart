import 'dart:io';

import 'package:excel/excel.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/providers/streams_providers.dart';
import '../../core/theme/shop_colors.dart';
import '../../core/theme/shop_spacing.dart';
import '../../core/theme/shop_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/shop_button.dart';
import '../../core/widgets/shop_card.dart';
import '../../core/widgets/shop_empty_state.dart';
import '../../db/database.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _start = DateTime.now().subtract(const Duration(days: 7));
  DateTime _end = DateTime.now();
  int _trendDays = 7;

  Future<void> _pickDateRange() async {
    DateTime start = _start;
    DateTime end = _end;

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
                child: ShopButton(
                  label: 'Apply',
                  onTap: () {
                    setState(() {
                      _start = start;
                      _end = end;
                    });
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

  Future<void> _exportPdf(
    _ReportSummary summary,
    List<_TopItem> topItems,
  ) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Reports', style: pw.TextStyle(fontSize: 18)),
              pw.SizedBox(height: 12),
              pw.Text('Sales: ${formatCurrency(summary.totalSales)}'),
              pw.Text('Purchases: ${formatCurrency(summary.totalPurchases)}'),
              pw.Text('Gross Profit: ${formatCurrency(summary.grossProfit)}'),
              pw.Text('Received: ${formatCurrency(summary.received)}'),
              pw.Text('Pending: ${formatCurrency(summary.pending)}'),
              pw.SizedBox(height: 16),
              pw.Text('Top Items', style: pw.TextStyle(fontSize: 14)),
              pw.Table.fromTextArray(
                headers: ['Item', 'Qty'],
                data: topItems
                    .map(
                      (item) => [item.name, item.quantity.toStringAsFixed(2)],
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/report.pdf');
    await file.writeAsBytes(await doc.save());

    await Share.shareXFiles([XFile(file.path)], text: 'Reports');
  }

  Future<void> _exportExcel(
    _ReportSummary summary,
    List<_TopItem> topItems,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Report'];
    sheet.appendRow([
      TextCellValue('Sales'),
      TextCellValue(formatCurrency(summary.totalSales)),
    ]);
    sheet.appendRow([
      TextCellValue('Purchases'),
      TextCellValue(formatCurrency(summary.totalPurchases)),
    ]);
    sheet.appendRow([
      TextCellValue('Gross Profit'),
      TextCellValue(formatCurrency(summary.grossProfit)),
    ]);
    sheet.appendRow([
      TextCellValue('Received'),
      TextCellValue(formatCurrency(summary.received)),
    ]);
    sheet.appendRow([
      TextCellValue('Pending'),
      TextCellValue(formatCurrency(summary.pending)),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([TextCellValue('Top Items'), TextCellValue('Qty')]);
    for (final item in topItems) {
      sheet.appendRow([
        TextCellValue(item.name),
        TextCellValue(item.quantity.toStringAsFixed(2)),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/report.xlsx');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles([XFile(file.path)], text: 'Reports');
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersStreamProvider);
    final orderItemsAsync = ref.watch(allOrderItemsStreamProvider);
    final itemsAsync = ref.watch(itemsStreamProvider);
    final customersAsync = ref.watch(customersStreamProvider);

    return Container(
      color: ShopColors.background,
      child: SafeArea(
        child: ordersAsync.when(
          data: (orders) {
            final filtered = orders.where((order) {
              return order.date.isAfter(
                    _start.subtract(const Duration(days: 1)),
                  ) &&
                  order.date.isBefore(_end.add(const Duration(days: 1)));
            }).toList();

            final totalSales = filtered
                .where((order) => order.type == 'sale')
                .fold<double>(0, (sum, order) => sum + order.totalAmount);
            final totalPurchases = filtered
                .where((order) => order.type == 'purchase')
                .fold<double>(0, (sum, order) => sum + order.totalAmount);
            final received = filtered
                .where(
                  (order) => order.type == 'sale' && order.status == 'paid',
                )
                .fold<double>(0, (sum, order) => sum + order.totalAmount);
            final pending = filtered
                .where(
                  (order) => order.type == 'sale' && order.status == 'credit',
                )
                .fold<double>(0, (sum, order) => sum + order.totalAmount);

            final summary = _ReportSummary(
              totalSales: totalSales,
              totalPurchases: totalPurchases,
              grossProfit: totalSales - totalPurchases,
              received: received,
              pending: pending,
            );

            final trendData = _buildTrend(filtered, _trendDays);

            final orderItems = orderItemsAsync.value ?? [];
            final itemMap = <int, String>{
              for (final item in itemsAsync.value ?? <Item>[])
                item.id: item.name,
            };
            final topItems = _buildTopItems(filtered, orderItems, itemMap);

            final customers = customersAsync.value ?? [];
            final dueList = customers.where((c) => c.balance > 0).toList()
              ..sort((a, b) => b.balance.compareTo(a.balance));

            return ListView(
              padding: const EdgeInsets.all(ShopSpacing.x3),
              children: [
                Row(
                  children: [
                    Text('Reports', style: ShopTextStyles.title(size: 20)),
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
                const SizedBox(height: ShopSpacing.x3),
                Wrap(
                  spacing: ShopSpacing.x2,
                  runSpacing: ShopSpacing.x2,
                  children: [
                    _SummaryCard(
                      label: 'Total Sales',
                      value: summary.totalSales,
                    ),
                    _SummaryCard(
                      label: 'Total Purchases',
                      value: summary.totalPurchases,
                    ),
                    _SummaryCard(
                      label: 'Gross Profit',
                      value: summary.grossProfit,
                    ),
                    _SummaryCard(label: 'Received', value: summary.received),
                    _SummaryCard(label: 'Pending', value: summary.pending),
                  ],
                ),
                const SizedBox(height: ShopSpacing.x3),
                ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Sales Trend',
                            style: ShopTextStyles.title(size: 16),
                          ),
                          CupertinoSlidingSegmentedControl<int>(
                            groupValue: _trendDays,
                            children: const {7: Text('7D'), 30: Text('30D')},
                            onValueChanged: (value) {
                              if (value != null)
                                setState(() => _trendDays = value);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: ShopSpacing.x2),
                      SizedBox(
                        height: 200,
                        child: LineChart(
                          LineChartData(
                            borderData: FlBorderData(show: false),
                            gridData: const FlGridData(show: false),
                            titlesData: const FlTitlesData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: trendData,
                                isCurved: true,
                                barWidth: 3,
                                color: ShopColors.accent,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: ShopColors.accent.withValues(
                                    alpha: 0.15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x3),
                ShopCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Top Items', style: ShopTextStyles.title(size: 16)),
                      const SizedBox(height: ShopSpacing.x2),
                      SizedBox(
                        height: 220,
                        child: topItems.isEmpty
                            ? const ShopEmptyState(
                                title: 'No sales',
                                subtitle: 'Sell items to see top products.',
                              )
                            : BarChart(
                                BarChartData(
                                  borderData: FlBorderData(show: false),
                                  gridData: const FlGridData(show: false),
                                  titlesData: const FlTitlesData(show: false),
                                  barGroups: topItems.asMap().entries.map((
                                    entry,
                                  ) {
                                    return BarChartGroupData(
                                      x: entry.key,
                                      barRods: [
                                        BarChartRodData(
                                          toY: entry.value.quantity,
                                          width: 18,
                                          color: ShopColors.accent,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: ShopSpacing.x3),
                Text('Pending Dues', style: ShopTextStyles.title(size: 16)),
                const SizedBox(height: ShopSpacing.x2),
                if (dueList.isEmpty)
                  const ShopEmptyState(
                    title: 'No dues',
                    subtitle: 'All dues are settled.',
                  )
                else
                  Column(
                    children: dueList.take(5).map((customer) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: ShopSpacing.x2),
                        child: ShopCard(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(customer.name, style: ShopTextStyles.body()),
                              Text(
                                formatCurrency(customer.balance),
                                style: ShopTextStyles.number(
                                  size: 14,
                                ).copyWith(color: ShopColors.warning),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: ShopSpacing.x3),
                Row(
                  children: [
                    Expanded(
                      child: ShopButton(
                        label: 'Export PDF',
                        onTap: () => _exportPdf(summary, topItems),
                      ),
                    ),
                    const SizedBox(width: ShopSpacing.x2),
                    Expanded(
                      child: ShopButton(
                        label: 'Export Excel',
                        isPrimary: false,
                        onTap: () => _exportExcel(summary, topItems),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
          loading: () => const Center(child: CupertinoActivityIndicator()),
          error: (_, __) => const Center(child: Text('Unable to load reports')),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: ShopCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ShopTextStyles.caption()),
            const SizedBox(height: 6),
            Text(formatCurrency(value), style: ShopTextStyles.number(size: 16)),
          ],
        ),
      ),
    );
  }
}

class _ReportSummary {
  const _ReportSummary({
    required this.totalSales,
    required this.totalPurchases,
    required this.grossProfit,
    required this.received,
    required this.pending,
  });

  final double totalSales;
  final double totalPurchases;
  final double grossProfit;
  final double received;
  final double pending;
}

class _TopItem {
  const _TopItem({required this.name, required this.quantity});

  final String name;
  final double quantity;
}

List<FlSpot> _buildTrend(List<Order> orders, int days) {
  final now = DateTime.now();
  final start = now.subtract(Duration(days: days - 1));
  final data = <FlSpot>[];
  for (int i = 0; i < days; i++) {
    final day = start.add(Duration(days: i));
    final total = orders
        .where((order) => order.type == 'sale' && isSameDay(order.date, day))
        .fold<double>(0, (sum, order) => sum + order.totalAmount);
    data.add(FlSpot(i.toDouble(), total));
  }
  return data;
}

List<_TopItem> _buildTopItems(
  List<Order> orders,
  List<OrderItem> orderItems,
  Map<int, String> itemMap,
) {
  final saleOrderIds = orders
      .where((order) => order.type == 'sale')
      .map((order) => order.id)
      .toSet();

  final totals = <int, double>{};
  for (final item in orderItems) {
    if (!saleOrderIds.contains(item.orderId)) continue;
    totals[item.itemId] = (totals[item.itemId] ?? 0) + item.quantity;
  }

  final top =
      totals.entries
          .map(
            (entry) => _TopItem(
              name: itemMap[entry.key] ?? 'Item ${entry.key}',
              quantity: entry.value,
            ),
          )
          .toList()
        ..sort((a, b) => b.quantity.compareTo(a.quantity));

  return top.take(5).toList();
}
