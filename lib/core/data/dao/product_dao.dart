import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';

abstract class ProductDAO {
  Future<List<Product>> getAll();
  Future<Product?> getById(int id);
  Future<List<Product>> search(String query);
  Future<int> insert(Product product);
  Future<int> update(Product product);
  Future<int> delete(int id);
  Future<void> adjustStock(int productId, int delta);
  Future<List<Product>> getLowStock();
}

class ProductDAOImpl implements ProductDAO {
  final Database db;

  ProductDAOImpl(this.db);

  @override
  Future<List<Product>> getAll() async {
    final maps = await db.query('products', orderBy: 'name ASC');
    return maps.map(Product.fromMap).toList();
  }

  @override
  Future<Product?> getById(int id) async {
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  @override
  Future<List<Product>> search(String query) async {
    final maps = await db.query(
      'products',
      where: 'name LIKE ? OR sku LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'name ASC',
    );
    return maps.map(Product.fromMap).toList();
  }

  @override
  Future<int> insert(Product product) async {
    return await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> update(Product product) async {
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  @override
  Future<int> delete(int id) async {
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> adjustStock(int productId, int delta) async {
    await db.rawUpdate(
      'UPDATE products SET stock = stock + ? WHERE id = ?',
      [delta, productId],
    );
  }

  @override
  Future<List<Product>> getLowStock() async {
    final maps = await db.query(
      'products',
      where: 'stock <= low_stock_threshold',
      orderBy: 'stock ASC',
    );
    return maps.map(Product.fromMap).toList();
  }
}
