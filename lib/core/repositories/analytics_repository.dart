import '../models/analytics_models.dart';
import '../data/dao/analytics_dao.dart';
import '../services/inventory_service.dart';
import 'package:sqflite/sqflite.dart';

abstract class AnalyticsRepository {
  Future<SalesSummary> getDaily();
  Future<List<PaymentBreakdown>> getPayments();
  Future<List<TopProduct>> getTopProducts();
  Future<List<SalesTrend>> getTrends();
  Future<double> getInventoryValuation();
  Future<List<Map<String, dynamic>>> getPriceHistory(int productId);
}

class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AnalyticsDAO dao;
  final InventoryService inventoryService;
  final Database db;

  AnalyticsRepositoryImpl(this.dao, this.inventoryService, this.db);

  @override
  Future<SalesSummary> getDaily() async {
    final data = await dao.getDailySummary();
    return SalesSummary(
      revenue: (data['revenue'] as num).toDouble(),
      profit: (data['profit'] as num).toDouble(),
      itemsSold: (data['qty'] as num).toInt(),
    );
  }

  @override
  Future<List<PaymentBreakdown>> getPayments() async {
    final result = await dao.getPaymentBreakdown();
    return result
        .map(
          (e) => PaymentBreakdown(
            method: e['method'] as String,
            amount: (e['amount'] as num).toDouble(),
          ),
        )
        .toList();
  }

  @override
  Future<List<TopProduct>> getTopProducts() async {
    final result = await dao.getTopProducts();
    return result
        .map(
          (e) => TopProduct(
            name: e['name'] as String,
            quantitySold: (e['qty'] as num).toInt(),
          ),
        )
        .toList();
  }

  @override
  Future<List<SalesTrend>> getTrends() async {
    final result = await dao.getSalesTrend();
    return result
        .map(
          (e) => SalesTrend(
            date: e['date'] as String,
            total: (e['total'] as num).toDouble(),
          ),
        )
        .toList();
  }

  @override
  Future<double> getInventoryValuation() => inventoryService.getTotalInventoryValuation();

  @override
  Future<List<Map<String, dynamic>>> getPriceHistory(int productId) async {
    return await db.query(
      'price_history',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC',
    );
  }
}
