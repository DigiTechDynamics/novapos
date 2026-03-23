import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database_helper.dart';
import '../models/category.dart';
import '../data/dao/product_dao.dart';
import '../data/dao/sales_dao.dart';
import '../repositories/product_repository.dart';
import '../repositories/sales_repository.dart';
import '../usecases/get_products_usecase.dart';
import '../usecases/create_sale_usecase.dart';
import '../services/sync_service.dart';
import '../data/dao/sync_dao.dart';
import '../data/dao/reports_dao.dart';
import '../data/dao/settings_dao.dart';

import '../data/dao/user_dao.dart';
import '../data/dao/category_dao.dart';
import '../data/dao/analytics_dao.dart';
import '../data/dao/audit_dao.dart';
import '../repositories/analytics_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/settings_repository.dart';
import '../usecases/get_analytics_usecases.dart';
import '../services/printer_service.dart';
import '../utils/esc_pos_utils.dart';
import 'package:flutter/foundation.dart' hide Category;

import '../services/blue_thermal_printer_adapter.dart';
import '../services/connectivity_network_service.dart';
import '../services/dio_cloud_service.dart';
import '../services/inventory_service.dart';

// Database
final databaseProvider = FutureProvider((ref) async {
  return await DatabaseHelper.instance.database;
});

// Printer
final printerAdapterProvider = Provider<PrinterAdapter>(
  (ref) {
    if (kIsWeb) return MockPrinterAdapter();
    return BlueThermalPrinterAdapter();
  },
);
final receiptBuilderProvider = Provider<ReceiptBuilder>(
  (ref) => ReceiptBuilder(lineWidth: 32),
);

final printerServiceProvider = Provider<PrinterService>((ref) {
  final adapter = ref.watch(printerAdapterProvider);
  final builder = ref.watch(receiptBuilderProvider);
  final settings = ref.watch(settingsProvider).value;
  return PrinterService(
    adapter: adapter,
    builder: builder,
    printerMac: settings?.printerMac,
  );
});

final printQueueProvider = Provider<PrintQueue>((ref) {
  final service = ref.watch(printerServiceProvider);
  return PrintQueue(service);
});

// DAOs
final productDaoProvider = FutureProvider<ProductDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ProductDAOImpl(db);
});

final salesDaoProvider = FutureProvider<SalesDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return SalesDAOImpl(db);
});

final syncDaoProvider = FutureProvider<SyncDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return SyncDAOImpl(db);
});

final reportsDaoProvider = FutureProvider<ReportsDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return ReportsDAOImpl(db);
});

final inventoryServiceProvider = FutureProvider<InventoryService>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final dao = await ref.watch(productDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  return InventoryService(db: db, productDAO: dao, syncService: sync);
});

final settingsDaoProvider = FutureProvider<SettingsDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return SettingsDAOImpl(db);
});

final settingsRepoProvider = FutureProvider<SettingsRepository>((ref) async {
  final dao = await ref.watch(settingsDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  return SettingsRepositoryImpl(dao, sync);
});

final settingsProvider = FutureProvider<AppSettings>((ref) async {
  final repo = await ref.watch(settingsRepoProvider.future);
  return repo.getSettings();
});

final analyticsDaoProvider = FutureProvider<AnalyticsDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AnalyticsDAOImpl(db);
});

final auditDaoProvider = FutureProvider<AuditDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return AuditDAOImpl(db);
});

final userDaoProvider = FutureProvider<UserDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return UserDAOImpl(db);
});

// Repositories
final productRepoProvider = FutureProvider<ProductRepository>((ref) async {
  final dao = await ref.watch(productDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  final audit = await ref.watch(auditDaoProvider.future);
  final inv = await ref.watch(inventoryServiceProvider.future);
  return ProductRepositoryImpl(dao, sync, audit, inv);
});

final salesRepoProvider = FutureProvider<SalesRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  final dao = await ref.watch(salesDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  final audit = await ref.watch(auditDaoProvider.future);
  final productRepo = await ref.watch(productRepoProvider.future);
  final inv = await ref.watch(inventoryServiceProvider.future);
  return SalesRepositoryImpl(dao, sync, audit, productRepo, db, inv);
});

final analyticsRepoProvider = FutureProvider<AnalyticsRepository>((ref) async {
  final dao = await ref.watch(analyticsDaoProvider.future);
  final inv = await ref.watch(inventoryServiceProvider.future);
  final db = await ref.watch(databaseProvider.future);
  return AnalyticsRepositoryImpl(dao, inv, db);
});

final userRepoProvider = FutureProvider<UserRepository>((ref) async {
  final dao = await ref.watch(userDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  final audit = await ref.watch(auditDaoProvider.future);
  return UserRepositoryImpl(dao, sync, audit);
});

final getProductsUseCaseProvider = FutureProvider<GetProductsUseCase>((ref) async {
  final repo = await ref.watch(productRepoProvider.future);
  return GetProductsUseCase(repo);
});

final searchProductsUseCaseProvider = FutureProvider<SearchProductsUseCase>((ref) async {
  final repo = await ref.watch(productRepoProvider.future);
  return SearchProductsUseCase(repo);
});

final addProductUseCaseProvider = FutureProvider<AddProductUseCase>((ref) async {
  final repo = await ref.watch(productRepoProvider.future);
  return AddProductUseCase(repo);
});

final updateProductUseCaseProvider = FutureProvider<UpdateProductUseCase>((ref) async {
  final repo = await ref.watch(productRepoProvider.future);
  return UpdateProductUseCase(repo);
});

final deleteProductUseCaseProvider = FutureProvider<DeleteProductUseCase>((ref) async {
  final repo = await ref.watch(productRepoProvider.future);
  return DeleteProductUseCase(repo);
});

final createSaleUseCaseProvider = FutureProvider<CreateSaleUseCase>((ref) async {
  final repo = await ref.watch(salesRepoProvider.future);
  final productRepo = await ref.watch(productRepoProvider.future);
  return CreateSaleUseCase(repo, productRepo);
});

final getDashboardDataProvider = FutureProvider<GetDashboardData>((ref) async {
  final analyticsRepo = await ref.watch(analyticsRepoProvider.future);
  final productRepo = await ref.watch(productRepoProvider.future);
  return GetDashboardData(analyticsRepo, productRepo);
});

// Services
final networkServiceProvider = Provider<NetworkService>(
  (ref) => ConnectivityNetworkService(),
);

final cloudServiceProvider = FutureProvider<CloudService>((ref) async {
  final dao = await ref.read(settingsDaoProvider.future);
  return DioCloudService(dao);
});

final syncServiceProvider = FutureProvider<SyncService>((ref) async {
  final dao = await ref.read(syncDaoProvider.future);
  final network = ref.read(networkServiceProvider);
  final cloud = await ref.read(cloudServiceProvider.future);

  final service = SyncService(
    dao: dao,
    network: network,
    cloud: cloud,
  );

  // Auto-start the service
  service.start();
  return service;
});

final syncServiceNotifierProvider = Provider<SyncService>((ref) {
  return ref.watch(syncServiceProvider).value!;
});

final categoryDaoProvider = FutureProvider<CategoryDAO>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return CategoryDAOImpl(db);
});

final categoryRepoProvider = FutureProvider<CategoryRepository>((ref) async {
  final dao = await ref.watch(categoryDaoProvider.future);
  final audit = await ref.watch(auditDaoProvider.future);
  final sync = await ref.watch(syncServiceProvider.future);
  return CategoryRepositoryImpl(dao, audit, sync);
});

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = await ref.watch(categoryRepoProvider.future);
  return repo.getCategories();
});
