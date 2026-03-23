import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/dao/sync_dao.dart';
import '../models/sync_record.dart';

// =====================================
// 🌐 NETWORK ABSTRACTION
// =====================================

abstract class NetworkService {
  Future<bool> isConnected();
}

class MockNetworkService implements NetworkService {
  @override
  Future<bool> isConnected() async => true; // Simulate persistent connection
}

// =====================================
// ☁️ CLOUD ABSTRACTION
// =====================================

abstract class CloudService {
  Future<void> upsert(String table, int id, Map<String, dynamic> data);
  Future<void> delete(String table, int id);
  Future<List<Map<String, dynamic>>> fetchLatest(String table, String? since);
}

class MockCloudService implements CloudService {
  @override
  Future<void> upsert(String table, int id, Map<String, dynamic> data) async {
    debugPrint('[CLOUD] UPSERT on $table:$id -> ${jsonEncode(data)}');
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> delete(String table, int id) async {
    debugPrint('[CLOUD] DELETE on $table:$id');
    await Future.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLatest(String table, String? since) async {
    debugPrint('[CLOUD] FETCH LATEST on $table since $since');
    await Future.delayed(const Duration(milliseconds: 400));
    return [];
  }
}

// =====================================
// ⚙️ CONFIG
// =====================================

class SyncConfig {
  final int batchSize;
  final int maxAttempts;
  final Duration baseDelay;
  final Duration interval;

  const SyncConfig({
    this.batchSize = 20,
    this.maxAttempts = 5,
    this.baseDelay = const Duration(seconds: 2),
    this.interval = const Duration(seconds: 30),
  });
}

// =====================================
// 🔁 ENTERPRISE SYNC SERVICE
// =====================================

class SyncService {
  final SyncDAO dao;
  final NetworkService network;
  final CloudService cloud;
  final SyncConfig config;

  bool _running = false;
  Timer? _timer;

  SyncService({
    required this.dao,
    required this.network,
    required this.cloud,
    this.config = const SyncConfig(),
  });

  int _consecutiveFailures = 0;

  /// Single execution pass of the sync engine
  Future<void> runOnce() async {
    if (!await network.isConnected()) {
      return;
    }

    final batch = await dao.fetchBatch(config.batchSize);
    if (batch.isEmpty) return;

    final successIds = <int>[];

    for (final rec in batch) {
      try {
        final data = jsonDecode(rec.payload) as Map<String, dynamic>;

        if (rec.updatedAt != null) {
          data['_client_updated_at'] = rec.updatedAt;
        }

        switch (rec.action) {
          case 'insert':
          case 'update':
            await cloud.upsert(rec.tableName, rec.recordId, data);
            break;
          case 'delete':
            await cloud.delete(rec.tableName, rec.recordId);
            break;
        }

        successIds.add(rec.id!);
      } catch (e) {
        await dao.incrementAttempts(rec.id!);

        if (rec.attempts + 1 >= config.maxAttempts) {
          await dao.persistDeadLetter(rec, e.toString());
        }
      }
    }

    if (successIds.isNotEmpty) {
      await dao.markSynced(successIds);
    }
  }

  /// Background loop using recursive scheduling for backoff
  Future<void> _loop() async {
    if (!_running) return;

    try {
      await runOnce();
      _consecutiveFailures = 0;
    } catch (e) {
      debugPrint('[SYNC] Pass failed: \$e');
      _consecutiveFailures++;
    }

    final delay = _consecutiveFailures > 0
        ? calculateBackoff(_consecutiveFailures)
        : config.interval;
    
    // Also try pulling updates
    await pullUpdates();

    _timer = Timer(delay, _loop);
  }

  /// Pull data from cloud and update local DB
  Future<void> pullUpdates() async {
    if (!await network.isConnected()) return;
    
    // Logic: Fetch products, categories, etc.
    // In a real app, we'd use a registry of pullable tables.
    // For now, let's just trace the intent.
    try {
      final remoteProducts = await cloud.fetchLatest('products', null);
      if (remoteProducts.isNotEmpty) {
        debugPrint('[SYNC] Pulled \${remoteProducts.length} products from cloud.');
        // TODO: Apply updates to local DAOs. This requires references to all DAOs.
      }
    } catch (e) {
      debugPrint('[SYNC] Pull failed: \$e');
    }
  }

  /// Starts the continuous background sync loop
  void start() {
    if (_running) return;
    _running = true;
    debugPrint('[SYNC] Enterprise Sync Service Started.');
    _loop();
  }

  /// Stops the background sync loop
  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
    debugPrint('[SYNC] Enterprise Sync Service Stopped.');
  }

  /// Add a new record to the sync queue from the application
  Future<void> enqueue(String table, int recordId, String action, Map<String, dynamic> data) async {
    final record = SyncRecord.create(
      tableName: table,
      recordId: recordId,
      action: action,
      payload: jsonEncode(data),
      updatedAt: DateTime.now().toIso8601String(),
    );
    await dao.enqueue(record);
    
    // Trigger an immediate sync of available records
    if (_running) {
      runOnce();
    }
  }

  /// Exponential backoff logic helper (could be used for dynamic interval adjustment)
  Duration calculateBackoff(int attempt) {
    final factor = 1 << attempt; // 2^attempt
    return config.baseDelay * factor;
  }
}
