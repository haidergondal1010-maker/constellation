
import 'package:flutter_test/flutter_test.dart';

import 'package:constellation/features/network/domain/models/network_status.dart';
import 'package:constellation/features/network/domain/models/network_device.dart';
import 'package:constellation/features/network/domain/models/network_measurement.dart';
import 'package:constellation/features/devices/data/services/device_discovery_service.dart';

void main() {
  group('NetworkStatus', () {
    test('starts with unknown values when no check has occurred', () {
      const status = NetworkStatus();

      expect(status.isConnected, isNull);
      expect(status.hasInternet, isNull);
      expect(status.localIpAddress, isNull);
      expect(status.checkedAt, isNull);
    });
  });

  group('NetworkDevice', () {
    final discoveredAt = DateTime(2026, 10, 11);

    test('uses the label as the display name when available', () {
      final device = NetworkDevice(
        id: 'device-1',
        ipAddress: '192.168.1.10',
        hostname: 'laptop',
        label: 'My Laptop',
        discoveredAt: discoveredAt,
      );

      expect(device.displayName, 'My Laptop');
    });

    test('falls back to hostname when there is no label', () {
      final device = NetworkDevice(
        id: 'device-2',
        ipAddress: '192.168.1.11',
        hostname: 'phone',
        discoveredAt: discoveredAt,
      );

      expect(device.displayName, 'phone');
    });

    test('falls back to IP address when name and label are missing', () {
      final device = NetworkDevice(
        id: 'device-3',
        ipAddress: '192.168.1.12',
        discoveredAt: discoveredAt,
      );

      expect(device.displayName, '192.168.1.12');
    });
  });

  group('NetworkMeasurement', () {
    test('stores measurement value, type, unit and timestamp', () {
      final recordedAt = DateTime(2026, 10, 11);

      final measurement = NetworkMeasurement(
        type: MeasurementType.latency,
        value: 24.5,
        unit: 'ms',
        recordedAt: recordedAt,
      );

      expect(measurement.type, MeasurementType.latency);
      expect(measurement.value, 24.5);
      expect(measurement.unit, 'ms');
      expect(measurement.recordedAt, recordedAt);
    });
  });

  group('DeviceDiscoveryService IP parsing', () {
    test('derives a subnet prefix from a valid IPv4 address', () {
      expect(
        DeviceDiscoveryService.subnetPrefixForIpv4('192.168.1.25'),
        '192.168.1',
      );
    });

    test('rejects invalid and non-IPv4 addresses', () {
      expect(DeviceDiscoveryService.subnetPrefixForIpv4(null), isNull);
      expect(
        DeviceDiscoveryService.subnetPrefixForIpv4('192.168.1.999'),
        isNull,
      );
      expect(
        DeviceDiscoveryService.subnetPrefixForIpv4('fe80::1234'),
        isNull,
      );
    });
  });

}
