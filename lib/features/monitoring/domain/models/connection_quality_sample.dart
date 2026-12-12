class ConnectionQualitySample {
  final DateTime timestamp;
  final int? latencyMs;
  final int successfulProbes;
  final int failedProbes;

  const ConnectionQualitySample({
    required this.timestamp,
    required this.latencyMs,
    required this.successfulProbes,
    required this.failedProbes,
  });

  bool get succeeded => latencyMs != null;
}
