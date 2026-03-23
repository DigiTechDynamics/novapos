import '../repositories/analytics_repository.dart';
import '../repositories/product_repository.dart';

class GetDashboardData {
  final AnalyticsRepository analyticsRepo;
  final ProductRepository productRepo;

  GetDashboardData(this.analyticsRepo, this.productRepo);

  Future<Map<String, dynamic>> execute() async {
    final daily = await analyticsRepo.getDaily();
    final payments = await analyticsRepo.getPayments();
    final topProducts = await analyticsRepo.getTopProducts();
    final trends = await analyticsRepo.getTrends();
    final lowStock = await productRepo.getLowStockProducts();

    return {
      'daily': daily,
      'payments': payments,
      'topProducts': topProducts,
      'trends': trends,
      'lowStock': lowStock,
    };
  }
}
