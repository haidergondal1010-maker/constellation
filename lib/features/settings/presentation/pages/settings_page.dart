import 'package:material_ui/material_ui.dart';

import '../../domain/models/automation_settings.dart';

class SettingsPage extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final AutomationSettings automationSettings;
  final ValueChanged<AutomationSettings> onAutomationSettingsChanged;

  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.automationSettings,
    required this.onAutomationSettingsChanged,
  });

  Widget _intervalTile({
    required String title,
    required int value,
    required List<int> options,
    required ValueChanged<int> onChanged,
  }) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<int>(
        value: value,
        isDense: true,
        items: options.map((minutes) {
          final label = minutes < 60 ? '$minutes min' : '${minutes ~/ 60} hr';

          return DropdownMenuItem(value: minutes, child: Text(label));
        }).toList(),
        onChanged: (newValue) {
          if (newValue != null) onChanged(newValue);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = automationSettings;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Appearance
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theme',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose how Constellation looks.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    expandedInsets: EdgeInsets.zero,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.brightness_auto),
                            SizedBox(height: 6),
                            Text('System'),
                          ],
                        ),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.light_mode),
                            SizedBox(height: 6),
                            Text('Light'),
                          ],
                        ),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.dark_mode),
                            SizedBox(height: 6),
                            Text('Dark'),
                          ],
                        ),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) {
                      onThemeModeChanged(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Automatic speed tests
          Text(
            'Automatic Speed Tests',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Run test on app launch'),
                  subtitle: const Text(
                    'Automatically test internet speed when the app opens.',
                  ),
                  value: settings.speedTestOnLaunch,
                  onChanged: (value) {
                    onAutomationSettingsChanged(
                      settings.copyWith(speedTestOnLaunch: value),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Periodic speed tests'),
                  subtitle: const Text(
                    'Automatically repeat speed tests at regular intervals.',
                  ),
                  value: settings.periodicSpeedTest,
                  onChanged: (value) {
                    onAutomationSettingsChanged(
                      settings.copyWith(periodicSpeedTest: value),
                    );
                  },
                ),
                if (settings.periodicSpeedTest)
                  _intervalTile(
                    title: 'Test interval',
                    value: settings.speedTestIntervalMinutes,
                    options: const [15, 30, 60, 120, 240],
                    onChanged: (value) {
                      onAutomationSettingsChanged(
                        settings.copyWith(speedTestIntervalMinutes: value),
                      );
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Automatic device discovery
          Text(
            'Automatic Device Discovery',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Scan on app launch'),
                  subtitle: const Text(
                    'Discover devices when Constellation opens.',
                  ),
                  value: settings.deviceScanOnLaunch,
                  onChanged: (value) {
                    onAutomationSettingsChanged(
                      settings.copyWith(deviceScanOnLaunch: value),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Periodic device scans'),
                  subtitle: const Text(
                    'Automatically refresh the discovered device list.',
                  ),
                  value: settings.periodicDeviceScan,
                  onChanged: (value) {
                    onAutomationSettingsChanged(
                      settings.copyWith(periodicDeviceScan: value),
                    );
                  },
                ),
                if (settings.periodicDeviceScan)
                  _intervalTile(
                    title: 'Scan interval',
                    value: settings.deviceScanIntervalMinutes,
                    options: const [15, 30, 60, 120],
                    onChanged: (value) {
                      onAutomationSettingsChanged(
                        settings.copyWith(deviceScanIntervalMinutes: value),
                      );
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Background monitoring
          Text(
            'Background Monitoring',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text('Background traffic monitoring'),
              subtitle: const Text(
                'Continue monitoring this phone’s network traffic '
                'when Constellation is closed.',
              ),
              value: settings.backgroundTrafficMonitoring,
              onChanged: (value) {
                onAutomationSettingsChanged(
                  settings.copyWith(backgroundTrafficMonitoring: value),
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // Notification controls
          Text(
            'Notification Controls',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text('Notification quick actions'),
              subtitle: const Text(
                'Keep Scan Devices and Speed Test shortcuts '
                'available in the notification panel, independently '
                'of background traffic monitoring.',
              ),
              value: settings.persistentNotification,
              onChanged: (value) {
                onAutomationSettingsChanged(
                  settings.copyWith(persistentNotification: value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
