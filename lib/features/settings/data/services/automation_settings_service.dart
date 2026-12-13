
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/automation_settings.dart';

class AutomationSettingsService {
  static const String _speedTestOnLaunch = 'automation_speed_test_on_launch';
  static const String _periodicSpeedTest = 'automation_periodic_speed_test';
  static const String _speedTestInterval = 'automation_speed_test_interval';

  static const String _deviceScanOnLaunch = 'automation_device_scan_on_launch';
  static const String _periodicDeviceScan = 'automation_periodic_device_scan';
  static const String _deviceScanInterval = 'automation_device_scan_interval';

  static const String _backgroundTrafficMonitoring =
      'automation_background_traffic_monitoring';

  static const String _persistentNotification =
      'automation_persistent_notification';

  Future<AutomationSettings> load() async {
    final prefs = await SharedPreferences.getInstance();

    return AutomationSettings(
      speedTestOnLaunch: prefs.getBool(_speedTestOnLaunch) ?? false,
      periodicSpeedTest: prefs.getBool(_periodicSpeedTest) ?? false,
      speedTestIntervalMinutes: prefs.getInt(_speedTestInterval) ?? 60,
      deviceScanOnLaunch: prefs.getBool(_deviceScanOnLaunch) ?? false,
      periodicDeviceScan: prefs.getBool(_periodicDeviceScan) ?? false,
      deviceScanIntervalMinutes: prefs.getInt(_deviceScanInterval) ?? 60,
      backgroundTrafficMonitoring:
          prefs.getBool(_backgroundTrafficMonitoring) ?? false,
      persistentNotification: prefs.getBool(_persistentNotification) ?? true,
    );
  }

  Future<void> save(AutomationSettings settings) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_speedTestOnLaunch, settings.speedTestOnLaunch);
    await prefs.setBool(_periodicSpeedTest, settings.periodicSpeedTest);
    await prefs.setInt(
      _speedTestInterval,
      settings.speedTestIntervalMinutes,
    );

    await prefs.setBool(_deviceScanOnLaunch, settings.deviceScanOnLaunch);
    await prefs.setBool(_periodicDeviceScan, settings.periodicDeviceScan);
    await prefs.setInt(
      _deviceScanInterval,
      settings.deviceScanIntervalMinutes,
    );

    await prefs.setBool(
      _backgroundTrafficMonitoring,
      settings.backgroundTrafficMonitoring,
    );

    await prefs.setBool(
      _persistentNotification,
      settings.persistentNotification,
    );
  }
}
