import 'package:sqflite/sqflite.dart';
import '../../models/category.dart';

abstract class CategoryDAO {
  Future<List<Category>> getAll();
  Future<int> insert(Category category);
  Future<void> update(Category category);
  Future<void> delete(int id);
}

class CategoryDAOImpl implements CategoryDAO {
  final Database db;
  CategoryDAOImpl(this.db);

  @override
  Future<List<Category>> getAll() async {
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map(Category.fromMap).toList();
  }

  @override
  Future<int> insert(Category category) async {
    return await db.insert('categories', category.toMap());
  }

  @override
  Future<void> update(Category category) async {
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  @override
  Future<void> delete(int id) async {
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
