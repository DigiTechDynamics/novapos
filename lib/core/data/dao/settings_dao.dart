import 'package:sqflite/sqflite.dart';
import 'dart:convert';

class AppSettings {
  final String businessName;
  final String address;
  final String phone;
  final String vatNumber;
  final double vatPercentage;
  final String currency;
  final int reportCutoffHour;
  final int autoLogoutMinutes;
  final bool autoLogoutEnabled;
  final String? cloudSyncUrl;
  final String? cloudApiKey;
  final String? printerMac;
  final String? printerName;

  AppSettings({
    this.businessName = 'NovaPOS Store',
    this.address = '123 Enterprise Way',
    this.phone = '+263 77 123 4567',
    this.vatNumber = 'VAT123456',
    this.vatPercentage = 15.0,
    this.currency = 'USD',
    this.reportCutoffHour = 18,
    this.autoLogoutMinutes = 30,
    this.autoLogoutEnabled = false,
    this.cloudSyncUrl,
    this.cloudApiKey,
    this.printerMac,
    this.printerName,
  });

  AppSettings copyWith({
    String? businessName,
    String? address,
    String? phone,
    String? vatNumber,
    double? vatPercentage,
    String? currency,
    int? reportCutoffHour,
    int? autoLogoutMinutes,
    bool? autoLogoutEnabled,
    String? cloudSyncUrl,
    String? cloudApiKey,
    String? printerMac,
    String? printerName,
  }) {
    return AppSettings(
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      vatNumber: vatNumber ?? this.vatNumber,
      vatPercentage: vatPercentage ?? this.vatPercentage,
      currency: currency ?? this.currency,
      reportCutoffHour: reportCutoffHour ?? this.reportCutoffHour,
      autoLogoutMinutes: autoLogoutMinutes ?? this.autoLogoutMinutes,
      autoLogoutEnabled: autoLogoutEnabled ?? this.autoLogoutEnabled,
      cloudSyncUrl: cloudSyncUrl ?? this.cloudSyncUrl,
      cloudApiKey: cloudApiKey ?? this.cloudApiKey,
      printerMac: printerMac ?? this.printerMac,
      printerName: printerName ?? this.printerName,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': 1,
        'business_name': businessName,
        'address': address,
        'phone': phone,
        'vat_number': vatNumber,
        'vat_percentage': vatPercentage,
        'currency': currency,
        'report_cutoff_hour': reportCutoffHour,
        'auto_logout_minutes': autoLogoutMinutes,
        'auto_logout_enabled': autoLogoutEnabled ? 1 : 0,
        'cloud_sync_url': cloudSyncUrl,
        'cloud_api_key': cloudApiKey,
        'printer_mac': printerMac,
        'printer_name': printerName,
      };

  factory AppSettings.fromMap(Map<String, dynamic> map) => AppSettings(
        businessName: (map['business_name'] as String?) ?? 'NovaPOS Business',
        address: (map['address'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        vatNumber: (map['vat_number'] as String?) ?? '',
        vatPercentage: ((map['vat_percentage'] as num?) ?? 15).toDouble(),
        currency: (map['currency'] as String?) ?? 'USD',
        reportCutoffHour: ((map['report_cutoff_hour'] as num?) ?? 18).toInt(),
        autoLogoutMinutes: ((map['auto_logout_minutes'] as num?) ?? 30).toInt(),
        autoLogoutEnabled: (map['auto_logout_enabled'] as int?) == 1,
        cloudSyncUrl: map['cloud_sync_url'] as String?,
        cloudApiKey: map['cloud_api_key'] as String?,
        printerMac: map['printer_mac'] as String?,
        printerName: map['printer_name'] as String?,
      );
}

abstract class SettingsDAO {
  Future<AppSettings> getSettings();
  Future<void> saveSettings(AppSettings settings);
}

class SettingsDAOImpl implements SettingsDAO {
  final Database db;

  SettingsDAOImpl(this.db);

  @override
  Future<AppSettings> getSettings() async {
    final maps = await db.query('settings', where: 'id = 1', limit: 1);
    if (maps.isEmpty) return AppSettings();
    return AppSettings.fromMap(maps.first);
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    final data = settings.toMap();
    await db.insert(
      'settings',
      {'id': 1, ...data},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
