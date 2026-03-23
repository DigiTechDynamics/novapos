import 'package:sqflite/sqflite.dart';

abstract class ReportsDAO {
  Future<List<Map<String, dynamic>>> getSalesByDateRange(
      String startDate, String endDate);
  Future<Map<String, dynamic>> getSummaryByDateRange(
      String startDate, String endDate);
}

class ReportsDAOImpl implements ReportsDAO {
  final Database db;
  ReportsDAOImpl(this.db);

  @override
  Future<List<Map<String, dynamic>>> getSalesByDateRange(
      String startDate, String endDate) async {
    return await db.rawQuery('''
      SELECT 
        s.id,
        s.total,
        s.vat_amount,
        s.profit,
        s.payment_method,
        s.created_at,
        s.is_refund,
        COUNT(si.id) as item_count
      FROM sales s
      LEFT JOIN sale_items si ON s.id = si.sale_id
      WHERE DATE(s.created_at) BETWEEN ? AND ?
      GROUP BY s.id
      ORDER BY s.created_at DESC
    ''', [startDate, endDate]);
  }

  @override
  Future<Map<String, dynamic>> getSummaryByDateRange(
      String startDate, String endDate) async {
    final rev = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(CASE WHEN is_refund = 0 THEN total ELSE -total END), 0) as revenue,
        COALESCE(SUM(CASE WHEN is_refund = 0 THEN profit ELSE -profit END), 0) as profit,
        COUNT(CASE WHEN is_refund = 0 THEN id END) as transactions
      FROM sales
      WHERE DATE(created_at) BETWEEN ? AND ?
    ''', [startDate, endDate]);

    final items = await db.rawQuery('''
      SELECT COALESCE(SUM(si.quantity), 0) as items_sold
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      WHERE DATE(s.created_at) BETWEEN ? AND ? AND s.is_refund = 0
    ''', [startDate, endDate]);

    final payments = await db.rawQuery('''
      SELECT payment_method, 
             COALESCE(SUM(CASE WHEN is_refund = 0 THEN total ELSE -total END), 0) as amount
      FROM sales
      WHERE DATE(created_at) BETWEEN ? AND ?
      GROUP BY payment_method
    ''', [startDate, endDate]);

    return {
      'revenue': rev.first['revenue'],
      'profit': rev.first['profit'],
      'transactions': rev.first['transactions'],
      'items_sold': items.first['items_sold'],
      'payment_breakdown': payments,
    };
  }
}
