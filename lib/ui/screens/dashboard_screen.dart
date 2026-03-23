import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/analytics_models.dart';
import '../widgets/app_card.dart';
import '../../core/models/product.dart';
import '../../features/dashboard/providers/dashboard_provider.dart';
import '../../core/providers/providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardData = ref.watch(dashboardStateProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Overview'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.refresh(dashboardStateProvider),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: dashboardData.when(
        data: (data) => _buildDashboard(context, data, currency),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, Map<String, dynamic> data, String currency) {
    final daily = data['daily'] as SalesSummary;
    final topProducts = data['topProducts'] as List<TopProduct>;
    final lowStock = (data['lowStock'] as List<Product>?) ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Daily Revenue',
                  '$currency${daily.revenue.toStringAsFixed(2)}',
                  Icons.attach_money,
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _buildStatCard(
                  'Daily Profit',
                  '$currency${daily.profit.toStringAsFixed(2)}',
                  Icons.trending_up,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _buildStatCard(
                  'Items Sold',
                  '${daily.itemsSold}',
                  Icons.shopping_bag,
                  Colors.orange,
                ),
              ),
            ],
          ),
          if (lowStock.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildLowStockAlerts(lowStock),
          ],
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildChartPlaceholder('Sales Trends')),
              const SizedBox(width: 24),
              Expanded(flex: 1, child: _buildTopProductsList(topProducts)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppColors.textGrey),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartPlaceholder(String title) {
    return AppCard(
      child: Container(
        padding: const EdgeInsets.all(24),
        height: 350,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Expanded(
              child: Center(
                child: Text(
                  'Visualization Engine Ready\n(Integrating fl_chart)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textGrey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProductsList(List<TopProduct> products) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Top Products',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (products.isEmpty)
              const Text(
                'No data yet',
                style: TextStyle(color: AppColors.textGrey),
              )
            else
              ...products.map(
                (p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.name),
                      Text(
                        '${p.quantitySold}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLowStockAlerts(List<Product> products) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
              const SizedBox(width: 12),
              const Text('Low Stock Alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
              const Spacer(),
              Text('${products.length} items',
                  style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final p = products[index];
                  return Container(
                    width: 160,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.withAlpha(50)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Text('Stock: ', style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
                          Text('${p.stock}',
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red)),
                          const Spacer(),
                          Text('Min: ${p.lowStockThreshold}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textGrey)),
                        ]),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
