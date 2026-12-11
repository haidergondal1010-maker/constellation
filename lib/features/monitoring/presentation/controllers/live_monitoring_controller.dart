import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../network/data/services/traffic_stats_service.dart';

class TrafficSample {
  final DateTime timestamp;
  final double downloadMbps;
  final double uploadMbps;

  const TrafficSample({
    required this.timestamp,
    required this.downloadMbps,
    required this.uploadMbps,
  });
}

class LiveMonitoringController extends ChangeNotifier {
  final TrafficStatsService _trafficService;

  LiveMonitoringController({TrafficStatsService? trafficService})
    : _trafficService = trafficService ?? TrafficStatsService();

  static const Duration samplingInterval = Duration(seconds: 1);
  static const int maxSamples = 60;

  Timer? _timer;
  DateTime? _lastSampleTime;
  TrafficStatsSnapshot? _previousSnapshot;
  DateTime? _startedAt;

  bool isMonitoring = false;
  bool isLoading = false;
  String? error;

  double downloadMbps = 0;
  double uploadMbps = 0;

  int totalDownloadedBytes = 0;
  int totalUploadedBytes = 0;

  Duration elapsed = Duration.zero;

  final List<TrafficSample> samples = [];

  Future<void> start() async {
    if (isMonitoring || isLoading) return;

    isLoading = true;
    error = null;

    try {
      final snapshot = await _trafficService.getSnapshot();

      _previousSnapshot = snapshot;
      _lastSampleTime = DateTime.now();
      _startedAt = DateTime.now();

      downloadMbps = 0;
      uploadMbps = 0;
      totalDownloadedBytes = 0;
      totalUploadedBytes = 0;
      elapsed = Duration.zero;
      samples.clear();

      isMonitoring = true;

      _timer = Timer.periodic(samplingInterval, (_) => _collectSample());
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _collectSample() async {
    if (!isMonitoring) return;

    try {
      final currentSnapshot = await _trafficService.getSnapshot();
      final currentTime = DateTime.now();

      final previous = _previousSnapshot;
      final previousTime = _lastSampleTime;

      if (previous == null || previousTime == null) return;

      final elapsedSeconds =
          currentTime.difference(previousTime).inMicroseconds / 1000000;

      if (elapsedSeconds <= 0) return;

      final receivedDelta =
          currentSnapshot.receivedBytes - previous.receivedBytes;

      final transmittedDelta =
          currentSnapshot.transmittedBytes - previous.transmittedBytes;

      if (receivedDelta < 0 || transmittedDelta < 0) {
        _previousSnapshot = currentSnapshot;
        _lastSampleTime = currentTime;
        return;
      }

      totalDownloadedBytes += receivedDelta;
      totalUploadedBytes += transmittedDelta;

      downloadMbps = receivedDelta * 8 / elapsedSeconds / 1000000;
      uploadMbps = transmittedDelta * 8 / elapsedSeconds / 1000000;

      elapsed = currentTime.difference(_startedAt!);

      samples.add(
        TrafficSample(
          timestamp: currentTime,
          downloadMbps: downloadMbps,
          uploadMbps: uploadMbps,
        ),
      );

      if (samples.length > maxSamples) {
        samples.removeAt(0);
      }

      _previousSnapshot = currentSnapshot;
      _lastSampleTime = currentTime;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      stop();
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    isMonitoring = false;
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
