import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/pos/providers/cart_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/sale.dart';
import '../../core/error/app_failure.dart';
import 'receipt_dialog.dart';
import '../../core/providers/providers.dart';

class CartPanel extends ConsumerWidget {
  const CartPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final itemCount =
        cartState.items.fold(0, (sum, i) => sum + i.quantity);
        
    final settingsAsync = ref.watch(settingsProvider);
    final currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );

    return Container(
      width: 360,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(left: BorderSide(color: AppTheme.backgroundDark)),
      ),
      child: Column(children: [
        // ── HEADER ──────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          color: AppTheme.backgroundDark,
          child: Row(children: [
            const Icon(Icons.shopping_cart_outlined,
                color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            const Text('Current Sale',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            if (itemCount > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('$itemCount',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
            const Spacer(),
            if (cartState.items.isNotEmpty)
              TextButton.icon(
                icon: const Icon(Icons.delete_sweep,
                    size: 16, color: AppColors.error),
                label: const Text('Clear',
                    style: TextStyle(color: AppColors.error, fontSize: 12)),
                onPressed: () => _confirmClear(context, notifier),
                style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact),
              ),
          ]),
        ),

        // ── ITEMS LIST ───────────────────────────────────────────────────────
          Expanded(
            child: cartState.items.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: cartState.items.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: AppTheme.backgroundDark),
                    itemBuilder: (ctx, i) {
                      final item = cartState.items[i];
                      return _CartItemRow(
                        item: item,
                        currency: currency,
                        onIncrement: () => notifier.incrementItem(item.productId),
                        onDecrement: () => notifier.decrementItem(item.productId),
                        onRemove: () => notifier.removeItem(item.productId),
                      );
                    },
                  ),
          ),

        // ── TOTALS + CHECKOUT ────────────────────────────────────────────────
        _buildFooter(context, cartState, notifier, currency),
      ]),
    );
  }

  Widget _buildEmptyState() => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.shopping_cart_outlined,
              size: 56, color: AppTheme.textGrey.withAlpha(80)),
          const SizedBox(height: 12),
          const Text('Cart is empty',
              style: TextStyle(
                  color: AppTheme.textGrey,
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          const Text('Tap a product to add it',
              style: TextStyle(color: AppTheme.textGrey, fontSize: 12)),
        ]),
      );

  Widget _buildFooter(
      BuildContext context, CartState state, CartNotifier notifier, String currency) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        border: Border(top: BorderSide(color: AppTheme.surface, width: 2)),
      ),
      child: Column(children: [
        _SummaryRow('Subtotal', '$currency${state.subtotal.toStringAsFixed(2)}'),
        const SizedBox(height: 4),
        _SummaryRow(
          'VAT (${(state.vatRate * 100).toStringAsFixed(0)}%)',
          '$currency${state.vat.toStringAsFixed(2)}',
          muted: true,
        ),
        const Divider(height: 20, color: AppTheme.surface),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(
            '$currency${state.total.toStringAsFixed(2)}',
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.primary),
          ),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.payment, size: 18),
            label: const Text('Checkout',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            style: FilledButton.styleFrom(
              backgroundColor: state.items.isEmpty
                  ? AppTheme.textGrey
                  : AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppTheme.textGrey.withAlpha(80),
              disabledForegroundColor: Colors.white54,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: state.items.isEmpty
                ? null
                : () => _showCheckoutDialog(context, state, notifier, currency),
          ),
        ),
      ]),
    );
  }

  Future<void> _confirmClear(
      BuildContext context, CartNotifier notifier) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from the cart?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (yes == true) notifier.clearCart();
  }

  Future<void> _showCheckoutDialog(
      BuildContext context, CartState state, CartNotifier notifier, String currency) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _CheckoutDialog(state: state, notifier: notifier, currency: currency),
    );
  }
}

// ── CART ITEM ROW ─────────────────────────────────────────────────────────────
class _CartItemRow extends StatelessWidget {
  final SaleItem item;
  final String currency;
  final VoidCallback onIncrement, onDecrement, onRemove;
  const _CartItemRow({
    required this.item,
    required this.currency,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        // remove button
        GestureDetector(
          onTap: onRemove,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.error.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, size: 14, color: AppColors.error),
          ),
        ),
        const SizedBox(width: 10),
        // name + unit price
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.productName ?? 'Product #${item.productId}',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
                overflow: TextOverflow.ellipsis),
            Text('$currency${item.sellingPrice.toStringAsFixed(2)} each',
                style: const TextStyle(
                    color: AppTheme.textGrey, fontSize: 11)),
          ]),
        ),
        // qty controls
        Container(
          decoration: BoxDecoration(
            color: AppTheme.backgroundDark,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _QtyBtn(icon: Icons.remove, onTap: onDecrement),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('${item.quantity}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
            ),
            _QtyBtn(icon: Icons.add, onTap: onIncrement),
          ]),
        ),
        const SizedBox(width: 10),
        // line total
        SizedBox(
          width: 60,
          child: Text(
            '$currency${(item.sellingPrice * item.quantity).toStringAsFixed(2)}',
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
        ),
      ]),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
      );
}

// ── SUMMARY ROW ──────────────────────────────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final String label, value;
  final bool muted;
  const _SummaryRow(this.label, this.value, {this.muted = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: muted ? AppTheme.textGrey : null, fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      );
}

// ── CHECKOUT DIALOG ──────────────────────────────────────────────────────────
class _CheckoutDialog extends StatefulWidget {
  final CartState state;
  final CartNotifier notifier;
  final String currency;
  const _CheckoutDialog({required this.state, required this.notifier, required this.currency});

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _cashCtrl = TextEditingController();
  bool _processing = false;
  String? _error;

  static const _methods = ['Cash', 'Card', 'EcoCash'];
  static const _methodKeys = ['cash', 'swipe', 'ecocash'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() => setState(() => _error = null));
    // pre-fill exact amount for cash
    _cashCtrl.text = widget.state.total.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _cashCtrl.dispose();
    super.dispose();
  }

  double get _tendered => double.tryParse(_cashCtrl.text) ?? 0;
  double get _change => _tendered - widget.state.total;
  bool get _cashValid => _tendered >= widget.state.total;

  Future<void> _process() async {
    final methodKey = _methodKeys[_tabs.index];
    final amountPaid =
        methodKey == 'cash' ? _tendered : widget.state.total;

    if (methodKey == 'cash' && !_cashValid) {
      setState(() => _error = 'Amount tendered must be ≥ total');
      return;
    }

    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final receipt =
          await widget.notifier.checkout(methodKey, amountPaid);
      if (!mounted) return;
      Navigator.of(context).pop(); // close checkout dialog
      // show receipt
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            ReceiptDialog(receipt: receipt, onNewSale: () {}),
      );
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.state.total;

    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 460,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
            decoration: const BoxDecoration(
              color: AppTheme.backgroundDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(children: [
              const Icon(Icons.payment, color: AppColors.primary),
              const SizedBox(width: 10),
              const Text('Checkout',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              Text('${widget.currency}${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
            ]),
          ),

          // method tabs
          Container(
            color: AppTheme.backgroundDark,
            child: TabBar(
              controller: _tabs,
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppTheme.textGrey,
              tabs: _methods
                  .map((m) => Tab(text: m))
                  .toList(),
            ),
          ),

          // tab content
          Padding(
            padding: const EdgeInsets.all(24),
            child: AnimatedBuilder(
              animation: _tabs,
              builder: (_, __) {
                if (_tabs.index == 0) {
                  // Cash tab
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Amount Tendered',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _cashCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[\d.]')),
                          ],
                          onChanged: (_) => setState(() => _error = null),
                          decoration: InputDecoration(
                            prefixText: '${widget.currency} ',
                            filled: true,
                            fillColor: AppTheme.backgroundDark,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                          ),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                          autofocus: true,
                        ),
                        const SizedBox(height: 12),
                        // quick amounts
                        Row(children: [
                          for (final amt
                              in _quickAmounts(total))
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: OutlinedButton(
                                onPressed: () {
                                  _cashCtrl.text = amt.toStringAsFixed(2);
                                  setState(() => _error = null);
                                },
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                child: Text('${widget.currency}$amt'),
                              ),
                            ),
                        ]),
                        if (_tendered > 0 && _cashValid) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.green.withAlpha(25),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: Colors.green.withAlpha(80)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.currency_exchange,
                                  color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              const Text('Change: ',
                                  style: TextStyle(color: Colors.green)),
                              Text('${widget.currency}${_change.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                            ]),
                          ),
                        ],
                      ]);
                } else {
                  // Card / EcoCash — no cash entry
                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundDark,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      Icon(
                        _tabs.index == 1
                            ? Icons.credit_card
                            : Icons.phone_android,
                        color: AppColors.primary,
                        size: 32,
                      ),
                      const SizedBox(width: 14),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_methods[_tabs.index],
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            Text('Charge ${widget.currency}${total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    color: AppTheme.textGrey)),
                          ]),
                    ]),
                  );
                }
              },
            ),
          ),

          // error
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.error.withAlpha(20),
                    borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              color: AppColors.error, fontSize: 12))),
                ]),
              ),
            ),

          // actions
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _processing ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  icon: _processing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white)))
                      : const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(_processing
                      ? 'Processing…'
                      : 'Process Payment'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _processing ? null : _process,
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  List<double> _quickAmounts(double total) {
    final rounded = (total / 5).ceil() * 5.0;
    final result = <double>{};
    result.add(total); // exact
    result.add(rounded);
    result.add(rounded + 5);
    result.add(rounded + 10);
    return result.toList()..sort();
  }
}
