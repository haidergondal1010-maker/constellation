import 'package:flutter_test/flutter_test.dart';
import 'package:constellation/features/devices/data/services/device_type_recognition_service.dart';
import 'package:constellation/features/devices/domain/models/device_type.dart';

void main() {
  late DeviceTypeRecognitionService recognitionService;

  setUp(() {
    recognitionService = DeviceTypeRecognitionService();
  });

  group('DeviceTypeRecognitionService', () {
    test('recognizes the gateway IP as a router', () {
      final result = recognitionService.recognize(
        ipAddress: '192.168.1.1',
        gatewayIp: '192.168.1.1',
      );

      expect(result.type, DeviceType.router);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('recognizes Android devices from hostname', () {
      for (final hostname in [
        'android-device',
        'Redmi-Note',
        'Xiaomi-Phone',
        'OPPO-A78',
        'Vivo-V29',
        'Realme-11',
        'OnePlus-12',
      ]) {
        final result = recognitionService.recognizeByHostname(hostname);

        expect(
          result.type,
          DeviceType.smartphone,
          reason: 'Failed to recognize $hostname',
        );
      }
    });

    test('recognizes iPhones from hostname', () {
      final result = recognitionService.recognizeByHostname('iPhone');

      expect(result.type, DeviceType.smartphone);
      expect(result.confidence, RecognitionConfidence.high);
    });
    test('normalizes MAC address before manufacturer lookup', () {
      final result = recognitionService.recognizeManufacturer(
        '00-1A-2B-12-34-56',
      );

      expect(result, 'Example Networks');
    });

    test('returns null for an unknown manufacturer', () {
      final result = recognitionService.recognizeManufacturer(
        'AA:BB:CC:12:34:56',
      );

      expect(result, isNull);
    });

    test('returns null for an invalid MAC address', () {
      final result = recognitionService.recognizeManufacturer('invalid-mac');

      expect(result, isNull);
    });

    test('returns null when MAC address is unavailable', () {
      final result = recognitionService.recognizeManufacturer(null);

      expect(result, isNull);
    });
    test('uses hostname recognition when IP is not the gateway', () {
      final result = recognitionService.recognize(
        ipAddress: '192.168.1.20',
        gatewayIp: '192.168.1.1',
        hostname: 'HP-LaserJet',
      );

      expect(result.type, DeviceType.printer);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test(
      'returns unknown when neither gateway nor hostname identifies device',
      () {
        final result = recognitionService.recognize(
          ipAddress: '192.168.1.20',
          gatewayIp: '192.168.1.1',
        );

        expect(result.type, DeviceType.unknown);
        expect(result.confidence, RecognitionConfidence.none);
      },
    );
    test('recognizes a printer from its hostname', () {
      final result = recognitionService.recognizeByHostname('HP-LaserJet');

      expect(result.type, DeviceType.printer);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('recognizes a smart TV from its hostname', () {
      final result = recognitionService.recognizeByHostname('SamsungTV');

      expect(result.type, DeviceType.smartTv);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('recognizes a router from its hostname', () {
      final result = recognitionService.recognizeByHostname('home-router');

      expect(result.type, DeviceType.router);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('recognizes a smartphone from its hostname', () {
      final result = recognitionService.recognizeByHostname('Pixel-Phone');

      expect(result.type, DeviceType.smartphone);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('recognizes a computer from its hostname', () {
      final result = recognitionService.recognizeByHostname('ThinkPad-Laptop');

      expect(result.type, DeviceType.computer);
      expect(result.confidence, RecognitionConfidence.high);
    });

    test('returns unknown when hostname is not informative', () {
      final result = recognitionService.recognizeByHostname('device-123');

      expect(result.type, DeviceType.unknown);
      expect(result.confidence, RecognitionConfidence.none);
    });

    test('returns unknown when hostname is null', () {
      final result = recognitionService.recognizeByHostname(null);

      expect(result.type, DeviceType.unknown);
      expect(result.confidence, RecognitionConfidence.none);
    });
  });
}
