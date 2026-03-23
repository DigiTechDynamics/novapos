import '../models/product.dart';
import '../data/dao/product_dao.dart';
import '../services/sync_service.dart';
import '../data/dao/audit_dao.dart';
import '../services/inventory_service.dart';

abstract class ProductRepository {
  Future<List<Product>> getProducts();
  Future<Product?> getById(int id);
  Future<List<Product>> searchProducts(String query);
  Future<void> addProduct(Product product);
  Future<void> updateProduct(Product product);
  Future<void> deleteProduct(int id);
  Future<void> adjustStock(int productId, int delta);
  Future<List<Product>> getLowStockProducts();
}

class ProductRepositoryImpl implements ProductRepository {
  final ProductDAO dao;
  final SyncService sync;
  final AuditDAO audit;
  final InventoryService inventoryService;

  ProductRepositoryImpl(this.dao, this.sync, this.audit, this.inventoryService);

  @override
  Future<List<Product>> getProducts() => dao.getAll();

  @override
  Future<Product?> getById(int id) => dao.getById(id);

  @override
  Future<List<Product>> searchProducts(String query) => dao.search(query);

  @override
  Future<void> addProduct(Product product) async {
    // For new products, WAC equals initial cost price
    final p = product.copyWith(weightedAverageCost: product.costPrice);
    await dao.insert(p);
    await audit.insertLog(action: 'PRODUCT_ADD', tableName: 'products', metadata: p.toMap());
    await sync.enqueue('products', 0, 'insert', p.toMap());
  }

  @override
  Future<void> updateProduct(Product product) async {
    final old = await dao.getById(product.id!);
    if (old == null) return;

    // Use InventoryService if stock or price changed to ensure logging
    if (product.stock != old.stock || 
        product.sellingPrice != old.sellingPrice || 
        product.costPrice != old.costPrice) {
      
      await inventoryService.adjustStock(
        productId: product.id!,
        delta: product.stock - old.stock,
        type: MovementType.adjustment,
        reason: 'Manual Product Update',
        newSellingPrice: product.sellingPrice,
        newCostPrice: product.costPrice,
      );
    }

    await dao.update(product);
    await audit.insertLog(action: 'PRODUCT_UPDATE', tableName: 'products', recordId: product.id, metadata: product.toMap());
    await sync.enqueue('products', product.id ?? 0, 'update', product.toMap());
  }

  @override
  Future<void> deleteProduct(int id) async {
    await dao.delete(id);
    await audit.insertLog(action: 'PRODUCT_DELETE', tableName: 'products', recordId: id);
    await sync.enqueue('products', id, 'delete', {'id': id});
  }

  @override
  Future<void> adjustStock(int productId, int delta) async {
    await inventoryService.adjustStock(
      productId: productId,
      delta: delta,
      type: MovementType.adjustment,
      reason: 'Manual Adjustment',
    );
  }

  @override
  Future<List<Product>> getLowStockProducts() => dao.getLowStock();
}
