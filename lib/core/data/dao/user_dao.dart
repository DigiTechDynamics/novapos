import 'package:sqflite/sqflite.dart';
import '../../models/user_model.dart';

abstract class UserDAO {
  Future<List<AppUser>> getAllUsers();
  Future<AppUser?> getUserById(int id);
  Future<AppUser?> getUserByPinHash(String pinHash);
  Future<int> insertUser(AppUser user);
  Future<int> updateUser(AppUser user);
  Future<int> deleteUser(int id);
}

class UserDAOImpl implements UserDAO {
  final Database db;

  UserDAOImpl(this.db);

  @override
  Future<List<AppUser>> getAllUsers() async {
    final List<Map<String, dynamic>> maps = await db.query('users', where: 'is_active = 1');
    return List.generate(maps.length, (i) => AppUser.fromMap(maps[i]));
  }

  @override
  Future<AppUser?> getUserById(int id) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return AppUser.fromMap(maps.first);
  }

  @override
  Future<AppUser?> getUserByPinHash(String pinHash) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'pin_hash = ? AND is_active = 1',
      whereArgs: [pinHash],
    );
    if (maps.isEmpty) return null;
    return AppUser.fromMap(maps.first);
  }

  @override
  Future<int> insertUser(AppUser user) async {
    return await db.insert('users', user.toMap());
  }

  @override
  Future<int> updateUser(AppUser user) async {
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  @override
  Future<int> deleteUser(int id) async {
    // Soft delete
    return await db.update(
      'users',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
