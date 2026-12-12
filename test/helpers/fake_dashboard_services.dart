import 'package:constellation/features/network/data/services/network_info_service.dart';
import 'package:constellation/features/network/data/services/connectivity_service.dart';
import 'package:constellation/features/network/data/services/internet_service.dart';
import 'package:constellation/features/monitoring/data/services/latency_service.dart';

class FakeNetworkInfoService extends NetworkInfoService {
  @override
  Future<String?> getWifiName() async => 'Test Wi-Fi';

  @override
  Future<String?> getWifiIP() async => '192.168.1.10';

  @override
  Future<String?> getWifiGatewayIP() async => '192.168.1.1';
}

class FakeConnectivityService extends ConnectivityService {
  @override
  Future<bool> isConnectedToNetwork() async => true;
}

class FakeInternetService extends InternetService {
  @override
  Future<bool> isInternetAvailable() async => true;
}

class FakeLatencyService extends LatencyService {
  @override
  Future<LatencyMeasurement> measureLatency() async {
    return const LatencyMeasurement(
      latencyMs: 25,
      successfulProbes: 5,
      failedProbes: 0,
    );
  }
}
