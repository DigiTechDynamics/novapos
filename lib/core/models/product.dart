class Product {
  final int? id;
  final String name;
  final String? sku;
  final String? category;
  final String? barcode;
  final String? imagePath;
  final double sellingPrice;
  final double costPrice;
  final double weightedAverageCost;
  final double lastCostPrice;
  final int stock;
  final int lowStockThreshold;

  Product({
    this.id,
    required this.name,
    this.sku,
    this.category,
    this.barcode,
    this.imagePath,
    required this.sellingPrice,
    required this.costPrice,
    this.weightedAverageCost = 0,
    this.lastCostPrice = 0,
    required this.stock,
    this.lowStockThreshold = 5,
  });

  Product copyWith({
    int? id,
    String? name,
    String? sku,
    String? category,
    String? barcode,
    String? imagePath,
    double? sellingPrice,
    double? costPrice,
    double? weightedAverageCost,
    double? lastCostPrice,
    int? stock,
    int? lowStockThreshold,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      category: category ?? this.category,
      barcode: barcode ?? this.barcode,
      imagePath: imagePath ?? this.imagePath,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPrice: costPrice ?? this.costPrice,
      weightedAverageCost: weightedAverageCost ?? this.weightedAverageCost,
      lastCostPrice: lastCostPrice ?? this.lastCostPrice,
      stock: stock ?? this.stock,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'sku': sku,
    'category': category,
    'barcode': barcode,
    'image_path': imagePath,
    'selling_price': sellingPrice,
    'cost_price': costPrice,
    'weighted_average_cost': weightedAverageCost,
    'last_cost_price': lastCostPrice,
    'stock': stock,
    'low_stock_threshold': lowStockThreshold,
  };

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      sku: map['sku'] as String?,
      category: map['category'] as String?,
      barcode: map['barcode'] as String?,
      imagePath: map['image_path'] as String?,
      sellingPrice: (map['selling_price'] as num).toDouble(),
      costPrice: (map['cost_price'] as num).toDouble(),
      weightedAverageCost: (map['weighted_average_cost'] as num? ?? 0).toDouble(),
      lastCostPrice: (map['last_cost_price'] as num? ?? 0).toDouble(),
      stock: (map['stock'] as num).toInt(),
      lowStockThreshold: (map['low_stock_threshold'] as num? ?? 5).toInt(),
    );
  }
}
