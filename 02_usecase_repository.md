// NovaPOS - Comprehensive UseCase + Repository + DAO Layer
// Package: com.digitaltechdynamics.novapos

// ===============================
// 📦 DOMAIN MODELS (Simplified)
// ===============================

class Product {
  final int? id;
  final String name;
  final double sellingPrice;
  final double costPrice;
  final int stock;

  Product({this.id, required this.name, required this.sellingPrice, required this.costPrice, required this.stock});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'selling_price': sellingPrice,
        'cost_price': costPrice,
        'stock': stock,
      };
}

class SaleItem {
  final int productId;
  final int quantity;
  final double sellingPrice;
  final double costPrice;

  SaleItem({required this.productId, required this.quantity, required this.sellingPrice, required this.costPrice});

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

  Sale({required this.items, required this.paymentMethod, required this.amountPaid});
}

// ===============================
// 🗄️ DAO LAYER
// ===============================

abstract class ProductDAO {
  Future<List<Product>> getAll();
  Future<int> insert(Product product);
}

abstract class SalesDAO {
  Future<int> insertSale(Map<String, dynamic> sale);
  Future<void> insertSaleItem(Map<String, dynamic> item);
}

// ===============================
// 📚 REPOSITORY LAYER
// ===============================

abstract class ProductRepository {
  Future<List<Product>> getProducts();
  Future<void> addProduct(Product product);
}

class ProductRepositoryImpl implements ProductRepository {
  final ProductDAO dao;

  ProductRepositoryImpl(this.dao);

  @override
  Future<List<Product>> getProducts() async {
    return await dao.getAll();
  }

  @override
  Future<void> addProduct(Product product) async {
    await dao.insert(product);
  }
}

abstract class SalesRepository {
  Future<void> createSale(Sale sale);
}

class SalesRepositoryImpl implements SalesRepository {
  final SalesDAO dao;

  SalesRepositoryImpl(this.dao);

  @override
  Future<void> createSale(Sale sale) async {
    double total = 0;
    double profit = 0;

    for (var item in sale.items) {
      total += item.sellingPrice * item.quantity;
      profit += (item.sellingPrice - item.costPrice) * item.quantity;
    }

    final saleMap = {
      'total': total,
      'profit': profit,
      'payment_method': sale.paymentMethod,
      'amount_paid': sale.amountPaid,
      'created_at': DateTime.now().toIso8601String(),
    };

    final saleId = await dao.insertSale(saleMap);

    for (var item in sale.items) {
      await dao.insertSaleItem(item.toMap(saleId));
    }
  }
}

// ===============================
// 🧠 USE CASES
// ===============================

class GetProductsUseCase {
  final ProductRepository repo;

  GetProductsUseCase(this.repo);

  Future<List<Product>> execute() async {
    return await repo.getProducts();
  }
}

class CreateSaleUseCase {
  final SalesRepository repo;

  CreateSaleUseCase(this.repo);

  Future<void> execute(Sale sale) async {
    if (sale.items.isEmpty) {
      throw Exception('Cart is empty');
    }

    if (sale.amountPaid <= 0) {
      throw Exception('Invalid payment');
    }

    await repo.createSale(sale);
  }
}

// ===============================
// 🔐 RULES ENFORCED
// ===============================

// ✅ No DB access from UI
// ✅ All business logic in UseCases
// ✅ Repository abstracts data source
// ✅ DAO handles raw SQL only
// ✅ Transactions should be implemented inside DAO layer

// ===============================
// 🚀 READY FOR RIVERPOD INTEGRATION
// ===============================

// Example Provider:
// final getProductsProvider = Provider((ref) => GetProductsUseCase(ref.read(productRepoProvider)));
