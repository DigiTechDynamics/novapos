import '../models/user_model.dart';
import '../data/dao/user_dao.dart';
import '../services/sync_service.dart';
import '../data/dao/audit_dao.dart';

abstract class UserRepository {
  Future<List<AppUser>> getUsers();
  Future<AppUser?> getById(int id);
  Future<AppUser?> getByPinHash(String pinHash);
  Future<void> addUser(AppUser user);
  Future<void> updateUser(AppUser user);
  Future<void> deleteUser(int id);
}

class UserRepositoryImpl implements UserRepository {
  final UserDAO dao;
  final SyncService sync;
  final AuditDAO audit;

  UserRepositoryImpl(this.dao, this.sync, this.audit);

  @override
  Future<List<AppUser>> getUsers() => dao.getAllUsers();

  @override
  Future<AppUser?> getById(int id) => dao.getUserById(id);

  @override
  Future<AppUser?> getByPinHash(String pinHash) => dao.getUserByPinHash(pinHash);

  @override
  Future<void> addUser(AppUser user) async {
    final id = await dao.insertUser(user);
    await audit.insertLog(
      action: 'USER_ADD',
      tableName: 'users',
      recordId: id,
      metadata: user.toMap(),
    );
    await sync.enqueue('users', id, 'insert', user.toMap());
  }

  @override
  Future<void> updateUser(AppUser user) async {
    await dao.updateUser(user);
    await audit.insertLog(
      action: 'USER_UPDATE',
      tableName: 'users',
      recordId: user.id,
      metadata: user.toMap(),
    );
    if (user.id != null) {
      await sync.enqueue('users', user.id!, 'update', user.toMap());
    }
  }

  @override
  Future<void> deleteUser(int id) async {
    await dao.deleteUser(id);
    await audit.insertLog(
      action: 'USER_DELETE',
      tableName: 'users',
      recordId: id,
    );
    await sync.enqueue('users', id, 'delete', {'id': id});
  }
}
