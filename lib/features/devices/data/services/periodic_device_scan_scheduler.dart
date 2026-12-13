import 'package:workmanager/workmanager.dart';

import 'background_device_scan_worker.dart';

class PeriodicDeviceScanScheduler {
  static const String _uniqueName = 'constellation_device_scan_schedule';

  Future<void> updateSchedule({
    required bool enabled,
    required int intervalMinutes,
  }) async {
    if (!enabled) {
      await Workmanager().cancelByUniqueName(_uniqueName);
      return;
    }

    await Workmanager().registerPeriodicTask(
      _uniqueName,
      periodicDeviceScanTask,
      frequency: Duration(minutes: intervalMinutes),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
