import 'package:sqflite/sqflite.dart';

abstract class SalesDAO {
  Future<int> insertSale(Map<String, dynamic> sale);
  Future<void> insertSaleItem(Map<String, dynamic> item);
  Future<void> insertAuditLog(Map<String, dynamic> log);
  Future<List<Map<String, dynamic>>> getSaleItems(int saleId);
  Future<void> markAsRefunded(int saleId);
}

class SalesDAOImpl implements SalesDAO {
  final Database db;

  SalesDAOImpl(this.db);

  @override
  Future<int> insertSale(Map<String, dynamic> sale) async {
    return await db.insert('sales', sale);
  }

  @override
  Future<void> insertSaleItem(Map<String, dynamic> item) async {
    await db.insert('sale_items', item);
  }

  @override
  Future<void> insertAuditLog(Map<String, dynamic> log) async {
    await db.insert('audit_logs', log);
  }

  @override
  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    return await db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
  }

  @override
  Future<void> markAsRefunded(int saleId) async {
    await db.update('sales', {'is_refund': 1}, where: 'id = ?', whereArgs: [saleId]);
  }
}
