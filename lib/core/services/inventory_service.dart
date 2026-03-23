import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import '../data/dao/product_dao.dart';
import '../services/sync_service.dart';

enum MovementType { sale, refund, adjustment, receive }

class InventoryService {
  final Database db;
  final ProductDAO productDAO;
  final SyncService syncService;

  InventoryService({
    required this.db,
    required this.productDAO,
    required this.syncService,
  });

  /// Adjusts stock for a product and logs the movement.
  /// If [newSellingPrice] or [newCostPrice] are provided, it also logs the price change.
  Future<void> adjustStock({
    required int productId,
    required int delta,
    required MovementType type,
    int? referenceId,
    String? reason,
    double? newSellingPrice,
    double? newCostPrice,
  }) async {
    await db.transaction((txn) async {
      // 1. Fetch current product state within transaction
      final maps = await txn.query('products', where: 'id = ?', whereArgs: [productId]);
      if (maps.isEmpty) throw Exception('Product not found: $productId');
      
      final product = Product.fromMap(maps.first);
      final previousStock = product.stock;
      final newStock = previousStock + delta;

      // 2. Handle Price Changes
      if (newSellingPrice != null && newSellingPrice != product.sellingPrice) {
        await txn.insert('price_history', {
          'product_id': productId,
          'old_price': product.sellingPrice,
          'new_price': newSellingPrice,
          'type': 'SELLING',
        });
      }
      if (newCostPrice != null && newCostPrice != product.costPrice) {
        await txn.insert('price_history', {
          'product_id': productId,
          'old_price': product.costPrice,
          'new_price': newCostPrice,
          'type': 'COST',
        });
      }

      // 3. Calculate New Weighted Average Cost (WAC) if Receiving Stock
      double newWac = product.weightedAverageCost;
      if (type == MovementType.receive && delta > 0 && newCostPrice != null) {
        // Formula: ((Current Stock * Current WAC) + (New Stock * New Cost)) / Total Stock
        if (newStock > 0) {
          newWac = ((previousStock * product.weightedAverageCost) + (delta * newCostPrice)) / newStock;
        } else {
          newWac = newCostPrice;
        }
      }

      // 4. Update Product
      await txn.update(
        'products',
        {
          'stock': newStock,
          'weighted_average_cost': newWac,
          if (newSellingPrice != null) 'selling_price': newSellingPrice,
          if (newCostPrice != null) 'cost_price': newCostPrice,
          if (newCostPrice != null && type == MovementType.receive) 'last_cost_price': newCostPrice,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      // 5. Log Movement
      final movementMap = {
        'product_id': productId,
        'type': type.name.toUpperCase(),
        'delta': delta,
        'previous_stock': previousStock,
        'new_stock': newStock,
        'reference_id': referenceId,
        'reason': reason,
        'created_at': DateTime.now().toIso8601String(),
      };
      await txn.insert('inventory_movements', movementMap);

      // 6. Enqueue for Sync
      // We sync the product update. Movements can be synced as a separate log if needed.
      await syncService.enqueue('products', productId, 'update', {
        'id': productId,
        'stock': newStock,
        'weighted_average_cost': newWac,
      });
      
      await syncService.enqueue('inventory_movements', 0, 'insert', movementMap);
    });
  }

  Future<double> getTotalInventoryValuation() async {
    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT SUM(stock * weighted_average_cost) as total_value FROM products'
    );
    return (result.first['total_value'] as num? ?? 0).toDouble();
  }
}
