import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../devices/data/services/background_device_scan_worker.dart';

import 'dart:ui' show DartPluginRegistrant;

import 'speed_test_service.dart';

const String periodicSpeedTestTask = 'constellation_periodic_speed_test';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();
    if (task == periodicDeviceScanTask) {
      return runBackgroundDeviceScan();
    }

    if (task != periodicSpeedTestTask) {
      return true;
    }

    try {
      final result = await SpeedTestService().runTest();
      final prefs = await SharedPreferences.getInstance();

      await prefs.setDouble('last_speed_test_download', result.downloadMbps);
      await prefs.setDouble('last_speed_test_upload', result.uploadMbps);
      await prefs.setInt(
        'last_speed_test_timestamp',
        DateTime.now().millisecondsSinceEpoch,
      );

      return true;
    } on SpeedTestAlreadyRunningException {
      // Another test owns the lock. Skip this scheduled execution.
      // Do not ask WorkManager to retry this overlapping test.
      return true;
    } catch (_) {
      return false;
    }
  });
}
