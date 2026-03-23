import 'dart:convert';
import 'package:sqflite/sqflite.dart';

abstract class AuditDAO {
  Future<void> insertLog({
    required String action,
    String? tableName,
    int? recordId,
    int? userId,
    Map<String, dynamic>? metadata,
  });
  Future<List<Map<String, dynamic>>> getLogs({String? action, int? limit});
}

class AuditDAOImpl implements AuditDAO {
  final Database db;
  AuditDAOImpl(this.db);

  @override
  Future<void> insertLog({
    required String action,
    String? tableName,
    int? recordId,
    int? userId,
    Map<String, dynamic>? metadata,
  }) async {
    await db.insert('audit_logs', {
      'action': action,
      'table_name': tableName,
      'record_id': recordId,
      'user_id': userId,
      'metadata': metadata != null ? jsonEncode(metadata) : null,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getLogs({String? action, int? limit}) async {
    return await db.query(
      'audit_logs',
      where: action != null ? 'action = ?' : null,
      whereArgs: action != null ? [action] : null,
      limit: limit ?? 100,
      orderBy: 'timestamp DESC',
    );
  }
}
