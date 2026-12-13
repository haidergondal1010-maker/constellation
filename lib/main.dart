import 'package:material_ui/material_ui.dart';
import 'package:workmanager/workmanager.dart';

import 'features/network/data/services/background_speed_test_worker.dart';
import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Workmanager().initialize(callbackDispatcher);

  runApp(const ConstellationApp());
}
