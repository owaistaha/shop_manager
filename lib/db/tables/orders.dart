import 'package:drift/drift.dart';

import 'customers.dart';

@DataClassName('Order')
class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  IntColumn get customerId => integer().nullable().references(Customers, #id)();
  TextColumn get supplierName => text().nullable()();
  RealColumn get totalAmount => real()();
  TextColumn get status => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get date => dateTime()();
}
