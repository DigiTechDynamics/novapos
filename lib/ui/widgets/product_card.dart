import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/providers.dart';
import '../../core/models/product.dart';
import '../../core/theme/app_theme.dart';

class ProductCard extends ConsumerWidget {
  final Product product;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final currency = settingsAsync.maybeWhen(
      data: (s) => s.currency,
      orElse: () => '\$',
    );
    Color badgeColor = AppTheme.primary;
    if (product.stock == 0) {
      badgeColor = AppTheme.error;
    } else if (product.stock < 10) {
      badgeColor = Colors.orange;
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: product.stock == 0 ? null : onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppTheme.surface,
                child: Stack(
                  children: [
                    if (product.imagePath != null)
                      Positioned.fill(
                        child: Image.network(
                          product.imagePath!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.broken_image_outlined,
                            size: 24,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      )
                    else
                      const Center(
                        child: Icon(
                          Icons.inventory_2_outlined,
                          size: 32,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    if (product.stock == 0)
                      Container(
                        color: Colors.black.withAlpha(120),
                        alignment: Alignment.center,
                        child: const Text(
                          'OUT OF\nSTOCK',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(6.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$currency${product.sellingPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withAlpha(51),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: badgeColor),
                        ),
                        child: Text(
                          '${product.stock}',
                          style: TextStyle(
                            fontSize: 10,
                            color: badgeColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
