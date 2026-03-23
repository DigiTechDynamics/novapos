import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/receipt_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/providers.dart';

class ReceiptDialog extends ConsumerWidget {
  final ReceiptData receipt;
  final VoidCallback onNewSale;

  const ReceiptDialog({
    super.key,
    required this.receipt,
    required this.onNewSale,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 480,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── succes header ──────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 22),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: const Column(children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 44),
                SizedBox(height: 8),
                Text('Payment Complete',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
              ]),
            ),

            // ── receipt body ───────────────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // business info
                    Center(
                      child: Column(children: [
                        Text(receipt.businessName,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        if (receipt.address.isNotEmpty)
                          Text(receipt.address,
                              style: const TextStyle(
                                  color: AppTheme.textGrey, fontSize: 12)),
                        if (receipt.phone.isNotEmpty)
                          Text(receipt.phone,
                              style: const TextStyle(
                                  color: AppTheme.textGrey, fontSize: 12)),
                        if (receipt.vatNumber != null &&
                            receipt.vatNumber!.isNotEmpty)
                          Text('VAT: ${receipt.vatNumber}',
                              style: const TextStyle(
                                  color: AppTheme.textGrey, fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(receipt.dateTime,
                            style: const TextStyle(
                                color: AppTheme.textGrey, fontSize: 11)),
                        const SizedBox(height: 2),
                        Text('Cashier: ${receipt.cashierName}',
                            style: const TextStyle(
                                color: AppTheme.textGrey,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ]),
                    ),

                    const SizedBox(height: 16),
                    const Divider(color: AppTheme.backgroundDark),

                    // items
                    ...receipt.items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(children: [
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13)),
                                    Text(
                                        '${item.qty} × $currency${item.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                            color: AppTheme.textGrey,
                                            fontSize: 11)),
                                  ]),
                            ),
                            Text(
                              '$currency${(item.qty * item.price).toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ]),
                        )),

                    const Divider(color: AppTheme.backgroundDark, height: 24),

                    // totals
                    _TotalRow('Subtotal',
                        '$currency${receipt.subtotal.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _TotalRow('VAT (${receipt.vatPercentage.toStringAsFixed(0)}%)', '$currency${receipt.vat.toStringAsFixed(2)}',
                        muted: true),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('$currency${receipt.total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary)),
                          ]),
                    ),

                    const SizedBox(height: 12),
                    _TotalRow(
                        'Method',
                        receipt.paymentMethod
                            .toUpperCase()),
                    const SizedBox(height: 4),
                    _TotalRow('Tendered',
                        '$currency${receipt.amountPaid.toStringAsFixed(2)}'),
                    if (receipt.paymentMethod == 'cash' &&
                        receipt.change >= 0) ...[
                      const SizedBox(height: 4),
                      _TotalRow(
                        'Change',
                        '$currency${receipt.change.toStringAsFixed(2)}',
                        highlight: true,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── actions ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      ref.read(printQueueProvider).enqueue(receipt);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Printing receipt...')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: const Text('New Sale'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      onNewSale();
                    },
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label, value;
  final bool muted, highlight;
  const _TotalRow(this.label, this.value,
      {this.muted = false, this.highlight = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: muted ? AppTheme.textGrey : null, fontSize: 13)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: highlight ? Colors.green : null)),
        ],
      );
}
