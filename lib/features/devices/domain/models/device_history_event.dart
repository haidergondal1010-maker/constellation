enum DeviceHistoryEventType {
  newDevice,
  ipChanged,
  returned,
  notDetected,
}

class DeviceHistoryEvent {
  final String id;
  final String deviceId;
  final DeviceHistoryEventType type;
  final DateTime timestamp;
  final String ipAddress;
  final String? previousIpAddress;
  final String? hostname;

  const DeviceHistoryEvent({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.timestamp,
    required this.ipAddress,
    this.previousIpAddress,
    this.hostname,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'type': type.name,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'ipAddress': ipAddress,
      'previousIpAddress': previousIpAddress,
      'hostname': hostname,
    };
  }

  factory DeviceHistoryEvent.fromJson(Map<String, dynamic> json) {
    return DeviceHistoryEvent(
      id: json['id'] as String,
      deviceId: json['deviceId'] as String,
      type: DeviceHistoryEventType.values.firstWhere(
        (eventType) => eventType.name == json['type'],
        orElse: () => DeviceHistoryEventType.newDevice,
      ),
      timestamp: DateTime.parse(json['timestamp'] as String),
      ipAddress: json['ipAddress'] as String,
      previousIpAddress: json['previousIpAddress'] as String?,
      hostname: json['hostname'] as String?,
    );
  }
}