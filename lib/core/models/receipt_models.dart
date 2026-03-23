class ReceiptItem {
  final String name;
  final int qty;
  final double price;

  ReceiptItem({required this.name, required this.qty, required this.price});
}

class ReceiptData {
  final String businessName;
  final String address;
  final String phone;
  final String? vatNumber;
  final String dateTime;
  final List<ReceiptItem> items;
  final double subtotal;
  final double vat;
  final double total;
  final String paymentMethod;
  final double amountPaid;
  final double change;
  final double vatPercentage;
  final String cashierName;

  ReceiptData({
    required this.businessName,
    required this.address,
    required this.phone,
    this.vatNumber,
    required this.dateTime,
    required this.cashierName,
    required this.items,
    required this.subtotal,
    required this.vat,
    required this.total,
    required this.paymentMethod,
    required this.amountPaid,
    required this.change,
    required this.vatPercentage,
  });
}
