import '../models/category.dart';
import '../data/dao/category_dao.dart';
import '../data/dao/audit_dao.dart';
import '../services/sync_service.dart';

abstract class CategoryRepository {
  Future<List<Category>> getCategories();
  Future<void> addCategory(Category category);
  Future<void> deleteCategory(int id);
}

class CategoryRepositoryImpl implements CategoryRepository {
  final CategoryDAO dao;
  final AuditDAO audit;
  final SyncService sync;

  CategoryRepositoryImpl(this.dao, this.audit, this.sync);

  @override
  Future<List<Category>> getCategories() => dao.getAll();

  @override
  Future<void> addCategory(Category category) async {
    final id = await dao.insert(category);
    await audit.insertLog(
      action: 'CATEGORY_ADD',
      tableName: 'categories',
      recordId: id,
      metadata: category.toMap(),
    );
    await sync.enqueue('categories', id, 'insert', category.toMap());
  }

  @override
  Future<void> deleteCategory(int id) async {
    await dao.delete(id);
    await audit.insertLog(
      action: 'CATEGORY_DELETE',
      tableName: 'categories',
      recordId: id,
    );
    await sync.enqueue('categories', id, 'delete', {'id': id});
  }
}
