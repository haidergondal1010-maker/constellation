import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../network/data/services/traffic_stats_service.dart';
import '../../data/services/background_traffic_monitoring_service.dart';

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
  final BackgroundTrafficMonitoringService _backgroundService;
  final bool backgroundMonitoringEnabled;

  LiveMonitoringController({
    TrafficStatsService? trafficService,
    BackgroundTrafficMonitoringService? backgroundService,
    this.backgroundMonitoringEnabled = false,
  }) : _trafficService = trafficService ?? TrafficStatsService(),
       _backgroundService =
           backgroundService ?? BackgroundTrafficMonitoringService();

  static const Duration samplingInterval = Duration(seconds: 1);
  static const int maxSamples = 300;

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

  Future<void> initialize() async {
    if (isLoading) return;

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      if (backgroundMonitoringEnabled) {
        final running = await _backgroundService.isRunning();

        if (running) {
          await _attachToBackgroundSession();
        }
      }
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _attachToBackgroundSession() async {
    final snapshot = await _backgroundService.getSnapshot();

    if (!snapshot.isRunning) return;

    isMonitoring = true;
    totalDownloadedBytes = snapshot.downloadedBytes;
    totalUploadedBytes = snapshot.uploadedBytes;
    downloadMbps = snapshot.downloadMbps;
    uploadMbps = snapshot.uploadMbps;
    _startedAt = snapshot.startedAt;

    if (_startedAt != null) {
      elapsed = DateTime.now().difference(_startedAt!);
    }

    samples
      ..clear()
      ..addAll(
        snapshot.samples.map((sample) {
          return TrafficSample(
            timestamp: DateTime.fromMillisecondsSinceEpoch(
              (sample['timestamp'] as num).toInt(),
            ),
            downloadMbps: (sample['downloadMbps'] as num).toDouble(),
            uploadMbps: (sample['uploadMbps'] as num).toDouble(),
          );
        }),
      );

    _startPolling();
  }

  Future<void> start() async {
    if (isMonitoring || isLoading) return;

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      if (backgroundMonitoringEnabled) {
        final running = await _backgroundService.isRunning();

        if (!running) {
          await _backgroundService.start();
        }

        await _attachToBackgroundSession();
      } else {
        await _startForegroundSession();
      }
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _startForegroundSession() async {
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
    _startPolling();
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(samplingInterval, (_) => _collectSample());
  }

  Future<void> _collectSample() async {
    if (!isMonitoring) return;

    try {
      if (backgroundMonitoringEnabled) {
        await _collectBackgroundSample();
      } else {
        await _collectForegroundSample();
      }

      notifyListeners();
    } catch (e) {
      error = e.toString();
      _timer?.cancel();
      _timer = null;
      isMonitoring = false;
      notifyListeners();
    }
  }

  Future<void> _collectBackgroundSample() async {
    final snapshot = await _backgroundService.getSnapshot();

    if (!snapshot.isRunning) {
      _timer?.cancel();
      _timer = null;
      isMonitoring = false;
      downloadMbps = 0;
      uploadMbps = 0;
      return;
    }

    totalDownloadedBytes = snapshot.downloadedBytes;
    totalUploadedBytes = snapshot.uploadedBytes;
    downloadMbps = snapshot.downloadMbps;
    uploadMbps = snapshot.uploadMbps;

    if (snapshot.startedAt != null) {
      _startedAt = snapshot.startedAt;
      elapsed = DateTime.now().difference(_startedAt!);
    }

    samples
      ..clear()
      ..addAll(
        snapshot.samples.map((sample) {
          return TrafficSample(
            timestamp: DateTime.fromMillisecondsSinceEpoch(
              (sample['timestamp'] as num).toInt(),
            ),
            downloadMbps: (sample['downloadMbps'] as num).toDouble(),
            uploadMbps: (sample['uploadMbps'] as num).toDouble(),
          );
        }),
      );
  }

  Future<void> _collectForegroundSample() async {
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
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;

    if (backgroundMonitoringEnabled) {
      try {
        await _backgroundService.stop();
      } catch (e) {
        error = e.toString();
      }
    }

    isMonitoring = false;
    downloadMbps = 0;
    uploadMbps = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
