import 'package:drift/drift.dart';

import 'customers.dart';

@DataClassName('Payment')
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(Customers, #id, onDelete: KeyAction.cascade)();
  RealColumn get amount => real()();
  TextColumn get mode => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get date => dateTime()();
}
