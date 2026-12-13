import 'package:workmanager/workmanager.dart';

import 'background_speed_test_worker.dart';

class PeriodicSpeedTestScheduler {
  static const String _uniqueName = 'constellation_speed_test_schedule';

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
      periodicSpeedTestTask,
      frequency: Duration(minutes: intervalMinutes),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
