import 'package:sqflite/sqflite.dart';
import '../../models/sync_record.dart';

abstract class SyncDAO {
  Future<List<SyncRecord>> fetchBatch(int limit);
  Future<void> markSynced(List<int> ids);
  Future<void> incrementAttempts(int id);
  Future<void> persistDeadLetter(SyncRecord record, String reason);
  Future<void> enqueue(SyncRecord record);
}

class SyncDAOImpl implements SyncDAO {
  final Database db;

  SyncDAOImpl(this.db);

  @override
  Future<List<SyncRecord>> fetchBatch(int limit) async {
    final List<Map<String, dynamic>> maps = await db.query(
      'sync_queue',
      where: 'synced = ?',
      whereArgs: [0],
      limit: limit,
      orderBy: 'created_at ASC',
    );
    return maps.map((e) => SyncRecord.fromMap(e)).toList();
  }

  @override
  Future<void> markSynced(List<int> ids) async {
    if (ids.isEmpty) return;
    await db.update(
      'sync_queue',
      {'synced': 1},
      where: 'id IN (${ids.join(',')})',
    );
  }

  @override
  Future<void> incrementAttempts(int id) async {
    await db.rawUpdate(
      'UPDATE sync_queue SET attempts = attempts + 1 WHERE id = ?',
      [id],
    );
  }

  @override
  Future<void> persistDeadLetter(SyncRecord record, String reason) async {
    await db.transaction((txn) async {
      // 1) Mark as synced so it won't be picked up again
      await txn.update(
        'sync_queue',
        {'synced': 1},
        where: 'id = ?',
        whereArgs: [record.id],
      );

      // 2) Add to dead letter queue
      final deadLetter = DeadLetterRecord(
        syncRecordId: record.id!,
        reason: reason,
        createdAt: DateTime.now().toIso8601String(),
      );
      await txn.insert('dead_letter_queue', deadLetter.toMap());
    });
  }

  @override
  Future<void> enqueue(SyncRecord record) async {
    await db.insert('sync_queue', record.toMap());
  }
}
