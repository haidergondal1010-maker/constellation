import '../../domain/models/device_type.dart';

class DeviceTypeRecognitionService {
  DeviceTypeResult recognize({
    required String ipAddress,
    String? gatewayIp,
    String? hostname,
    String? macAddress,
  }) {
    final manufacturer = recognizeManufacturer(macAddress);

    // Gateway IP is the strongest available network-based evidence.
    if (gatewayIp != null &&
        gatewayIp.trim().isNotEmpty &&
        ipAddress.trim() == gatewayIp.trim()) {
      return DeviceTypeResult(
        type: DeviceType.router,
        confidence: RecognitionConfidence.high,
        manufacturer: manufacturer,
        hostname: hostname,
        reason: 'Device IP matches the network gateway IP.',
      );
    }

    final hostnameResult = recognizeByHostname(hostname);

    return DeviceTypeResult(
      type: hostnameResult.type,
      confidence: hostnameResult.confidence,
      manufacturer: manufacturer,
      hostname: hostname,
      reason: hostnameResult.reason,
    );
  }

  String? recognizeManufacturer(String? macAddress) {
    if (macAddress == null || macAddress.trim().isEmpty) {
      return null;
    }

    final normalized = macAddress.toUpperCase().replaceAll('-', ':').trim();

    final parts = normalized.split(':');

    if (parts.length != 6 ||
        parts.any((part) => !RegExp(r'^[0-9A-F]{2}$').hasMatch(part))) {
      return null;
    }

    final oui = parts.take(3).join(':');

    const manufacturers = <String, String>{
      // Common examples; this is not a complete OUI database.
      '00:1A:2B': 'Example Networks',
      '3C:5A:B4': 'Google',
      'F4:F5:D8': 'Apple',
    };

    return manufacturers[oui];
  }

  DeviceTypeResult recognizeByHostname(String? hostname) {
    if (hostname == null || hostname.trim().isEmpty) {
      return const DeviceTypeResult(
        type: DeviceType.unknown,
        confidence: RecognitionConfidence.none,
        reason: 'No hostname information available.',
      );
    }

    final normalized = hostname.toLowerCase().trim();

    if (_containsAny(normalized, [
      'printer',
      'laserjet',
      'deskjet',
      'officejet',
      'epson',
      'canon',
      'brother',
    ])) {
      return DeviceTypeResult(
        type: DeviceType.printer,
        confidence: RecognitionConfidence.high,
        hostname: hostname,
        reason: 'Hostname contains a printer-related identifier.',
      );
    }

    if (_containsAny(normalized, [
      'smart-tv',
      'smarttv',
      'android-tv',
      'androidtv',
      'samsungtv',
      'lgwebos',
      'roku',
      'firetv',
      'chromecast',
    ])) {
      return DeviceTypeResult(
        type: DeviceType.smartTv,
        confidence: RecognitionConfidence.high,
        hostname: hostname,
        reason: 'Hostname contains a smart TV or streaming-device identifier.',
      );
    }

    if (_containsAny(normalized, [
      'router',
      'gateway',
      'access-point',
      'accesspoint',
      'mesh',
    ])) {
      return DeviceTypeResult(
        type: DeviceType.router,
        confidence: RecognitionConfidence.high,
        hostname: hostname,
        reason: 'Hostname contains a network-device identifier.',
      );
    }

    if (RegExp(r'^v\d{4}$').hasMatch(normalized) ||
        _containsAny(normalized, [
          'iphone',
          'ios-device',
          'pixel',
          'android',
          'galaxy-phone',
          'android-phone',
          'smartphone',
          'redmi',
          'xiaomi',
          'oppo',
          'vivo',
          'realme',
          'oneplus',
        ])) {
      return DeviceTypeResult(
        type: DeviceType.smartphone,
        confidence: RecognitionConfidence.high,
        hostname: hostname,
        reason: 'Hostname contains a smartphone identifier.',
      );
    }

    if (_containsAny(normalized, [
      'macbook',
      'laptop',
      'desktop',
      'windows-pc',
      'imac',
      'ubuntu',
      'thinkpad',
    ])) {
      return DeviceTypeResult(
        type: DeviceType.computer,
        confidence: RecognitionConfidence.high,
        hostname: hostname,
        reason: 'Hostname contains a computer identifier.',
      );
    }

    return DeviceTypeResult(
      type: DeviceType.unknown,
      confidence: RecognitionConfidence.none,
      hostname: hostname,
      reason:
          'Hostname does not provide enough evidence to identify the device.',
    );
  }

  bool _containsAny(String value, List<String> keywords) {
    return keywords.any(value.contains);
  }
}
