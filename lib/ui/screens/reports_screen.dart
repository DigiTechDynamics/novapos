import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/providers.dart';
import '../../features/dashboard/providers/dashboard_provider.dart';
import '../../features/auth/providers/auth_provider.dart';

// ── providers ──────────────────────────────────────────────────────────────────
enum ReportPeriod { daily, weekly, monthly, custom }

final _reportPeriodProvider =
    StateProvider<ReportPeriod>((_) => ReportPeriod.daily);

final _reportDataProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(saleCompletedProvider); // re-fetch when a sale completes
  final dao = await ref.watch(reportsDaoProvider.future);
  final period = ref.watch(_reportPeriodProvider);

  final now = DateTime.now();
  late String start, end;
  switch (period) {
    case ReportPeriod.daily:
      start = end = _fmt(now);
      break;
    case ReportPeriod.weekly:
      start = _fmt(now.subtract(Duration(days: now.weekday - 1)));
      end = _fmt(now);
      break;
    case ReportPeriod.monthly:
      start = _fmt(DateTime(now.year, now.month, 1));
      end = _fmt(now);
      break;
    case ReportPeriod.custom:
      start = end = _fmt(now);
  }

  final summary = await dao.getSummaryByDateRange(start, end);
  final sales = await dao.getSalesByDateRange(start, end);
  return {'summary': summary, 'sales': sales, 'start': start, 'end': end};
});

String _fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ── screen ─────────────────────────────────────────────────────────────────────
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(_reportPeriodProvider);
    final data = ref.watch(_reportDataProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final String currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _buildHeader(context, ref, period),
          Expanded(
            child: data.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Error: $e')),
              data: (d) => _buildBody(context, ref, d, currency),
            ),
          ),
        ],
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────────────────────
  Widget _buildHeader(
      BuildContext context, WidgetRef ref, ReportPeriod period) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
            bottom: BorderSide(color: AppTheme.backgroundDark, width: 1)),
      ),
      child: Row(children: [
        const Icon(Icons.assessment, color: AppColors.primary, size: 26),
        const SizedBox(width: 12),
        const Text('Sales Reports',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(width: 32),
        _PeriodChip('Daily', ReportPeriod.daily, period, ref),
        const SizedBox(width: 8),
        _PeriodChip('Weekly', ReportPeriod.weekly, period, ref),
        const SizedBox(width: 8),
        _PeriodChip('Monthly', ReportPeriod.monthly, period, ref),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.refresh, color: AppTheme.textGrey),
          tooltip: 'Refresh',
          onPressed: () => ref.invalidate(_reportDataProvider),
        ),
      ]),
    );
  }

  // ── BODY ─────────────────────────────────────────────────────────────────────
  Widget _buildBody(BuildContext context, WidgetRef ref, Map<String, dynamic> data, String currency) {
    final summary = data['summary'] as Map<String, dynamic>;
    final sales = data['sales'] as List<Map<String, dynamic>>;
    final payments =
        summary['payment_breakdown'] as List<Map<String, dynamic>>;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── stat cards ──
        Row(children: [
          _StatCard(
            label: 'Total Revenue',
            value:
                '$currency${(summary['revenue'] as num).toStringAsFixed(2)}',
            icon: Icons.attach_money,
            color: AppColors.primary,
          ),
          const SizedBox(width: 16),
          _StatCard(
            label: 'Net Profit',
            value:
                '$currency${(summary['profit'] as num).toStringAsFixed(2)}',
            icon: Icons.trending_up,
            color: Colors.blue,
          ),
          const SizedBox(width: 16),
          _StatCard(
            label: 'Transactions',
            value: '${summary['transactions']}',
            icon: Icons.receipt_long,
            color: Colors.orange,
          ),
          const SizedBox(width: 16),
          _StatCard(
            label: 'Items Sold',
            value: '${summary['items_sold']}',
            icon: Icons.shopping_bag,
            color: Colors.purple,
          ),
        ]),
        const SizedBox(height: 24),

        // ── payment breakdown & table ──
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // payment breakdown
          SizedBox(
            width: 240,
            child: _buildPaymentBreakdown(payments, currency),
          ),
          const SizedBox(width: 24),
          // sales table
          Expanded(child: _buildSalesTable(context, ref, sales, currency)),
        ]),
      ]),
    );
  }

  Widget _buildPaymentBreakdown(List<Map<String, dynamic>> payments, String currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Methods',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (payments.isEmpty)
            const Text('No data', style: TextStyle(color: AppTheme.textGrey))
          else
            ...payments.map((p) {
              final method = p['payment_method'] as String? ?? '?';
              final amount = (p['amount'] as num).toStringAsFixed(2);
              final icon = method == 'cash'
                  ? Icons.payments_outlined
                  : method == 'swipe'
                      ? Icons.credit_card
                      : Icons.phone_android;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(method.toUpperCase(),
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textGrey)),
                    Text('$currency$amount',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                ]),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSalesTable(
      BuildContext context, WidgetRef ref, List<Map<String, dynamic>> sales, String currency) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        // table header
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.backgroundDark,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: const Row(children: [
            Expanded(child: _TH('SALE ID')),
            Expanded(flex: 2, child: _TH('DATE & TIME')),
            Expanded(child: _TH('ITEMS')),
            Expanded(child: _TH('METHOD')),
            Expanded(child: _TH('TOTAL', right: true)),
          ]),
        ),
        if (sales.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [
              Icon(Icons.receipt_long_outlined,
                  size: 48,
                  color: AppTheme.textGrey.withAlpha(100)),
              const SizedBox(height: 12),
              const Text('No sales in this period',
                  style: TextStyle(color: AppTheme.textGrey)),
            ]),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sales.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: AppTheme.backgroundDark),
            itemBuilder: (ctx, i) {
              final s = sales[i];
              final dateStr = s['created_at'] as String? ?? '';
              final dateParts = dateStr.contains(' ') 
                ? dateStr.split(' ') 
                : dateStr.split('T');
              
              final isRefunded = s['is_refund'] == 1;

              return InkWell(
                onTap: () => _showDetailsDialog(context, ref, s, currency),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(children: [
                    Expanded(
                        child: Text('#${s['id']}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary))),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dateParts[0],
                              style: const TextStyle(fontSize: 13)),
                          if (dateParts.length > 1)
                            Text(
                                dateParts[1].substring(
                                    0,
                                    dateParts[1].length > 8
                                        ? 8
                                        : dateParts[1].length),
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textGrey)),
                        ],
                      ),
                    ),
                    Expanded(child: Text('${s['item_count']}')),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isRefunded 
                              ? AppColors.error.withAlpha(20)
                              : AppColors.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isRefunded 
                              ? 'REFUNDED'
                              : (s['payment_method'] as String? ?? '')
                                  .toUpperCase(),
                          style: TextStyle(
                              color: isRefunded ? AppColors.error : AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '$currency${(s['total'] as num).toStringAsFixed(2)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isRefunded ? AppTheme.textGrey : null,
                          decoration: isRefunded ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),
      ]),
    );
  }

  void _showDetailsDialog(
      BuildContext context, WidgetRef ref, Map<String, dynamic> sale, String currency) async {
    final saleId = sale['id'] as int;
    final isRefunded = sale['is_refund'] == 1;
    final role = ref.read(authProvider).role;
    final canRefund = !isRefunded && role == UserRole.supervisor;

    // Fetch items
    final dao = await ref.read(salesDaoProvider.future);
    final items = await dao.getSaleItems(saleId);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Row(children: [
          Text('Sale #$saleId'),
          const Spacer(),
          if (isRefunded)
            const Text(' (REFUNDED)',
                style: TextStyle(color: AppColors.error, fontSize: 14)),
        ]),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...items.map((it) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(
                          child: Text('${it['quantity']}x Item #${it['product_id']}')),
                      Text('$currency${(it['total'] as num).toStringAsFixed(2)}'),
                    ]),
                  )),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('$currency${(sale['total'] as num).toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          if (canRefund)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: ctx,
                  builder: (ctx2) => AlertDialog(
                    title: const Text('Confirm Refund'),
                    content: const Text('This will restore stock and mark the sale as refunded. Continue?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx2), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx2, true),
                        child: const Text('Refund'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  final repo = await ref.read(salesRepoProvider.future);
                  await repo.processRefund(saleId);
                  ref.invalidate(_reportDataProvider);
                  ref.invalidate(getDashboardDataProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Refund Transaction'),
            ),
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final ReportPeriod value;
  final ReportPeriod selected;
  final WidgetRef ref;
  const _PeriodChip(this.label, this.value, this.selected, this.ref);

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    return GestureDetector(
      onTap: () => ref.read(_reportPeriodProvider.notifier).state = value,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppTheme.backgroundDark,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textGrey,
            fontWeight:
                isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: const TextStyle(
                      color: AppTheme.textGrey, fontSize: 12)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ),
      );
}

class _TH extends StatelessWidget {
  final String text;
  final bool right;
  const _TH(this.text, {this.right = false});

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AppTheme.textGrey,
            letterSpacing: 0.8),
      );
}
