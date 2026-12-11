enum DeviceType {
  smartphone,
  computer,
  router,
  printer,
  smartTv,
  other,
  unknown,
}

enum RecognitionConfidence { high, medium, low, none }

class DeviceTypeResult {
  final DeviceType type;
  final RecognitionConfidence confidence;
  final String? manufacturer;
  final String? hostname;
  final String reason;

  const DeviceTypeResult({
    required this.type,
    required this.confidence,
    this.manufacturer,
    this.hostname,
    required this.reason,
  });

  String get displayName {
    switch (type) {
      case DeviceType.smartphone:
        return 'Smartphone';
      case DeviceType.computer:
        return 'Computer';
      case DeviceType.router:
        return 'Router';
      case DeviceType.printer:
        return 'Printer';
      case DeviceType.smartTv:
        return 'Smart TV';
      case DeviceType.other:
        return 'Other';
      case DeviceType.unknown:
        return 'Unknown';
    }
  }
}
