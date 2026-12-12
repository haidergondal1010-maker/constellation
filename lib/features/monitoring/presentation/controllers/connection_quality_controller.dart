import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/services/latency_service.dart';
import '../../domain/models/connection_quality_sample.dart';

enum ConnectionStatus { stable, unstable, poor, unavailable }

class ConnectionQualityController extends ChangeNotifier {
  final LatencyService _latencyService;

  ConnectionQualityController({LatencyService? latencyService})
    : _latencyService = latencyService ?? LatencyService();

  static const Duration samplingInterval = Duration(seconds: 3);
  static const int maxSamples = 60;

  Timer? _timer;
  bool _isMeasuring = false;
  bool _isLoading = false;
  bool _disposed = false;

  int? latencyMs;
  double jitterMs = 0;
  double failureRate = 0;

  String? error;

  final List<ConnectionQualitySample> samples = [];

  bool get isMeasuring => _isMeasuring;
  bool get isLoading => _isLoading;

  int get successfulProbes =>
      samples.where((sample) => sample.succeeded).length;

  int get failedProbes => samples.where((sample) => !sample.succeeded).length;

  ConnectionStatus get status {
    if (samples.isEmpty || successfulProbes == 0) {
      return ConnectionStatus.unavailable;
    }

    if (failureRate >= 20 || latencyMs! >= 300 || jitterMs >= 80) {
      return ConnectionStatus.poor;
    }

    if (failureRate >= 5 || latencyMs! >= 150 || jitterMs >= 30) {
      return ConnectionStatus.unstable;
    }

    return ConnectionStatus.stable;
  }

  Future<void> start() async {
    if (_isMeasuring || _isLoading) return;

    _isLoading = true;
    error = null;
    notifyListeners();

    samples.clear();
    latencyMs = null;
    jitterMs = 0;
    failureRate = 0;

    _isMeasuring = true;
    _isLoading = false;
    notifyListeners();

    await _collectSample();

    if (!_isMeasuring || _disposed) return;

    _timer = Timer.periodic(samplingInterval, (_) => _collectSample());
  }

  Future<void> _collectSample() async {
    if (!_isMeasuring || _disposed) return;

    try {
      final result = await _latencyService.measureLatency();

      if (!_isMeasuring || _disposed) return;

      samples.add(
        ConnectionQualitySample(timestamp: DateTime.now(), latencyMs: result),
      );

      if (samples.length > maxSamples) {
        samples.removeAt(0);
      }

      _updateMetrics();
      error = null;
      notifyListeners();
    } catch (e) {
      if (!_isMeasuring || _disposed) return;

      error = e.toString();
      notifyListeners();
    }
  }

  void _updateMetrics() {
    final successful = samples
        .where((sample) => sample.succeeded)
        .map((sample) => sample.latencyMs!)
        .toList();

    latencyMs = successful.isEmpty ? null : successful.last;

    final failed = samples.length - successful.length;

    failureRate = samples.isEmpty ? 0 : failed / samples.length * 100;

    if (successful.length < 2) {
      jitterMs = 0;
      return;
    }

    var totalDifference = 0;

    for (var i = 1; i < successful.length; i++) {
      totalDifference += (successful[i] - successful[i - 1]).abs();
    }

    jitterMs = totalDifference / (successful.length - 1);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _isMeasuring = false;

    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
