// NovaPOS DAO + UI Integration (Production Grade)
// Connects SQLite DAO layer with Flutter UI using Riverpod
// Package: com.digitaltechdynamics.novapos

// =====================================
// 🗄️ DATABASE HELPER
// =====================================

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('novapos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE products (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT,
      selling_price REAL,
      cost_price REAL,
      stock INTEGER
    )
    ''');
  }
}

// =====================================
// 📦 PRODUCT DAO
// =====================================

class ProductDAO {
  final dbHelper = DatabaseHelper.instance;

  Future<int> insertProduct(Map<String, dynamic> data) async {
    final db = await dbHelper.database;
    return await db.insert('products', data);
  }

  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await dbHelper.database;
    return await db.query('products');
  }
}

// =====================================
// 📚 REPOSITORY
// =====================================

class ProductRepository {
  final ProductDAO dao;

  ProductRepository(this.dao);

  Future<List<Map<String, dynamic>>> fetchProducts() async {
    return await dao.getProducts();
  }

  Future<void> addProduct(Map<String, dynamic> product) async {
    await dao.insertProduct(product);
  }
}

// =====================================
// 🧠 USE CASE
// =====================================

class GetProductsUseCase {
  final ProductRepository repo;

  GetProductsUseCase(this.repo);

  Future<List<Map<String, dynamic>>> execute() async {
    return await repo.fetchProducts();
  }
}

// =====================================
// 📦 RIVERPOD PROVIDERS
// =====================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

final productDAOProvider = Provider((ref) => ProductDAO());

final productRepoProvider = Provider((ref) {
  return ProductRepository(ref.read(productDAOProvider));
});

final getProductsProvider = Provider((ref) {
  return GetProductsUseCase(ref.read(productRepoProvider));
});

final productsListProvider = FutureProvider((ref) async {
  return ref.read(getProductsProvider).execute();
});

// =====================================
// 🎨 UI (PRODUCT GRID)
// =====================================

import 'package:flutter/material.dart';

class ProductGridScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Products')),
      body: productsAsync.when(
        data: (products) => GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return Card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(product['name']),
                  Text('\$${product['selling_price']}'),
                ],
              ),
            );
          },
        ),
        loading: () => Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// =====================================
// 🚀 RESULT
// =====================================

// Full flow:
// UI → Riverpod → UseCase → Repository → DAO → SQLite
// Data flows back to UI reactively

// This is now a working foundation for NovaPOS frontend + backend integration
