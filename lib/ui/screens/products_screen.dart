import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/product.dart';
import '../../core/models/category.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/providers.dart';
import '../../features/pos/providers/product_provider.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/repositories/analytics_repository.dart';

// ── provider ──────────────────────────────────────────────────────────────────
final _productsScreenProvider =
    FutureProvider<List<Product>>((ref) async {
  final useCase = await ref.watch(getProductsUseCaseProvider.future);
  return useCase.execute();
});

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});
  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _filterCategory = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(_productsScreenProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final auth = ref.watch(authProvider);
    final isSupervisor = auth.role == UserRole.supervisor;
    
    final settingsAsync = ref.watch(settingsProvider);
    final currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _buildTopBar(context, isSupervisor),
          categoriesAsync.maybeWhen(
            data: (List<Category> cats) => _buildCategoryBar(['All', ...cats.map((c) => c.name)]),
            orElse: () => _buildCategoryBar(['All']),
          ),
          Expanded(
            child: products.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Error: $e')),
              data: (list) {
                final filtered = list.where((p) {
                  final matchQ = _query.isEmpty ||
                      p.name.toLowerCase().contains(_query.toLowerCase());
                  final matchC = _filterCategory == 'All' ||
                      (p.category ?? '').contains(_filterCategory);
                  return matchQ && matchC;
                }).toList();
                return _buildTable(context, filtered, isSupervisor, currency);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── TOP BAR ─────────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context, bool isSupervisor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          bottom: BorderSide(color: AppTheme.backgroundDark, width: 1),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2, color: AppColors.primary, size: 26),
          const SizedBox(width: 12),
          const Text('Products Management',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          SizedBox(
            width: 300,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search products…',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          if (isSupervisor) ...[
            const SizedBox(width: 16),
            FilledButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Product'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
                onPressed: () async {
                  final List<Category> catsList = await ref.read(categoriesProvider.future);
                  final cats = catsList.map((c) => c.name).toList();
                  if (context.mounted) {
                    final settings = await ref.read(settingsProvider.future);
                    _openProductDialog(context, cats, settings.currency);
                  }
                },
            ),
          ],
        ],
      ),
    );
  }

  // ── CATEGORY FILTER ─────────────────────────────────────────────────────────
  Widget _buildCategoryBar(List<String> categories) {
    return Container(
      height: 52,
      color: AppTheme.backgroundDark,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: categories.map((cat) {
          final selected = cat == _filterCategory;
          return GestureDetector(
            onTap: () => setState(() => _filterCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: selected
                    ? null
                    : Border.all(color: AppTheme.textGrey.withAlpha(80)),
              ),
              child: Text(cat,
                  style: TextStyle(
                    color: selected ? Colors.white : AppTheme.textGrey,
                    fontWeight: selected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    fontSize: 13,
                  )),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── TABLE ────────────────────────────────────────────────────────────────────
  Widget _buildTable(BuildContext context, List<Product> products, bool isSupervisor, String currency) {
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 64, color: AppTheme.textGrey.withAlpha(100)),
            const SizedBox(height: 16),
            const Text('No products found',
                style: TextStyle(color: AppTheme.textGrey, fontSize: 16)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.backgroundDark,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(children: [
              const Expanded(flex: 3, child: _HeaderCell('PRODUCT')),
              Expanded(flex: 2, child: _HeaderCell('CATEGORY')),
              Expanded(child: _HeaderCell('PRICE', right: true)),
              Expanded(child: _HeaderCell('COST', right: true)),
              Expanded(child: _HeaderCell('STOCK', right: true)),
              if (isSupervisor)
                const SizedBox(width: 100, child: _HeaderCell('ACTIONS', right: true)),
            ]),
          ),
          // rows
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(12)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: AppTheme.backgroundDark),
              itemBuilder: (ctx, i) => _ProductRow(
                product: products[i],
                isSupervisor: isSupervisor,
                currency: currency,
                onEdit: () async {
                  final List<Category> catsList = await ref.read(categoriesProvider.future);
                  final cats = catsList.map((c) => c.name).toList();
                  if (context.mounted) {
                    _openProductDialog(context, cats, currency, product: products[i]);
                  }
                },
                onDelete: () => _confirmDelete(context, products[i]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text('${products.length} products',
                style: const TextStyle(
                    color: AppTheme.textGrey, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // ── ADD / EDIT DIALOG ────────────────────────────────────────────────────────
  Future<void> _openProductDialog(
      BuildContext context, List<String> categories, String currency,
      {Product? product}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final priceCtrl = TextEditingController(
        text: product != null ? product.sellingPrice.toString() : '');
    final costCtrl = TextEditingController(
        text: product != null ? product.costPrice.toString() : '');
    final stockCtrl = TextEditingController(
        text: product != null ? product.stock.toString() : '');
    final barcodeCtrl = TextEditingController(text: product?.barcode ?? '');
    final imageCtrl = TextEditingController(text: product?.imagePath ?? '');
    String? category = product?.category ?? (categories.isNotEmpty ? categories[0] : null);

    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(
          width: 520,
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: StatefulBuilder(builder: (ctx2, setInnerState) {
              return Form(
                key: formKey,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(
                      product == null
                          ? Icons.add_box_outlined
                          : Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      product == null ? 'Add Product' : 'Edit Product',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _DialogField(
                    label: 'Product Name *',
                    controller: nameCtrl,
                    validator: (v) => v?.trim().isEmpty == true ? 'Name required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: category,
                    dropdownColor: AppTheme.backgroundDark,
                    decoration: InputDecoration(
                      labelText: 'Category',
                      filled: true,
                      fillColor: AppTheme.backgroundDark,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none),
                    ),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setInnerState(() => category = v),
                    validator: (v) => v == null ? 'Category required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: _DialogField(
                      label: 'Selling Price *',
                      controller: priceCtrl,
                      keyboard: TextInputType.number,
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Invalid price' : null,
                    )),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _DialogField(
                      label: 'Cost Price *',
                      controller: costCtrl,
                      keyboard: TextInputType.number,
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Invalid cost' : null,
                    )),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _DialogField(
                      label: 'Stock Qty *',
                      controller: stockCtrl,
                      keyboard: TextInputType.number,
                    )),
                  ]),
                  const SizedBox(height: 12),
                  _DialogField(
                      label: 'Barcode (optional)',
                      controller: barcodeCtrl),
                  const SizedBox(height: 12),
                  _DialogField(
                      label: 'Image URL / Path',
                      controller: imageCtrl),
                  const SizedBox(height: 28),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          
                          final name = nameCtrl.text.trim();
                          final price = double.tryParse(priceCtrl.text) ?? 0;
                          final cost = double.tryParse(costCtrl.text) ?? 0;
                          final stock = int.tryParse(stockCtrl.text) ?? 0;

                          final p = Product(
                            id: product?.id,
                            name: name,
                            category: category,
                            sellingPrice: price,
                            costPrice: cost,
                            stock: stock,
                            barcode: barcodeCtrl.text.trim().isEmpty
                                ? null
                                : barcodeCtrl.text.trim(),
                            imagePath: imageCtrl.text.trim().isEmpty
                                ? null
                                : imageCtrl.text.trim(),
                          );

                          final addUC = await ref.read(
                              addProductUseCaseProvider.future);
                          final updUC = await ref.read(
                              updateProductUseCaseProvider.future);

                          if (product == null) {
                            await addUC.execute(p);
                          } else {
                            await updUC.execute(p);
                          }

                          ref.invalidate(_productsScreenProvider);
                          ref.invalidate(productListingProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(
                            product == null ? 'Add Product' : 'Save Changes'),
                      ),
                    ),
                  ]),
                ],
              ),
            );
          }),
          ),
        ),
      ),
    );
  }

  // ── DELETE CONFIRM ───────────────────────────────────────────────────────────
  Future<void> _confirmDelete(BuildContext context, Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Product'),
        content: Text(
            'Are you sure you want to delete "${product.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && product.id != null) {
      final delUC = await ref.read(deleteProductUseCaseProvider.future);
      await delUC.execute(product.id!);
      ref.invalidate(_productsScreenProvider);
      ref.invalidate(productListingProvider);
    }
  }
}

// ── HELPERS ──────────────────────────────────────────────────────────────────
class _HeaderCell extends StatelessWidget {
  final String text;
  final bool right;
  const _HeaderCell(this.text, {this.right = false});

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

class _ProductRow extends StatelessWidget {
  final Product product;
  final bool isSupervisor;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _ProductRow(
      {required this.product,
      required this.isSupervisor,
      required this.currency,
      required this.onEdit,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final stockColor = product.stock == 0
        ? AppColors.error
        : product.stock < 10
            ? Colors.orange
            : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        // Name + icon
        Expanded(
          flex: 3,
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                  image: product.imagePath != null
                      ? DecorationImage(
                          image: NetworkImage(product.imagePath!),
                          fit: BoxFit.cover,
                        )
                      : null),
              child: product.imagePath == null
                  ? const Icon(Icons.inventory_2_outlined,
                      size: 18, color: AppColors.primary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                  if (product.barcode != null)
                    Text(product.barcode!,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textGrey)),
                ],
              ),
            ),
          ]),
        ),
        // Category
        Expanded(
          flex: 2,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              product.category ?? '—',
              style:
                  const TextStyle(color: AppColors.primary, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        // Price
        Expanded(
          child: Text(
            '$currency${product.sellingPrice.toStringAsFixed(2)}',
            textAlign: TextAlign.right,
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
        // Cost
        Expanded(
          child: Text(
            '$currency${product.costPrice.toStringAsFixed(2)}',
            textAlign: TextAlign.right,
            style: const TextStyle(color: AppTheme.textGrey),
          ),
        ),
        // Stock badge
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: stockColor.withAlpha(30),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: stockColor.withAlpha(80)),
              ),
              child: Text(
                '${product.stock}',
                style: TextStyle(
                    color: stockColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
            ),
          ),
        ),
        // Actions
        if (isSupervisor)
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  color: AppTheme.textGrey,
                  tooltip: 'Edit',
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  color: AppColors.error,
                  tooltip: 'Delete',
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
      ]),
    );
  }
}

class _DialogField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboard;
  final String? Function(String?)? validator;

  const _DialogField(
      {required this.label,
      required this.controller,
      this.keyboard = TextInputType.text,
      this.validator});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: validator,
      inputFormatters: keyboard == TextInputType.number
          ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))]
          : null,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppTheme.backgroundDark,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
