import 'package:drift/drift.dart';
import 'package:drift_sqflite/drift_sqflite.dart';

import 'models.dart';
import 'tables/customers.dart';
import 'tables/items.dart';
import 'tables/order_items.dart';
import 'tables/orders.dart';
import 'tables/payments.dart';

part 'database.g.dart';

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    return SqfliteQueryExecutor.inDatabaseFolder(path: 'shop_manager.sqlite');
  });
}

@DriftDatabase(tables: [Items, Customers, Orders, OrderItems, Payments])
class ShopDatabase extends _$ShopDatabase {
  ShopDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  Future<int> addItem(ItemsCompanion entry) => into(items).insert(entry);

  Future<bool> updateItemEntry(Item entry) => update(items).replace(entry);

  Future<int> deleteItemById(int id) {
    return (delete(items)..where((tbl) => tbl.id.equals(id))).go();
  }

  Stream<List<Item>> watchItems() {
    return (select(
      items,
    )..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  }

  Stream<List<Item>> watchLowStock(double threshold) {
    return (select(
      items,
    )..where((t) => t.stockQty.isSmallerThanValue(threshold))).watch();
  }

  Future<int> addCustomer(CustomersCompanion entry) =>
      into(customers).insert(entry);

  Future<bool> updateCustomerEntry(Customer entry) =>
      update(customers).replace(entry);

  Future<bool> updateOrderEntry(Order entry) => update(orders).replace(entry);

  Stream<List<Customer>> watchCustomers() {
    return (select(
      customers,
    )..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  }

  Stream<List<Order>> watchOrders() {
    return (select(orders)..orderBy([
          (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
        ]))
        .watch();
  }

  Stream<List<Order>> watchRecentOrders({int limit = 5}) {
    return (select(orders)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .watch();
  }

  Stream<List<OrderItem>> watchOrderItems(int orderId) {
    return (select(
      orderItems,
    )..where((t) => t.orderId.equals(orderId))).watch();
  }

  Stream<List<OrderItem>> watchAllOrderItems() {
    return select(orderItems).watch();
  }

  Stream<List<Payment>> watchPaymentsForCustomer(int customerId) {
    return (select(payments)
          ..where((t) => t.customerId.equals(customerId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<List<TopItem>> watchTopItemsSince(DateTime since) {
    final query = customSelect(
      'SELECT i.id AS id, i.name AS name, i.unit AS unit, SUM(oi.quantity) AS qty '
      'FROM order_items oi '
      'INNER JOIN orders o ON o.id = oi.order_id '
      'INNER JOIN items i ON i.id = oi.item_id '
      'WHERE o.type = ? AND o.date >= ? '
      'GROUP BY i.id, i.name, i.unit '
      'ORDER BY qty DESC '
      'LIMIT 3',
      variables: [Variable('sale'), Variable(since)],
      readsFrom: {orderItems, orders, items},
    );

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => TopItem(
              itemId: row.read<int>('id'),
              name: row.read<String>('name'),
              unit: row.read<String>('unit'),
              quantity: row.read<double>('qty'),
            ),
          )
          .toList();
    });
  }

  Future<int> createOrderWithItems({
    required String type,
    int? customerId,
    String? supplierName,
    required List<OrderLineInput> lines,
    required double totalAmount,
    required String status,
    String? notes,
    DateTime? date,
    PaymentInput? payment,
  }) async {
    return transaction(() async {
      final orderId = await into(orders).insert(
        OrdersCompanion.insert(
          type: type,
          customerId: Value(customerId),
          supplierName: Value(supplierName),
          totalAmount: totalAmount,
          status: status,
          notes: Value(notes),
          date: date ?? DateTime.now(),
        ),
      );

      for (final line in lines) {
        await into(orderItems).insert(
          OrderItemsCompanion.insert(
            orderId: orderId,
            itemId: line.itemId,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            total: line.total,
          ),
        );

        final item = await (select(
          items,
        )..where((t) => t.id.equals(line.itemId))).getSingle();
        final delta = type == 'sale' ? -line.quantity : line.quantity;
        final updatedStock = item.stockQty + delta;
        await update(items).replace(item.copyWith(stockQty: updatedStock));
      }

      if (type == 'sale' && customerId != null && status == 'credit') {
        final customer = await (select(
          customers,
        )..where((t) => t.id.equals(customerId))).getSingle();
        await update(
          customers,
        ).replace(customer.copyWith(balance: customer.balance + totalAmount));
      }

      if (payment != null) {
        await into(payments).insert(
          PaymentsCompanion.insert(
            customerId: payment.customerId,
            amount: payment.amount,
            mode: payment.mode,
            note: Value(payment.note),
            date: payment.date,
          ),
        );

        final customer = await (select(
          customers,
        )..where((t) => t.id.equals(payment.customerId))).getSingle();
        await update(customers).replace(
          customer.copyWith(balance: customer.balance - payment.amount),
        );
      }

      return orderId;
    });
  }

  Future<void> applyPayment(PaymentInput payment) async {
    await transaction(() async {
      await into(payments).insert(
        PaymentsCompanion.insert(
          customerId: payment.customerId,
          amount: payment.amount,
          mode: payment.mode,
          note: Value(payment.note),
          date: payment.date,
        ),
      );

      final customer = await (select(
        customers,
      )..where((t) => t.id.equals(payment.customerId))).getSingle();
      await update(
        customers,
      ).replace(customer.copyWith(balance: customer.balance - payment.amount));
    });
  }

  Future<void> markOrderPaid(int orderId) async {
    await transaction(() async {
      final order = await (select(
        orders,
      )..where((t) => t.id.equals(orderId))).getSingle();
      if (order.status != 'credit') return;

      await update(orders).replace(order.copyWith(status: 'paid'));

      if (order.customerId != null) {
        final customer = await (select(
          customers,
        )..where((t) => t.id.equals(order.customerId!))).getSingle();
        await update(customers).replace(
          customer.copyWith(balance: customer.balance - order.totalAmount),
        );
      }
    });
  }

  Future<void> deleteOrderWithAdjustments(int orderId) async {
    await transaction(() async {
      final order = await (select(
        orders,
      )..where((t) => t.id.equals(orderId))).getSingle();
      final orderLines = await (select(
        orderItems,
      )..where((t) => t.orderId.equals(orderId))).get();

      for (final line in orderLines) {
        final item = await (select(
          items,
        )..where((t) => t.id.equals(line.itemId))).getSingle();
        final delta = order.type == 'sale' ? line.quantity : -line.quantity;
        await update(
          items,
        ).replace(item.copyWith(stockQty: item.stockQty + delta));
      }

      if (order.type == 'sale' &&
          order.status == 'credit' &&
          order.customerId != null) {
        final customer = await (select(
          customers,
        )..where((t) => t.id.equals(order.customerId!))).getSingle();
        await update(customers).replace(
          customer.copyWith(balance: customer.balance - order.totalAmount),
        );
      }

      await (delete(orderItems)..where((t) => t.orderId.equals(orderId))).go();
      await (delete(orders)..where((t) => t.id.equals(orderId))).go();
    });
  }

  Future<Map<String, dynamic>> exportToJson() async {
    final itemsData = await select(items).get();
    final customersData = await select(customers).get();
    final ordersData = await select(orders).get();
    final orderItemsData = await select(orderItems).get();
    final paymentsData = await select(payments).get();

    return {
      'items': itemsData.map((item) => item.toJson()).toList(),
      'customers': customersData.map((customer) => customer.toJson()).toList(),
      'orders': ordersData.map((order) => order.toJson()).toList(),
      'order_items': orderItemsData
          .map((orderItem) => orderItem.toJson())
          .toList(),
      'payments': paymentsData.map((payment) => payment.toJson()).toList(),
    };
  }

  Future<void> importFromJson(Map<String, dynamic> json) async {
    await transaction(() async {
      await batch((batch) {
        batch.deleteAll(orderItems);
        batch.deleteAll(orders);
        batch.deleteAll(payments);
        batch.deleteAll(items);
        batch.deleteAll(customers);
      });

      final itemsList = (json['items'] as List<dynamic>? ?? [])
          .map((item) => Item.fromJson(item as Map<String, dynamic>))
          .toList();
      final customersList = (json['customers'] as List<dynamic>? ?? [])
          .map(
            (customer) => Customer.fromJson(customer as Map<String, dynamic>),
          )
          .toList();
      final ordersList = (json['orders'] as List<dynamic>? ?? [])
          .map((order) => Order.fromJson(order as Map<String, dynamic>))
          .toList();
      final orderItemsList = (json['order_items'] as List<dynamic>? ?? [])
          .map(
            (orderItem) =>
                OrderItem.fromJson(orderItem as Map<String, dynamic>),
          )
          .toList();
      final paymentsList = (json['payments'] as List<dynamic>? ?? [])
          .map((payment) => Payment.fromJson(payment as Map<String, dynamic>))
          .toList();

      await batch((batch) {
        batch.insertAll(
          items,
          itemsList
              .map(
                (item) => ItemsCompanion(
                  id: Value(item.id),
                  name: Value(item.name),
                  unit: Value(item.unit),
                  pricePerUnit: Value(item.pricePerUnit),
                  stockQty: Value(item.stockQty),
                  category: Value(item.category),
                  barcode: Value(item.barcode),
                  createdAt: Value(item.createdAt),
                ),
              )
              .toList(),
        );
        batch.insertAll(
          customers,
          customersList
              .map(
                (customer) => CustomersCompanion(
                  id: Value(customer.id),
                  name: Value(customer.name),
                  phone: Value(customer.phone),
                  address: Value(customer.address),
                  balance: Value(customer.balance),
                  createdAt: Value(customer.createdAt),
                ),
              )
              .toList(),
        );
        batch.insertAll(
          orders,
          ordersList
              .map(
                (order) => OrdersCompanion(
                  id: Value(order.id),
                  type: Value(order.type),
                  customerId: Value(order.customerId),
                  supplierName: Value(order.supplierName),
                  totalAmount: Value(order.totalAmount),
                  status: Value(order.status),
                  notes: Value(order.notes),
                  date: Value(order.date),
                ),
              )
              .toList(),
        );
        batch.insertAll(
          orderItems,
          orderItemsList
              .map(
                (orderItem) => OrderItemsCompanion(
                  id: Value(orderItem.id),
                  orderId: Value(orderItem.orderId),
                  itemId: Value(orderItem.itemId),
                  quantity: Value(orderItem.quantity),
                  unitPrice: Value(orderItem.unitPrice),
                  total: Value(orderItem.total),
                ),
              )
              .toList(),
        );
        batch.insertAll(
          payments,
          paymentsList
              .map(
                (payment) => PaymentsCompanion(
                  id: Value(payment.id),
                  customerId: Value(payment.customerId),
                  amount: Value(payment.amount),
                  mode: Value(payment.mode),
                  note: Value(payment.note),
                  date: Value(payment.date),
                ),
              )
              .toList(),
        );
      });
    });
  }
}
