import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../models/sync_record.dart';

class SyncEngine {
  final Database db;

  SyncEngine(this.db);

  /// Add a new job to the sync queue.
  Future<void> enqueue(String tableName, int recordId, String action) async {
    final job = SyncRecord.create(
      tableName: tableName,
      recordId: recordId,
      action: action,
      payload: '', // Added empty payload since SyncRecord requires it
    );
    await db.insert('sync_queue', job.toMap());

    // Process queue after enqueuing
    processQueue();
  }

  /// Process unsynced jobs in the queue
  Future<void> processQueue() async {
    final List<Map<String, dynamic>> maps = await db.query(
      'sync_queue',
      where: 'synced = ?',
      whereArgs: [0],
    );

    if (maps.isEmpty) return;

    for (var map in maps) {
      final job = SyncRecord.fromMap(map);
      try {
        // MOCK: Simulate network call to sync to Firebase or other backend
        debugPrint(
          'Syncing job ${job.id} (${job.action} on ${job.tableName}:${job.recordId}) to external server...',
        );
        await Future.delayed(const Duration(milliseconds: 500));

        // Mark as synced
        await db.update(
          'sync_queue',
          {'synced': 1},
          where: 'id = ?',
          whereArgs: [job.id],
        );
        debugPrint('Job ${job.id} synced successfully.');
      } catch (e) {
        debugPrint('Failed to sync job ${job.id}: $e');
      }
    }
  }
}
