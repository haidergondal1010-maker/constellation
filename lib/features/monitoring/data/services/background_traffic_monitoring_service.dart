
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class BackgroundTrafficMonitoringService {
  static const MethodChannel _channel = MethodChannel(
    'constellation/traffic_stats',
  );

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

  await _channel.invokeMethod<bool>(
    'startBackgroundTrafficMonitoring',
  );
}

  Future<void> stop() async {
    await _channel.invokeMethod<bool>(
      'stopBackgroundTrafficMonitoring',
    );
  }

  Future<bool> isRunning() async {
    return await _channel.invokeMethod<bool>(
          'isBackgroundTrafficMonitoringRunning',
        ) ??
        false;
  }
}
