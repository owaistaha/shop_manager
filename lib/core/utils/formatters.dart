import 'package:intl/intl.dart';

final _currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
final _dateFormat = DateFormat('d MMM yyyy');

String formatCurrency(num value) => _currencyFormat.format(value);

String formatDate(DateTime date) => _dateFormat.format(date);

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
