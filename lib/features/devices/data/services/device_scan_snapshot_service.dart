import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/device_type.dart';
import 'device_scan_service.dart';
import 'device_preferences_service.dart';

class DeviceScanSnapshotService {
  static const String _snapshotKey = 'constellation_last_device_scan_v1';
  static const String _timestampKey = 'constellation_last_device_scan_time';

  Future<void> save(DeviceScanResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final completedAt = DateTime.now();

    final snapshot = {
      'devices': result.devices,
      'macAddresses': result.macAddresses,
      'hostnames': result.hostnames,
      'deviceTypes': {
        for (final entry in result.deviceTypes.entries)
          entry.key: {
            'type': entry.value.type.name,
            'confidence': entry.value.confidence.name,
            'manufacturer': entry.value.manufacturer,
            'hostname': entry.value.hostname,
            'reason': entry.value.reason,
          },
      },
      'gatewayIp': result.gatewayIp,
      'localIp': result.localIp,
    };

    await prefs.setString(_snapshotKey, jsonEncode(snapshot));
    await prefs.setInt(_timestampKey, completedAt.millisecondsSinceEpoch);
  }

  Future<DateTime?> loadTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_timestampKey);

    if (timestamp == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  Future<DeviceScanResult?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_snapshotKey);

    if (saved == null) return null;

    try {
      final snapshot = jsonDecode(saved) as Map<String, dynamic>;

      final devices = List<String>.from(snapshot['devices'] as List);

      final macAddresses = Map<String, String>.from(
        snapshot['macAddresses'] as Map,
      );

      final hostnames = Map<String, String>.from(snapshot['hostnames'] as Map);

      final rawTypes = snapshot['deviceTypes'] as Map<String, dynamic>;

      final deviceTypes = <String, DeviceTypeResult>{};

      for (final entry in rawTypes.entries) {
        final data = entry.value as Map<String, dynamic>;

        deviceTypes[entry.key] = DeviceTypeResult(
          type: DeviceType.values.firstWhere(
            (value) => value.name == data['type'],
            orElse: () => DeviceType.unknown,
          ),
          confidence: RecognitionConfidence.values.firstWhere(
            (value) => value.name == data['confidence'],
            orElse: () => RecognitionConfidence.none,
          ),
          manufacturer: data['manufacturer'] as String?,
          hostname: data['hostname'] as String?,
          reason: data['reason'] as String? ?? '',
        );
      }

      final preferences = await DevicePreferencesService().loadAll();

      return DeviceScanResult(
        devices: devices,
        macAddresses: macAddresses,
        hostnames: hostnames,
        deviceTypes: deviceTypes,
        preferences: preferences,
        gatewayIp: snapshot['gatewayIp'] as String?,
        localIp: snapshot['localIp'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
