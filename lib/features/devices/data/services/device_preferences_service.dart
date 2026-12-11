import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class DevicePreference {
  final String? label;
  final bool isFavorite;

  const DevicePreference({this.label, this.isFavorite = false});

  Map<String, Object?> toJson() => {'label': label, 'isFavorite': isFavorite};

  factory DevicePreference.fromJson(Map<String, dynamic> json) {
    return DevicePreference(
      label: json['label'] as String?,
      isFavorite: json['isFavorite'] == true,
    );
  }
}

class DevicePreferencesService {
  static const _storageKey = 'constellation_device_preferences_v1';

  Future<Map<String, DevicePreference>> loadAll() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return {};

    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};

    final result = <String, DevicePreference>{};

    for (final entry in decoded.entries) {
      if (entry.value is Map) {
        result[entry.key.toString()] = DevicePreference.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
      }
    }

    return result;
  }

  Future<void> save(String identifier, DevicePreference preference) async {
    final preferences = await SharedPreferences.getInstance();
    final current = await loadAll();

    current[identifier] = preference;

    final encoded = <String, Object?>{
      for (final entry in current.entries) entry.key: entry.value.toJson(),
    };

    await preferences.setString(_storageKey, jsonEncode(encoded));
  }

  Future<Map<String, DevicePreference>> migrateToMacAddresses(
    Map<String, String> macAddresses,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final current = await loadAll();
    var changed = false;

    for (final entry in macAddresses.entries) {
      final ipAddress = entry.key;
      final macAddress = entry.value.toUpperCase();

      final ipPreference = current[ipAddress];

      if (ipPreference == null) continue;

      final macPreference = current[macAddress];

      current[macAddress] = DevicePreference(
        label: macPreference?.label?.trim().isNotEmpty == true
            ? macPreference!.label
            : ipPreference.label,
        isFavorite:
            (macPreference?.isFavorite ?? false) || ipPreference.isFavorite,
      );

      current.remove(ipAddress);
      changed = true;
    }

    if (changed) {
      final encoded = <String, Object?>{
        for (final entry in current.entries) entry.key: entry.value.toJson(),
      };

      await preferences.setString(_storageKey, jsonEncode(encoded));
    }

    return current;
  }
}
