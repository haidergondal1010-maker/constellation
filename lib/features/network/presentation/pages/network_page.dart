import 'package:material_ui/material_ui.dart';

import '../../../monitoring/presentation/pages/live_network_monitor_page.dart';

class NetworkPage extends StatelessWidget {
  final bool backgroundMonitoringEnabled;

  const NetworkPage({super.key, required this.backgroundMonitoringEnabled});

  @override
  Widget build(BuildContext context) {
    return LiveNetworkMonitorPage(
      backgroundMonitoringEnabled: backgroundMonitoringEnabled,
    );
  }
}
