class SaleItem {
  final int productId;
  final String? productName;
  final int quantity;
  final double sellingPrice;
  final double costPrice;

  SaleItem({
    required this.productId,
    this.productName,
    required this.quantity,
    required this.sellingPrice,
    required this.costPrice,
  });

  Map<String, dynamic> toMap(int saleId) => {
    'sale_id': saleId,
    'product_id': productId,
    'quantity': quantity,
    'selling_price': sellingPrice,
    'cost_price': costPrice,
    'total': sellingPrice * quantity,
  };
}

class Sale {
  final List<SaleItem> items;
  final String paymentMethod;
  final double amountPaid;

  Sale({
    required this.items,
    required this.paymentMethod,
    required this.amountPaid,
  });
}
