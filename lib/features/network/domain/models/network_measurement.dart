enum MeasurementType { latency, downloadSpeed, uploadSpeed }

class NetworkMeasurement {
  final MeasurementType type;
  final double value;
  final String unit;
  final DateTime recordedAt;

  const NetworkMeasurement({
    required this.type,
    required this.value,
    required this.unit,
    required this.recordedAt,
  });
}
