import 'device_scan_service.dart';

const String periodicDeviceScanTask = 'constellation_periodic_device_scan';

Future<bool> runBackgroundDeviceScan() async {
  try {
    await DeviceScanService().scan(concurrency: 32);
    return true;
  } catch (_) {
    return false;
  }
}
