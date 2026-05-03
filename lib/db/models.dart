class OrderLineInput {
  OrderLineInput({
    required this.itemId,
    required this.quantity,
    required this.unitPrice,
  });

  final int itemId;
  final double quantity;
  final double unitPrice;

  double get total => quantity * unitPrice;
}

class PaymentInput {
  PaymentInput({
    required this.customerId,
    required this.amount,
    required this.mode,
    this.note,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  final int customerId;
  final double amount;
  final String mode;
  final String? note;
  final DateTime date;
}

class TopItem {
  TopItem({
    required this.itemId,
    required this.name,
    required this.unit,
    required this.quantity,
  });

  final int itemId;
  final String name;
  final String unit;
  final double quantity;
}
