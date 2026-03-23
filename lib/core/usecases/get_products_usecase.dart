import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../error/app_failure.dart';

class GetProductsUseCase {
  final ProductRepository repo;
  GetProductsUseCase(this.repo);

  Future<List<Product>> execute() async {
    try {
      return await repo.getProducts();
    } catch (e) {
      throw DatabaseFailure('Failed to load products: ${e.toString()}');
    }
  }
}

class SearchProductsUseCase {
  final ProductRepository repo;
  SearchProductsUseCase(this.repo);

  Future<List<Product>> execute(String query) async {
    if (query.trim().isEmpty) return repo.getProducts();
    try {
      return await repo.searchProducts(query);
    } catch (e) {
      throw DatabaseFailure('Search failed: ${e.toString()}');
    }
  }
}

class AddProductUseCase {
  final ProductRepository repo;
  AddProductUseCase(this.repo);

  Future<void> execute(Product product) async {
    if (product.name.trim().isEmpty) {
      throw const ValidationFailure('Product name cannot be empty.');
    }
    if (product.sellingPrice < 0) {
      throw const ValidationFailure('Selling price cannot be negative.');
    }
    if (product.stock < 0) {
      throw const ValidationFailure('Stock cannot be negative.');
    }
    try {
      await repo.addProduct(product);
    } catch (e) {
      throw DatabaseFailure('Failed to add product: ${e.toString()}');
    }
  }
}

class UpdateProductUseCase {
  final ProductRepository repo;
  UpdateProductUseCase(this.repo);

  Future<void> execute(Product product) async {
    if (product.id == null) {
      throw const ValidationFailure('Cannot update a product without an ID.');
    }
    try {
      await repo.updateProduct(product);
    } catch (e) {
      throw DatabaseFailure('Failed to update product: ${e.toString()}');
    }
  }
}

class DeleteProductUseCase {
  final ProductRepository repo;
  DeleteProductUseCase(this.repo);

  Future<void> execute(int id) async {
    try {
      await repo.deleteProduct(id);
    } catch (e) {
      throw DatabaseFailure('Failed to delete product: ${e.toString()}');
    }
  }
}
