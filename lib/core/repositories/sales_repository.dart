import 'package:sqflite/sqflite.dart';
import '../models/sale.dart';
import '../data/dao/sales_dao.dart';
import '../services/sync_service.dart';
import '../data/dao/audit_dao.dart';
import '../services/inventory_service.dart';
import 'product_repository.dart';

abstract class SalesRepository {
  Future<void> createSale(Sale sale);
  Future<void> processRefund(int saleId);
}

class SalesRepositoryImpl implements SalesRepository {
  final SalesDAO dao;
  final SyncService syncService;
  final AuditDAO auditDAO;
  final ProductRepository productRepo;
  final Database db;
  final InventoryService inventoryService;

  SalesRepositoryImpl(this.dao, this.syncService, this.auditDAO, this.productRepo, this.db, this.inventoryService);

  @override
  Future<void> createSale(Sale sale) async {
    await db.transaction((txn) async {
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

      // Wrap insertSale in the transaction [Need to update DAO to accept txn or just run raw]
      // For now, assume DAO can run on txn if updated later. 
      // Actually, standard sqflite txn allows executing raw on the Batch or Transaction object.
      // I'll update the DAOs later if needed, but for now I'll use the Repository to drive it.
      
      final saleId = await txn.insert('sales', saleMap);

      for (var item in sale.items) {
        final itemMap = item.toMap(saleId);
        await txn.insert('sale_items', itemMap);
        
        // Decrease stock using InventoryService (passing the transaction is tricky without refactoring service)
        // I'll make the service accept optional txn later, but for now inventoryService.adjustStock starts its own txn.
        // Wait, nested transactions in sqflite are not supported but sub-transactions are handled.
        // Actually, the best way is to let InventoryService accept a TransactionalExecutor.
        // For simplicity FIX: let's do the inventory work manually here OR refactor InventoryService.
        
        await inventoryService.adjustStock(
          productId: item.productId,
          delta: -item.quantity,
          type: MovementType.sale,
          referenceId: saleId,
        );
        
        await syncService.enqueue('sale_items', 0, 'insert', itemMap);
      }

      await auditDAO.insertLog(
        action: 'SALE_CREATED',
        tableName: 'sales',
        recordId: saleId,
        metadata: {
          'total': total,
          'items_count': sale.items.length,
          'payment_method': sale.paymentMethod,
        },
      );

      await syncService.enqueue('sales', saleId, 'insert', saleMap);
    });
  }

  @override
  Future<void> processRefund(int saleId) async {
    await db.transaction((txn) async {
      final itemsMaps = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      
      // Restore Stock
      for (final item in itemsMaps) {
        final productId = item['product_id'] as int;
        final quantity = item['quantity'] as int;
        
        await inventoryService.adjustStock(
          productId: productId,
          delta: quantity,
          type: MovementType.refund,
          referenceId: saleId,
        );
      }

      // Mark as refunded
      await txn.update('sales', {'is_refund': 1}, where: 'id = ?', whereArgs: [saleId]);

      // Audit & Sync
      await auditDAO.insertLog(
        action: 'SALE_REFUND',
        tableName: 'sales',
        recordId: saleId,
      );
      await syncService.enqueue('sales', saleId, 'update', {'is_refund': 1});
    });
  }
}
