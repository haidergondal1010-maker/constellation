import '../../../network/data/services/network_info_service.dart';
import '../../../network/domain/models/network_device.dart';
import '../../domain/models/device_type.dart';
import 'device_discovery_service.dart';
import 'device_history_tracker.dart';
import 'device_preferences_service.dart';
import 'device_history_service.dart';
import 'device_scan_snapshot_service.dart';

class DeviceScanResult {
  final List<String> devices;
  final Map<String, String> macAddresses;
  final Map<String, String> hostnames;
  final Map<String, DeviceTypeResult> deviceTypes;
  final Map<String, DevicePreference> preferences;
  final String? gatewayIp;
  final String? localIp;

  const DeviceScanResult({
    required this.devices,
    required this.macAddresses,
    required this.hostnames,
    required this.deviceTypes,
    required this.preferences,
    required this.gatewayIp,
    required this.localIp,
  });
}

class DeviceScanService {
  final DeviceDiscoveryService _discoveryService;
  final NetworkInfoService _networkInfoService;
  final DeviceHistoryTracker _historyTracker;
  final DevicePreferencesService _preferencesService;
  final DeviceScanSnapshotService _snapshotService;

  DeviceScanService({
    DeviceDiscoveryService? discoveryService,
    NetworkInfoService? networkInfoService,
    DeviceHistoryTracker? historyTracker,
    DevicePreferencesService? preferencesService,
    DeviceScanSnapshotService? snapshotService,
  }) : _discoveryService = discoveryService ?? DeviceDiscoveryService(),
       _networkInfoService = networkInfoService ?? NetworkInfoService(),
       _historyTracker =
           historyTracker ?? DeviceHistoryTracker(DeviceHistoryService()),
       _snapshotService = snapshotService ?? DeviceScanSnapshotService(),
       _preferencesService = preferencesService ?? DevicePreferencesService();

  Future<DeviceScanResult> scan({
    int concurrency = 32,
    void Function(int completed, int total)? onProgress,
    void Function(String ip)? onDevice,
  }) async {
    final gatewayIp = await _networkInfoService.getWifiGatewayIP();
    final localIp = await _networkInfoService.getWifiIP();

    final devices = await _discoveryService.discoverDevices(
      concurrency: concurrency,
      onProgress: onProgress,
      onDevice: onDevice,
    );

    final macAddresses = await _discoveryService.getDiscoveredMacAddresses();

    final hostnames = await _discoveryService.getDiscoveredHostnames(devices);
    final previous = await _snapshotService.load();
    if (previous != null) {
      for (final old in previous.hostnames.entries) {
        final mac = previous.macAddresses[old.key];
        for (final ip in devices) {
          if (mac != null && macAddresses[ip] == mac) {
            hostnames.putIfAbsent(ip, () => old.value);
          }
        }
      }
    }
    final deviceTypes = await _discoveryService.recognizeDiscoveredDevices(
      devices,
      hostnames: hostnames,
      macAddresses: macAddresses,
    );

    final historyDevices = devices.map((ip) {
      return NetworkDevice(
        id: macAddresses[ip]?.toUpperCase() ?? ip,
        ipAddress: ip,
        macAddress: macAddresses[ip],
        hostname: hostnames[ip],
        discoveredAt: DateTime.now(),
      );
    }).toList();

    await _historyTracker.processScan(
      devices: historyDevices,
      deviceTypes: {
        for (final entry in deviceTypes.entries) entry.key: entry.value.type,
      },
      scanCompleted: true,
    );

    final preferences = await _preferencesService.migrateToMacAddresses(
      macAddresses,
    );

    final result = DeviceScanResult(
      devices: devices,
      macAddresses: macAddresses,
      hostnames: hostnames,
      deviceTypes: deviceTypes,
      preferences: preferences,
      gatewayIp: gatewayIp,
      localIp: localIp,
    );

    await _snapshotService.save(result);

    return result;
  }
}
