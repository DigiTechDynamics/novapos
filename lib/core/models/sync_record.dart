/// Represents one pending sync operation in the offline queue.
class SyncRecord {
  final int? id;
  final String tableName;
  final int recordId;
  final String action; // 'insert' | 'update' | 'delete'
  final String payload; // JSON-encoded record snapshot
  final int attempts;
  final int synced; // 0 = pending, 1 = done
  final String createdAt;
  final String? updatedAt; // for conflict resolution

  const SyncRecord({
    this.id,
    required this.tableName,
    required this.recordId,
    required this.action,
    required this.payload,
    this.attempts = 0,
    this.synced = 0,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'table_name': tableName,
    'record_id': recordId,
    'action': action,
    'payload': payload,
    'attempts': attempts,
    'synced': synced,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory SyncRecord.fromMap(Map<String, dynamic> map) => SyncRecord(
    id: map['id'] as int?,
    tableName: map['table_name'] as String,
    recordId: map['record_id'] as int,
    action: map['action'] as String,
    payload: map['payload'] as String,
    attempts: (map['attempts'] as num?)?.toInt() ?? 0,
    synced: (map['synced'] as num?)?.toInt() ?? 0,
    createdAt: map['created_at'] as String,
    updatedAt: map['updated_at'] as String?,
  );

  // Convenience factory for creating a new pending record
  factory SyncRecord.create({
    required String tableName,
    required int recordId,
    required String action,
    required String payload,
    String? updatedAt,
  }) =>
      SyncRecord(
        tableName: tableName,
        recordId: recordId,
        action: action,
        payload: payload,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: updatedAt,
      );
}

/// Represents a record that exceeded max retry attempts.
class DeadLetterRecord {
  final int? id;
  final int syncRecordId;
  final String reason;
  final String createdAt;

  DeadLetterRecord({
    this.id,
    required this.syncRecordId,
    required this.reason,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'sync_record_id': syncRecordId,
    'reason': reason,
    'created_at': createdAt,
  };
}
