import '../data/dao/settings_dao.dart';
import '../services/sync_service.dart';

abstract class SettingsRepository {
  Future<AppSettings> getSettings();
  Future<void> saveSettings(AppSettings settings);
}

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsDAO dao;
  final SyncService sync;

  SettingsRepositoryImpl(this.dao, this.sync);

  @override
  Future<AppSettings> getSettings() => dao.getSettings();

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await dao.saveSettings(settings);
    // Enqueue for sync
    await sync.enqueue('settings', 1, 'update', settings.toMap());
  }
}
