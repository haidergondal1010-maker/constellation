
class AutomationSettings {
  final bool speedTestOnLaunch;
  final bool periodicSpeedTest;
  final int speedTestIntervalMinutes;

  final bool deviceScanOnLaunch;
  final bool periodicDeviceScan;
  final int deviceScanIntervalMinutes;

  final bool backgroundTrafficMonitoring;
  final bool persistentNotification;

  const AutomationSettings({
    this.speedTestOnLaunch = false,
    this.periodicSpeedTest = false,
    this.speedTestIntervalMinutes = 60,
    this.deviceScanOnLaunch = false,
    this.periodicDeviceScan = false,
    this.deviceScanIntervalMinutes = 60,
    this.backgroundTrafficMonitoring = false,
    this.persistentNotification = true,
  });

  AutomationSettings copyWith({
    bool? speedTestOnLaunch,
    bool? periodicSpeedTest,
    int? speedTestIntervalMinutes,
    bool? deviceScanOnLaunch,
    bool? periodicDeviceScan,
    int? deviceScanIntervalMinutes,
    bool? backgroundTrafficMonitoring,
    bool? persistentNotification,
  }) {
    return AutomationSettings(
      speedTestOnLaunch: speedTestOnLaunch ?? this.speedTestOnLaunch,
      periodicSpeedTest: periodicSpeedTest ?? this.periodicSpeedTest,
      speedTestIntervalMinutes:
          speedTestIntervalMinutes ?? this.speedTestIntervalMinutes,
      deviceScanOnLaunch: deviceScanOnLaunch ?? this.deviceScanOnLaunch,
      periodicDeviceScan: periodicDeviceScan ?? this.periodicDeviceScan,
      deviceScanIntervalMinutes:
          deviceScanIntervalMinutes ?? this.deviceScanIntervalMinutes,
      backgroundTrafficMonitoring:
          backgroundTrafficMonitoring ?? this.backgroundTrafficMonitoring,
      persistentNotification:
          persistentNotification ?? this.persistentNotification,
    );
  }
}
