import 'package:dio/dio.dart';
import '../services/sync_service.dart';
import '../data/dao/settings_dao.dart';

class DioCloudService implements CloudService {
  final Dio _dio = Dio();
  final SettingsDAO settingsDao;

  DioCloudService(this.settingsDao);

  Future<Options> _options() async {
    final settings = await settingsDao.getSettings();
    return Options(
      headers: {
        if (settings.cloudApiKey != null) 'X-API-Key': settings.cloudApiKey,
        'Content-Type': 'application/json',
      },
    );
  }

  Future<String?> _baseUrl() async {
    final settings = await settingsDao.getSettings();
    return settings.cloudSyncUrl;
  }

  @override
  Future<void> upsert(String table, int id, Map<String, dynamic> data) async {
    final base = await _baseUrl();
    if (base == null || base.isEmpty) return;

    final url = '$base/$table/$id';
    await _dio.put(
      url,
      data: data,
      options: await _options(),
    );
  }

  @override
  Future<void> delete(String table, int id) async {
    final base = await _baseUrl();
    if (base == null || base.isEmpty) return;

    final url = '$base/$table/$id';
    await _dio.delete(
      url,
      options: await _options(),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLatest(String table, String? since) async {
    final base = await _baseUrl();
    if (base == null || base.isEmpty) return [];

    final url = '$base/$table';
    final response = await _dio.get(
      url,
      queryParameters: {
        if (since != null) 'since': since,
      },
      options: await _options(),
    );

    if (response.data is List) {
      return List<Map<String, dynamic>>.from(response.data);
    }
    return [];
  }
}
