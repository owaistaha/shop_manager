import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../db/database.dart';
import '../../db/models.dart';
import '../utils/formatters.dart';
import 'database_providers.dart';

final itemsStreamProvider = StreamProvider<List<Item>>((ref) {
  return ref.watch(databaseProvider).watchItems();
});

final customersStreamProvider = StreamProvider<List<Customer>>((ref) {
  return ref.watch(databaseProvider).watchCustomers();
});

final ordersStreamProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(databaseProvider).watchOrders();
});

final recentOrdersStreamProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(databaseProvider).watchRecentOrders(limit: 5);
});

final orderItemsStreamProvider = StreamProvider.family<List<OrderItem>, int>((
  ref,
  orderId,
) {
  return ref.watch(databaseProvider).watchOrderItems(orderId);
});

final allOrderItemsStreamProvider = StreamProvider<List<OrderItem>>((ref) {
  return ref.watch(databaseProvider).watchAllOrderItems();
});

final paymentsStreamProvider = StreamProvider.family<List<Payment>, int>((
  ref,
  customerId,
) {
  return ref.watch(databaseProvider).watchPaymentsForCustomer(customerId);
});

final topItemsThisWeekStreamProvider = StreamProvider<List<TopItem>>((ref) {
  final since = DateTime.now().subtract(const Duration(days: 7));
  return ref.watch(databaseProvider).watchTopItemsSince(since);
});

final todaySalesTotalStreamProvider = StreamProvider<double>((ref) {
  return ref.watch(databaseProvider).watchOrders().map((orders) {
    final today = DateTime.now();
    return orders
        .where((order) => order.type == 'sale' && isSameDay(order.date, today))
        .fold<double>(0, (sum, order) => sum + order.totalAmount);
  });
});

final todayOrdersCountStreamProvider = StreamProvider<int>((ref) {
  return ref.watch(databaseProvider).watchOrders().map((orders) {
    final today = DateTime.now();
    return orders
        .where((order) => order.type == 'sale' && isSameDay(order.date, today))
        .length;
  });
});

final pendingDuesTotalStreamProvider = StreamProvider<double>((ref) {
  return ref.watch(databaseProvider).watchCustomers().map((customers) {
    return customers.fold<double>(0, (sum, customer) => sum + customer.balance);
  });
});
