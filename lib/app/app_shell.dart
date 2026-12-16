import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'launch_overlay.dart';
import 'intro_overlay.dart';

import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/devices/presentation/pages/devices_page.dart';
import '../features/network/presentation/pages/network_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/settings/domain/models/automation_settings.dart';
import '../features/network/data/services/network_info_service.dart';
import '../features/network/data/services/connectivity_service.dart';
import '../features/network/data/services/internet_service.dart';
import '../features/monitoring/data/services/latency_service.dart';

class AppShell extends StatefulWidget {
  final LocationPermissionRequester? locationPermissionRequester;
  final NetworkInfoService? networkService;
  final ConnectivityService? connectivityService;
  final InternetService? internetService;
  final LatencyService? latencyService;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final AutomationSettings automationSettings;
  final ValueChanged<AutomationSettings> onAutomationSettingsChanged;
  final bool automationSettingsLoaded;

  const AppShell({
    super.key,
    this.locationPermissionRequester,
    this.networkService,
    this.connectivityService,
    this.internetService,
    this.latencyService,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.automationSettings,
    required this.onAutomationSettingsChanged,
    required this.automationSettingsLoaded,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  static const MethodChannel _notificationChannel = MethodChannel(
    'constellation/notification_actions',
  );

  int _quickScanRequest = 0;
  int _quickSpeedTestRequest = 0;
  int? _discoveredDeviceCount;
  bool _dashboardReady = false;
  bool _launched = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildShell(context),
        if (_launched) const IntroOverlay(),
        if (!_launched)
          LaunchOverlay(
            ready: _dashboardReady,
            onDone: () => setState(() => _launched = true),
          ),
      ],
    );
  }

  void _handleDeviceScanCompleted(int count) {
    setState(() {
      _discoveredDeviceCount = count;
    });
  }

  @override
  void initState() {
    super.initState();

    _notificationChannel.setMethodCallHandler((call) async {
      if (call.method == 'notificationAction' && call.arguments is String) {
        _handleNotificationAction(call.arguments as String);
      }
    });

    _consumePendingNotificationAction();
  }

  Future<void> _consumePendingNotificationAction() async {
    try {
      final action = await _notificationChannel.invokeMethod<String>(
        'consumePendingNotificationAction',
      );

      if (action != null) {
        _handleNotificationAction(action);
      }
    } catch (error) {
      debugPrint('Could not read pending notification action: $error');
    }
  }

  void _handleNotificationAction(String action) {
    if (!mounted) return;

    setState(() {
      switch (action) {
        case 'scan_devices':
          _selectedIndex = 1;
          _quickScanRequest++;
          break;

        case 'speed_test':
          _selectedIndex = 0;
          _quickSpeedTestRequest++;
          break;
      }
    });
  }

  Widget _buildShell(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final pages = IndexedStack(
      index: _selectedIndex,
      children: [
        DashboardPage(
          key: const ValueKey('dashboard_page'),
          onReady: () => setState(() => _dashboardReady = true),
          discoveredDevicesCount: _discoveredDeviceCount,
          locationPermissionRequester: widget.locationPermissionRequester,
          networkService: widget.networkService,
          connectivityService: widget.connectivityService,
          internetService: widget.internetService,
          latencyService: widget.latencyService,
          autoSpeedTestOnLaunch: widget.automationSettings.speedTestOnLaunch,
          automationSettingsLoaded: widget.automationSettingsLoaded,
          quickSpeedTestRequest: _quickSpeedTestRequest,
        ),
        DevicesPage(
          key: const ValueKey('devices_page'),
          onScanCompleted: _handleDeviceScanCompleted,
          autoScanOnLaunch: widget.automationSettings.deviceScanOnLaunch,
          automationSettingsLoaded: widget.automationSettingsLoaded,
          quickScanRequest: _quickScanRequest,
        ),
        NetworkPage(
          key: const ValueKey('network_page'),
          backgroundMonitoringEnabled:
              widget.automationSettings.backgroundTrafficMonitoring,
        ),
        SettingsPage(
          key: const ValueKey('settings_page'),
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
          automationSettings: widget.automationSettings,
          onAutomationSettingsChanged: widget.onAutomationSettingsChanged,
        ),
      ],
    );

    return Scaffold(
      appBar: isLandscape
          ? null
          : AppBar(
              toolbarHeight: 64,
              centerTitle: true,
              title: Opacity(
                opacity: _launched ? 1 : 0,
                child: Image.asset(
                  'assets/icon/constellation_foreground.png',
                  width: 40,
                  height: 40,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
      body: isLandscape
          ? SafeArea(
              child: Row(
                children: [
                  Container(
                    width: 68,
                    color: Theme.of(context).colorScheme.surface,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Opacity(
                            opacity: _launched ? 1 : 0,
                            child: Image.asset(
                              'assets/icon/constellation_foreground.png',
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        const Divider(height: 1, thickness: 1),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: List.generate(4, (index) {
                                const icons = [
                                  Icons.dashboard_outlined,
                                  Icons.devices_outlined,
                                  Icons.wifi_outlined,
                                  Icons.settings_outlined,
                                ];

                                const selectedIcons = [
                                  Icons.dashboard,
                                  Icons.devices,
                                  Icons.wifi,
                                  Icons.settings,
                                ];

                                const labels = [
                                  'Dashboard',
                                  'Devices',
                                  'Network',
                                  'Settings',
                                ];

                                final isSelected = _selectedIndex == index;
                                final colors = Theme.of(context).colorScheme;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 4,
                                  ),
                                  child: Material(
                                    color: isSelected
                                        ? colors.secondaryContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        setState(() {
                                          _selectedIndex = index;
                                        });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                          horizontal: 2,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isSelected
                                                  ? selectedIcons[index]
                                                  : icons[index],
                                              color: isSelected
                                                  ? colors.onSecondaryContainer
                                                  : colors.onSurfaceVariant,
                                              size: 24,
                                            ),
                                            if (isSelected) ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                labels[index],
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: colors
                                                          .onSecondaryContainer,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: pages),
                ],
              ),
            )
          : SafeArea(child: pages),
      bottomNavigationBar: isLandscape
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.devices_outlined),
                  selectedIcon: Icon(Icons.devices),
                  label: 'Devices',
                ),
                NavigationDestination(
                  icon: Icon(Icons.wifi_outlined),
                  selectedIcon: Icon(Icons.wifi),
                  label: 'Network',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }
}
