
import 'device_type.dart';

class DeviceHistoryRecord {
  final String id;
  final String ipAddress;
  final String? macAddress;
  final String? hostname;
  final DeviceType deviceType;
  final DateTime firstSeenAt;
  final DateTime lastSeenAt;
  final int timesSeen;
  final bool isPresent;
  final List<String> previousIpAddresses;

  const DeviceHistoryRecord({
    required this.id,
    required this.ipAddress,
    this.macAddress,
    this.hostname,
    required this.deviceType,
    required this.firstSeenAt,
    required this.lastSeenAt,
    required this.timesSeen,
    required this.isPresent,
    this.previousIpAddresses = const [],
  });

  DeviceHistoryRecord copyWith({
    String? ipAddress,
    String? macAddress,
    String? hostname,
    DeviceType? deviceType,
    DateTime? firstSeenAt,
    DateTime? lastSeenAt,
    int? timesSeen,
    bool? isPresent,
    List<String>? previousIpAddresses,
  }) {
    return DeviceHistoryRecord(
      id: id,
      ipAddress: ipAddress ?? this.ipAddress,
      macAddress: macAddress ?? this.macAddress,
      hostname: hostname ?? this.hostname,
      deviceType: deviceType ?? this.deviceType,
      firstSeenAt: firstSeenAt ?? this.firstSeenAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      timesSeen: timesSeen ?? this.timesSeen,
      isPresent: isPresent ?? this.isPresent,
      previousIpAddresses:
          previousIpAddresses ?? this.previousIpAddresses,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ipAddress': ipAddress,
      'macAddress': macAddress,
      'hostname': hostname,
      'deviceType': deviceType.name,
      'firstSeenAt': firstSeenAt.toUtc().toIso8601String(),
      'lastSeenAt': lastSeenAt.toUtc().toIso8601String(),
      'timesSeen': timesSeen,
      'isPresent': isPresent,
      'previousIpAddresses': previousIpAddresses,
    };
  }

  factory DeviceHistoryRecord.fromJson(Map<String, dynamic> json) {
    return DeviceHistoryRecord(
      id: json['id'] as String,
      ipAddress: json['ipAddress'] as String,
      macAddress: json['macAddress'] as String?,
      hostname: json['hostname'] as String?,
      deviceType: DeviceType.values.firstWhere(
        (type) => type.name == json['deviceType'],
        orElse: () => DeviceType.unknown,
      ),
      firstSeenAt: DateTime.parse(json['firstSeenAt'] as String),
      lastSeenAt: DateTime.parse(json['lastSeenAt'] as String),
      timesSeen: json['timesSeen'] as int? ?? 1,
      isPresent: json['isPresent'] as bool? ?? false,
      previousIpAddresses:
          (json['previousIpAddresses'] as List<dynamic>?)
              ?.cast<String>() ??
          const [],
    );
  }
}
