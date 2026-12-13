import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/device_history_event.dart';
import '../../domain/models/device_history_record.dart';

class DeviceHistoryService {
  static const _recordsKey = 'constellation_device_history_records_v1';
  static const _eventsKey = 'constellation_device_history_events_v1';

  static const int maxEvents = 500;

  Future<List<DeviceHistoryRecord>> loadRecords() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_recordsKey);

    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map>()
        .map(
          (item) =>
              DeviceHistoryRecord.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> deleteAllDevices() async {
    await clearAllHistory();
  }

  Future<void> deleteDevice(String deviceId) async {
    await deleteDeviceHistory(deviceId);
  }

  Future<List<DeviceHistoryEvent>> loadEvents() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_eventsKey);

    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    return decoded
        .whereType<Map>()
        .map(
          (item) =>
              DeviceHistoryEvent.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> saveRecords(List<DeviceHistoryRecord> records) async {
    final preferences = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      records.map((record) => record.toJson()).toList(),
    );

    await preferences.setString(_recordsKey, encoded);
  }

  Future<void> saveEvents(List<DeviceHistoryEvent> events) async {
    final preferences = await SharedPreferences.getInstance();

    // Keep only the most recent events.
    final limitedEvents = events.length > maxEvents
        ? events.sublist(events.length - maxEvents)
        : events;

    final encoded = jsonEncode(
      limitedEvents.map((event) => event.toJson()).toList(),
    );

    await preferences.setString(_eventsKey, encoded);
  }

  Future<void> deleteDeviceHistory(String deviceId) async {
    final records = await loadRecords();
    final events = await loadEvents();

    await saveRecords(
      records.where((record) => record.id != deviceId).toList(),
    );

    await saveEvents(
      events.where((event) => event.deviceId != deviceId).toList(),
    );
  }

  Future<void> deleteEvent(String eventId) async {
    final events = await loadEvents();

    await saveEvents(events.where((event) => event.id != eventId).toList());
  }

  Future<void> deleteEvents(Set<String> eventIds) async {
    final events = await loadEvents();

    events.removeWhere((event) => eventIds.contains(event.id));

    await saveEvents(events);
  }

  Future<void> clearDeviceRecords() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_recordsKey);
  }

  Future<void> clearAllHistory() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_recordsKey);
    await preferences.remove(_eventsKey);
  }
}
