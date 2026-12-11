import 'package:flutter/services.dart';

class TrafficStatsSnapshot {
  final int receivedBytes;
  final int transmittedBytes;

  const TrafficStatsSnapshot({
    required this.receivedBytes,
    required this.transmittedBytes,
  });
}

class TrafficStatsService {
  static const MethodChannel _channel = MethodChannel(
    'constellation/traffic_stats',
  );

  Future<TrafficStatsSnapshot> getSnapshot() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'getTotalBytes',
    );

    if (result == null) {
      throw Exception('Unable to retrieve network traffic statistics.');
    }

    final receivedBytes = result['rxBytes'] as int?;
    final transmittedBytes = result['txBytes'] as int?;

    if (receivedBytes == null ||
        transmittedBytes == null ||
        receivedBytes < 0 ||
        transmittedBytes < 0) {
      throw UnsupportedError(
        'Traffic statistics are unavailable on this device.',
      );
    }

    return TrafficStatsSnapshot(
      receivedBytes: receivedBytes,
      transmittedBytes: transmittedBytes,
    );
  }
}
