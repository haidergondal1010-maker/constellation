class ConnectionQualitySample {
  final DateTime timestamp;
  final int? latencyMs;

  const ConnectionQualitySample({
    required this.timestamp,
    required this.latencyMs,
  });

  bool get succeeded => latencyMs != null;
}
