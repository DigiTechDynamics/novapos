import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static const _databaseName = "novapos.db";
  static const _databaseVersion = 10; // v10: ICS system, images, price history

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      // Use sqflite_common_ffi_web for Chrome/Web — stores data in IndexedDB.
      databaseFactory = databaseFactoryFfiWeb;
      return await openDatabase(
        _databaseName,
        version: _databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    }

    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    // WAL journal mode is not supported on web (IndexedDB-backed sqlite).
    if (!kIsWeb) {
      await db.execute('PRAGMA journal_mode = WAL');
    }
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Drop all old tables & indices (from V1)
    await db.execute('DROP VIEW IF EXISTS sales_business_day');
    await db.execute('DROP TRIGGER IF EXISTS log_sale');
    await db.execute('DROP TRIGGER IF EXISTS restore_stock');
    await db.execute('DROP TRIGGER IF EXISTS reduce_stock');
    await db.execute('DROP INDEX IF EXISTS idx_sync_unsynced');
    await db.execute('DROP INDEX IF EXISTS idx_sale_items_sale');
    await db.execute('DROP INDEX IF EXISTS idx_sales_date');
    await db.execute('DROP INDEX IF EXISTS idx_products_name');
    await db.execute('DROP TABLE IF EXISTS audit_logs');
    await db.execute('DROP TABLE IF EXISTS dead_letter_queue');
    await db.execute('DROP TABLE IF EXISTS sync_queue');
    await db.execute('DROP TABLE IF EXISTS quotation_items');
    await db.execute('DROP TABLE IF EXISTS quotations');
    await db.execute('DROP TABLE IF EXISTS settings');
    await db.execute('DROP TABLE IF EXISTS payments');
    await db.execute('DROP TABLE IF EXISTS sale_items');
    await db.execute('DROP TABLE IF EXISTS sales');
    await db.execute('DROP TABLE IF EXISTS products');
    await db.execute('DROP TABLE IF EXISTS categories');
    await db.execute('DROP TABLE IF EXISTS users');

    // Recreate new schema
    await _onCreate(db, newVersion);
  }

  Future _onCreate(Database db, int version) async {
    // USERS
    await db.execute('''
      CREATE TABLE users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          pin_hash TEXT NOT NULL,
          role TEXT NOT NULL CHECK(role IN ('cashier','supervisor')),
          is_active INTEGER DEFAULT 1 CHECK(is_active IN (0,1)),
          created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // CATEGORIES
    await db.execute('''
      CREATE TABLE categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE
      )
    ''');

    // PRODUCTS
    await db.execute('''
      CREATE TABLE products (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          category_id INTEGER,
          selling_price REAL NOT NULL CHECK(selling_price >= 0),
          cost_price REAL NOT NULL CHECK(cost_price >= 0),
          stock INTEGER NOT NULL CHECK(stock >= 0),
          barcode TEXT UNIQUE,
          image_path TEXT,
          weighted_average_cost REAL DEFAULT 0,
          last_cost_price REAL DEFAULT 0,
          vat_exempt INTEGER DEFAULT 0 CHECK(vat_exempt IN (0,1)),
          low_stock_threshold INTEGER DEFAULT 5,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY(category_id) REFERENCES categories(id)
      )
    ''');

    // SALES
    await db.execute('''
      CREATE TABLE sales (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          total REAL NOT NULL CHECK(total >= 0),
          vat_amount REAL DEFAULT 0 CHECK(vat_amount >= 0),
          profit REAL DEFAULT 0,
          payment_method TEXT NOT NULL CHECK(payment_method IN ('cash','ecocash','swipe')),
          amount_paid REAL,
          change_given REAL,
          user_id INTEGER,
          is_refund INTEGER DEFAULT 0 CHECK(is_refund IN (0,1)),
          created_at TEXT NOT NULL,
          FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    // SALE ITEMS
    await db.execute('''
      CREATE TABLE sale_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sale_id INTEGER NOT NULL,
          product_id INTEGER NOT NULL,
          quantity INTEGER NOT NULL CHECK(quantity > 0),
          selling_price REAL NOT NULL,
          cost_price REAL NOT NULL,
          total REAL NOT NULL,
          FOREIGN KEY(sale_id) REFERENCES sales(id) ON DELETE CASCADE,
          FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');

    // PAYMENTS
    await db.execute('''
      CREATE TABLE payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sale_id INTEGER,
          method TEXT,
          amount REAL,
          FOREIGN KEY(sale_id) REFERENCES sales(id)
      )
    ''');

    // SETTINGS
    await db.execute('''
      CREATE TABLE settings (
          id INTEGER PRIMARY KEY CHECK(id = 1),
          business_name TEXT,
          address TEXT,
          phone TEXT,
          vat_number TEXT,
          vat_percentage REAL DEFAULT 15,
          report_cutoff_hour INTEGER DEFAULT 18,
          currency TEXT DEFAULT 'USD',
          auto_logout_enabled INTEGER DEFAULT 0,
          auto_logout_minutes INTEGER DEFAULT 30,
          cloud_sync_url TEXT,
          cloud_api_key TEXT,
          printer_mac TEXT,
          printer_name TEXT
      )
    ''');

    // QUOTATIONS
    await db.execute('''
      CREATE TABLE quotations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          total REAL NOT NULL,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          created_by INTEGER,
          FOREIGN KEY(created_by) REFERENCES users(id)
      )
    ''');

    // QUOTATION ITEMS
    await db.execute('''
      CREATE TABLE quotation_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          quotation_id INTEGER,
          product_id INTEGER,
          quantity INTEGER,
          price REAL,
          FOREIGN KEY(quotation_id) REFERENCES quotations(id) ON DELETE CASCADE,
          FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');

    // SYNC QUEUE
    await db.execute('''
      CREATE TABLE sync_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          table_name TEXT NOT NULL,
          record_id INTEGER NOT NULL,
          action TEXT CHECK(action IN ('insert','update','delete')),
          payload TEXT,
          attempts INTEGER DEFAULT 0,
          synced INTEGER DEFAULT 0 CHECK(synced IN (0,1)),
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT
      )
    ''');

    // DEAD LETTER QUEUE
    await db.execute('''
      CREATE TABLE dead_letter_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sync_record_id INTEGER,
          reason TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // AUDIT LOGS
    await db.execute('''
      CREATE TABLE audit_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          action TEXT NOT NULL,
          table_name TEXT,
          record_id INTEGER,
          user_id INTEGER,
          metadata TEXT,
          timestamp TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY(user_id) REFERENCES users(id)
      )
    ''');

    // INDEXES
    await db.execute('CREATE INDEX idx_products_name ON products(name)');
    await db.execute('CREATE INDEX idx_sales_date ON sales(created_at)');
    await db.execute('CREATE INDEX idx_sale_items_sale ON sale_items(sale_id)');
    await db.execute('CREATE INDEX idx_sync_unsynced ON sync_queue(synced)');

    // INVENTORY MOVEMENTS
    await db.execute('''
      CREATE TABLE inventory_movements (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER NOT NULL,
          type TEXT NOT NULL CHECK(type IN ('SALE','REFUND','ADJUSTMENT','RECEIVE')),
          delta INTEGER NOT NULL,
          previous_stock INTEGER,
          new_stock INTEGER,
          reference_id INTEGER,
          reason TEXT,
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');

    // PRICE HISTORY
    await db.execute('''
      CREATE TABLE price_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER NOT NULL,
          old_price REAL,
          new_price REAL,
          type TEXT NOT NULL CHECK(type IN ('SELLING','COST')),
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');

    // Triggers removed in V10 to prevent double-decrement and allow for 
    // comprehensive traceability in the Repository/Service layer.


    // BUSINESS DAY VIEW
    await db.execute('''
      CREATE VIEW sales_business_day AS
      SELECT *,
      DATE(datetime(created_at, '-6 hours')) AS business_date
      FROM sales
    ''');

    // Seed demo data
    await _seedData(db);
  }

  Future _seedData(Database db) async {
    // Categories
    await db.insert('categories', {'name': 'Beverages'});
    await db.insert('categories', {'name': 'Snacks'});
    await db.insert('categories', {'name': 'Groceries'});
    await db.insert('categories', {'name': 'Dairy'});
    await db.insert('categories', {'name': 'Electronics'});

    final now = DateTime.now().toIso8601String();

    // Beverages (category_id = 1)
    await db.insert('products', {'name': 'Coca-Cola 500ml',   'category_id': 1, 'selling_price': 1.50, 'cost_price': 0.80, 'stock': 120, 'barcode': '5000112637922', 'created_at': now});
    await db.insert('products', {'name': 'Still Water 750ml', 'category_id': 1, 'selling_price': 0.75, 'cost_price': 0.30, 'stock': 200, 'barcode': '5010251087625', 'created_at': now});
    await db.insert('products', {'name': 'Orange Juice 1L',   'category_id': 1, 'selling_price': 2.20, 'cost_price': 1.20, 'stock': 60,  'barcode': '5000107006024', 'created_at': now});
    await db.insert('products', {'name': 'Energy Drink 250ml','category_id': 1, 'selling_price': 1.80, 'cost_price': 0.90, 'stock': 80,  'barcode': '9002490100070', 'created_at': now});

    // Snacks (category_id = 2)
    await db.insert('products', {'name': 'Lay\'s Chips 150g',  'category_id': 2, 'selling_price': 1.20, 'cost_price': 0.65, 'stock': 90,  'barcode': '5053990127015', 'created_at': now});
    await db.insert('products', {'name': 'Biscuits Pack',      'category_id': 2, 'selling_price': 0.90, 'cost_price': 0.45, 'stock': 150, 'barcode': '7622300441678', 'created_at': now});
    await db.insert('products', {'name': 'Chocolate Bar 50g',  'category_id': 2, 'selling_price': 1.10, 'cost_price': 0.55, 'stock': 100, 'barcode': '4000417025007', 'created_at': now});

    // Groceries (category_id = 3)
    await db.insert('products', {'name': 'White Bread Loaf',   'category_id': 3, 'selling_price': 1.40, 'cost_price': 0.75, 'stock': 40,  'barcode': '5010251129820', 'created_at': now});
    await db.insert('products', {'name': 'Rice 2kg',           'category_id': 3, 'selling_price': 3.50, 'cost_price': 2.00, 'stock': 50,  'barcode': '5000347002700', 'created_at': now});
    await db.insert('products', {'name': 'Cooking Oil 750ml',  'category_id': 3, 'selling_price': 2.80, 'cost_price': 1.60, 'stock': 35,  'barcode': '8014024009055', 'created_at': now});

    // Dairy (category_id = 4)
    await db.insert('products', {'name': 'Full Cream Milk 1L', 'category_id': 4, 'selling_price': 1.60, 'cost_price': 0.90, 'stock': 55,  'barcode': '5000118900408', 'created_at': now});
    await db.insert('products', {'name': 'Yoghurt 500g',       'category_id': 4, 'selling_price': 1.30, 'cost_price': 0.70, 'stock': 30,  'created_at': now});
  }
}
