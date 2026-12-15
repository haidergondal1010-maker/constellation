import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class BackgroundTrafficSnapshot {
  final bool isRunning;
  final int downloadedBytes;
  final int uploadedBytes;
  final double downloadMbps;
  final double uploadMbps;
  final DateTime? startedAt;
  final List<Map<String, dynamic>> samples;

  const BackgroundTrafficSnapshot({
    required this.isRunning,
    required this.downloadedBytes,
    required this.uploadedBytes,
    required this.downloadMbps,
    required this.uploadMbps,
    required this.startedAt,
    required this.samples,
  });

  factory BackgroundTrafficSnapshot.fromMap(Map<dynamic, dynamic> map) {
    final rawSamples = map['samples'] as List? ?? [];

    return BackgroundTrafficSnapshot(
      isRunning: map['isRunning'] as bool? ?? false,
      downloadedBytes: (map['downloadedBytes'] as num?)?.toInt() ?? 0,
      uploadedBytes: (map['uploadedBytes'] as num?)?.toInt() ?? 0,
      downloadMbps: (map['downloadMbps'] as num?)?.toDouble() ?? 0,
      uploadMbps: (map['uploadMbps'] as num?)?.toDouble() ?? 0,
      startedAt:
          (map['startedAt'] as num?)?.toInt() == null ||
              (map['startedAt'] as num).toInt() == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              (map['startedAt'] as num).toInt(),
            ),
      samples: rawSamples
          .map((sample) => Map<String, dynamic>.from(sample as Map))
          .toList(),
    );
  }
}

class BackgroundTrafficMonitoringService {
  static const MethodChannel _channel = MethodChannel(
    'constellation/traffic_stats',
  );
  Future<void> showQuickActionsNotification({
    bool requestPermission = false,
  }) async {
    var status = await Permission.notification.status;

    if (!status.isGranted && requestPermission) {
      status = await Permission.notification.request();
    }

    if (!status.isGranted) {
      if (requestPermission) {
        throw Exception(
          'Notification permission is required for quick actions.',
        );
      }
      return;
    }

    await _channel.invokeMethod<bool>('showQuickActionsNotification');
  }

  Future<void> hideQuickActionsNotification() async {
    await _channel.invokeMethod<bool>('hideQuickActionsNotification');
  }

  Future<void> start() async {
    var status = await Permission.notification.status;

    if (!status.isGranted) {
      status = await Permission.notification.request();
    }

    if (!status.isGranted) {
      throw Exception(
        'Notification permission is required for background monitoring.',
      );
    }

    await _channel.invokeMethod<bool>('startBackgroundTrafficMonitoring');
  }

  Future<void> stop() async {
    await _channel.invokeMethod<bool>('stopBackgroundTrafficMonitoring');
  }

  Future<bool> isRunning() async {
    return await _channel.invokeMethod<bool>(
          'isBackgroundTrafficMonitoringRunning',
        ) ??
        false;
  }

  Future<BackgroundTrafficSnapshot> getSnapshot() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'getBackgroundTrafficSnapshot',
    );

    if (result == null) {
      throw Exception('Unable to retrieve background traffic data.');
    }

    return BackgroundTrafficSnapshot.fromMap(result);
  }
}
