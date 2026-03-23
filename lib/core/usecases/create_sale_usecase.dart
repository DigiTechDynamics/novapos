import '../models/sale.dart';
import '../models/product.dart';
import '../repositories/sales_repository.dart';
import '../repositories/product_repository.dart';
import '../error/app_failure.dart';

class CreateSaleUseCase {
  final SalesRepository repo;
  final ProductRepository productRepo;

  CreateSaleUseCase(this.repo, this.productRepo);

  Future<void> execute(Sale sale) async {
    // ── Input Validation ──────────────────────────────────────────────────────
    if (sale.items.isEmpty) {
      throw const ValidationFailure('Cart is empty. Add items before checking out.');
    }

    final total = sale.items.fold<double>(
      0,
      (sum, item) => sum + (item.sellingPrice * item.quantity),
    );

    if (sale.amountPaid < total) {
      throw ValidationFailure(
        'Insufficient payment. Total is \$${total.toStringAsFixed(2)}, '
        'but only \$${sale.amountPaid.toStringAsFixed(2)} was provided.',
      );
    }

    for (final item in sale.items) {
      if (item.quantity <= 0) {
        throw ValidationFailure('Item "${item.productName}" has an invalid quantity.');
      }
      
      // ── Stock Check ────────────────────────────────────────────────────────
      final product = await productRepo.getById(item.productId);
      if (product == null) {
        throw ValidationFailure('Product "${item.productName}" not found.');
      }
      if (product.stock < item.quantity) {
        throw ValidationFailure(
          'Insufficient stock for "${item.productName}". '
          'Available: ${product.stock}, Requested: ${item.quantity}',
        );
      }

      if (item.sellingPrice < 0) {
        throw ValidationFailure('Item "${item.productName}" has a negative price.');
      }
    }

    // ── Persist ───────────────────────────────────────────────────────────────
    try {
      await repo.createSale(sale);
    } catch (e) {
      throw DatabaseFailure('Failed to save sale: ${e.toString()}');
    }
  }
}
