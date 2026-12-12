import 'dart:async';

import 'package:http/http.dart' as http;

class LatencyMeasurement {
  final int? latencyMs;
  final int successfulProbes;
  final int failedProbes;

  const LatencyMeasurement({
    required this.latencyMs,
    required this.successfulProbes,
    required this.failedProbes,
  });
}

class LatencyService {
  static const String _endpoint =
      'https://connectivitycheck.gstatic.com/generate_204';

  static const int _probeCount = 5;
  static const Duration _timeout = Duration(seconds: 5);
  static const Duration _probeDelay = Duration(milliseconds: 200);

  final http.Client _client = http.Client();

  Future<LatencyMeasurement> measureLatency() async {
    final measurements = <int>[];
    var failedProbes = 0;

    for (var i = 0; i < _probeCount; i++) {
      final latency = await _measureSingleProbe();

      if (latency != null) {
        measurements.add(latency);
      } else {
        failedProbes++;
      }

      if (i < _probeCount - 1) {
        await Future.delayed(_probeDelay);
      }
    }

    measurements.sort();

    int? median;

    if (measurements.isNotEmpty) {
      final middle = measurements.length ~/ 2;

      median = measurements.length.isOdd
          ? measurements[middle]
          : ((measurements[middle - 1] + measurements[middle]) / 2).round();
    }

    return LatencyMeasurement(
      latencyMs: median,
      successfulProbes: measurements.length,
      failedProbes: failedProbes,
    );
  }

  Future<int?> _measureSingleProbe() async {
    final stopwatch = Stopwatch()..start();

    try {
      final response = await _client
          .get(Uri.parse(_endpoint))
          .timeout(_timeout);

      stopwatch.stop();

      if (response.statusCode == 204) {
        return stopwatch.elapsedMilliseconds;
      }

      return null;
    } catch (_) {
      stopwatch.stop();
      return null;
    }
  }

  void dispose() {
    _client.close();
  }
}
