class NetworkDevice {
  final String id;
  final String ipAddress;
  final String? macAddress;
  final String? hostname;
  final String? label;
  final DateTime discoveredAt;

  const NetworkDevice({
    required this.id,
    required this.ipAddress,
    this.macAddress,
    this.hostname,
    this.label,
    required this.discoveredAt,
  });

  String get displayName {
    if (label != null && label!.trim().isNotEmpty) {
      return label!;
    }

    if (hostname != null && hostname!.trim().isNotEmpty) {
      return hostname!;
    }

    return ipAddress;
  }
}
