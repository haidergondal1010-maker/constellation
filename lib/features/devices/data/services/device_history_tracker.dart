
import 'package:flutter/foundation.dart';

import '../../domain/models/device_history_event.dart';
import '../../domain/models/device_history_record.dart';
import '../../domain/models/device_type.dart';
import '../../../network/domain/models/network_device.dart';
import 'device_history_service.dart';

class DeviceHistoryTracker {
  final DeviceHistoryService _historyService;

  DeviceHistoryTracker(this._historyService);

  Future<void> processScan({
    required List<NetworkDevice> devices,
    required bool scanCompleted,
  }) async {
    // Never update history using incomplete or failed scans.
    if (!scanCompleted) return;

    final records = await _historyService.loadRecords();
    final events = await _historyService.loadEvents();

    final now = DateTime.now().toUtc();

    final recordsById = <String, DeviceHistoryRecord>{
      for (final record in records) record.id: record,
    };

    final currentDevices = <String, NetworkDevice>{};

    // Deduplicate devices using MAC when available, otherwise IP.
    for (final device in devices) {
      final identifier = _getIdentifier(device);
      currentDevices[identifier] = device;
    }

    for (final entry in currentDevices.entries) {
      final identifier = entry.key;
      final device = entry.value;
      final existing = recordsById[identifier];

      if (existing == null) {
        final record = DeviceHistoryRecord(
          id: identifier,
          ipAddress: device.ipAddress,
          macAddress: device.macAddress,
          hostname: device.hostname,
          deviceType: DeviceType.unknown,
          firstSeenAt: now,
          lastSeenAt: now,
          timesSeen: 1,
          isPresent: true,
        );

        recordsById[identifier] = record;

        events.add(
          DeviceHistoryEvent(
            id: '${identifier}_new_${now.microsecondsSinceEpoch}',
            deviceId: identifier,
            type: DeviceHistoryEventType.newDevice,
            timestamp: now,
            ipAddress: device.ipAddress,
            hostname: device.hostname,
          ),
        );

        continue;
      }

      final previousIp = existing.ipAddress;
      final ipChanged = previousIp != device.ipAddress;
      final returned = !existing.isPresent;

      final previousIps = [...existing.previousIpAddresses];

      if (ipChanged && !previousIps.contains(previousIp)) {
        previousIps.add(previousIp);
      }

      recordsById[identifier] = existing.copyWith(
        ipAddress: device.ipAddress,
        macAddress: device.macAddress ?? existing.macAddress,
        hostname: device.hostname ?? existing.hostname,
        lastSeenAt: now,
        timesSeen: existing.timesSeen + 1,
        isPresent: true,
        previousIpAddresses: previousIps,
      );

      if (ipChanged) {
        events.add(
          DeviceHistoryEvent(
            id: '${identifier}_ip_${now.microsecondsSinceEpoch}',
            deviceId: identifier,
            type: DeviceHistoryEventType.ipChanged,
            timestamp: now,
            ipAddress: device.ipAddress,
            previousIpAddress: previousIp,
            hostname: device.hostname,
          ),
        );
      }

      if (returned) {
        events.add(
          DeviceHistoryEvent(
            id: '${identifier}_returned_${now.microsecondsSinceEpoch}',
            deviceId: identifier,
            type: DeviceHistoryEventType.returned,
            timestamp: now,
            ipAddress: device.ipAddress,
            hostname: device.hostname,
          ),
        );
      }
    }

    // Mark previously known devices that were not found in this scan.
    for (final entry in recordsById.entries.toList()) {
      final identifier = entry.key;
      final record = entry.value;

      if (currentDevices.containsKey(identifier) || !record.isPresent) {
        continue;
      }

      recordsById[identifier] = record.copyWith(isPresent: false);

      events.add(
        DeviceHistoryEvent(
          id: '${identifier}_missing_${now.microsecondsSinceEpoch}',
          deviceId: identifier,
          type: DeviceHistoryEventType.notDetected,
          timestamp: now,
          ipAddress: record.ipAddress,
          hostname: record.hostname,
        ),
      );
    }

    await _historyService.saveRecords(recordsById.values.toList());
    await _historyService.saveEvents(events);

    debugPrint(
      'Device history updated: '
      '${recordsById.length} devices, ${events.length} events.',
    );
  }

  String _getIdentifier(NetworkDevice device) {
    final mac = device.macAddress?.trim().toUpperCase();

    if (mac != null && mac.isNotEmpty) {
      return mac;
    }

    return device.ipAddress;
  }
}
