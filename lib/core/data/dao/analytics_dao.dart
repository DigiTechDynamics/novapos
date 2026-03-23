import 'package:sqflite/sqflite.dart';

abstract class AnalyticsDAO {
  Future<Map<String, dynamic>> getDailySummary();
  Future<List<Map<String, dynamic>>> getPaymentBreakdown();
  Future<List<Map<String, dynamic>>> getTopProducts();
  Future<List<Map<String, dynamic>>> getSalesTrend();
}

class AnalyticsDAOImpl implements AnalyticsDAO {
  final Database db;

  AnalyticsDAOImpl(this.db);

  @override
  Future<Map<String, dynamic>> getDailySummary() async {
    // Current daily sales (using 6PM cutoff logic as reference from BI prompt)
    final results = await db.rawQuery('''
      SELECT 
        SUM(total) as revenue, 
        SUM(profit) as profit,
        COUNT(id) as count
      FROM sales 
      WHERE DATE(created_at) = DATE('now');
    ''');

    final itemsCount = await db.rawQuery('''
      SELECT SUM(quantity) as qty 
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      WHERE DATE(s.created_at) = DATE('now');
    ''');

    if (results.isNotEmpty) {
      return {
        'revenue': results.first['revenue'] ?? 0.0,
        'profit': results.first['profit'] ?? 0.0,
        'qty': itemsCount.isNotEmpty ? (itemsCount.first['qty'] ?? 0) : 0,
      };
    }
    return {'revenue': 0.0, 'profit': 0.0, 'qty': 0};
  }

  @override
  Future<List<Map<String, dynamic>>> getPaymentBreakdown() async {
    return await db.rawQuery('''
      SELECT payment_method as method, SUM(total) as amount
      FROM sales
      GROUP BY payment_method;
    ''');
  }

  @override
  Future<List<Map<String, dynamic>>> getTopProducts() async {
    return await db.rawQuery('''
      SELECT p.name as name, SUM(si.quantity) as qty
      FROM sale_items si
      JOIN products p ON p.id = si.product_id
      GROUP BY p.name
      ORDER BY qty DESC
      LIMIT 10;
    ''');
  }

  @override
  Future<List<Map<String, dynamic>>> getSalesTrend() async {
    return await db.rawQuery('''
      SELECT DATE(created_at) as date, SUM(total) as total
      FROM sales
      GROUP BY DATE(created_at)
      ORDER BY date ASC;
    ''');
  }
}
