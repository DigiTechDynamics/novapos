import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/product.dart';
import '../../core/theme/app_theme.dart';
import '../../features/pos/providers/product_provider.dart';
import '../../features/pos/providers/cart_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/cart_panel.dart';
import '../widgets/barcode_scanner_dialog.dart';
import '../../core/providers/providers.dart';

const _kAllCategory = 'All';
const _kCategories = [
  _kAllCategory, 'Beverages', 'Snacks', 'Groceries', 'Dairy', 'Electronics'
];

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCategory = _kAllCategory;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Product> _filter(List<Product> products) {
    return products.where((p) {
      final q = _query.toLowerCase();
      final matchSearch = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          (p.barcode ?? '').contains(q);
      final matchCat = _selectedCategory == _kAllCategory ||
          (p.category ?? '').contains(_selectedCategory);
      return matchSearch && matchCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListingProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      body: Row(
        children: [
          // ── LEFT: product browser ──────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                _buildSearchBar(),
                categoriesAsync.maybeWhen(
                  data: (cats) => _buildCategoryRow(['All', ...cats.map((c) => c.name)]),
                  orElse: () => _buildCategoryRow(['All']),
                ),
                Expanded(
                  child: productsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Error: $e')),
                    data: (products) {
                      final filtered = _filter(products);
                      if (filtered.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off,
                                  size: 52,
                                  color: AppTheme.textGrey.withAlpha(100)),
                              const SizedBox(height: 12),
                              Text(
                                _query.isNotEmpty
                                    ? 'No results for "$_query"'
                                    : 'No products available.',
                                style: const TextStyle(
                                    color: AppTheme.textGrey, fontSize: 15),
                              ),
                            ],
                          ),
                        );
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,     // more columns = smaller cards
                          childAspectRatio: 0.85,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final p = filtered[index];
                          return ProductCard(
                            product: p,
                            onTap: () => ref
                                .read(cartProvider.notifier)
                                .addProduct(p, 1),
                            onLongPress: () {},
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // ── RIGHT: cart ───────────────────────────────────────────────────
          const CartPanel(),
        ],
      ),
    );
  }

  // ── SEARCH BAR ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search by name or barcode…',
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
                filled: true,
                fillColor: Theme.of(context).cardColor,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, size: 26),
            tooltip: 'Scan barcode',
            onPressed: () async {
              final barcode = await Navigator.push<String>(
                context,
                MaterialPageRoute(builder: (_) => const BarcodeScannerDialog()),
              );
              if (barcode != null && mounted) {
                try {
                  await ref.read(cartProvider.notifier).addProductByBarcode(barcode);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Product with barcode "$barcode" not found.'),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }

  // ── CATEGORY CHIPS ─────────────────────────────────────────────────────────
  Widget _buildCategoryRow(List<String> categories) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: categories.map((cat) {
          final selected = cat == _selectedCategory;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8, bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: selected
                    ? null
                    : Border.all(color: AppTheme.textGrey.withAlpha(60)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(Icons.check, size: 13, color: Colors.white),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    cat,
                    style: TextStyle(
                      color: selected ? Colors.white : AppTheme.textGrey,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
