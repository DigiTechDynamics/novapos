class SalesSummary {
  final double revenue;
  final double profit;
  final int itemsSold;

  SalesSummary({
    required this.revenue,
    required this.profit,
    required this.itemsSold,
  });
}

class PaymentBreakdown {
  final String method;
  final double amount;

  PaymentBreakdown({required this.method, required this.amount});
}

class TopProduct {
  final String name;
  final int quantitySold;

  TopProduct({required this.name, required this.quantitySold});
}

class SalesTrend {
  final String date;
  final double total;

  SalesTrend({required this.date, required this.total});
}
