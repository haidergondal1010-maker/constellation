import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/services.dart';

import 'router.dart';
import 'theme.dart';

import '../features/monitoring/data/services/background_traffic_monitoring_service.dart';

import '../features/devices/data/services/periodic_device_scan_scheduler.dart';

import '../features/devices/data/services/device_scan_service.dart';
import '../features/network/data/services/periodic_speed_test_scheduler.dart';

import '../features/devices/presentation/widgets/device_topology_view.dart';
import '../features/devices/presentation/pages/device_history_page.dart';

import '../features/settings/domain/models/automation_settings.dart';
import '../features/settings/data/services/automation_settings_service.dart';

import '../features/network/domain/models/network_device.dart';

import '../features/dashboard/presentation/dashboard_page.dart';

import '../features/devices/domain/models/device_type.dart';
import '../features/devices/data/services/device_preferences_service.dart';
import '../features/devices/data/services/device_scan_snapshot_service.dart';

import '../features/monitoring/presentation/pages/live_network_monitor_page.dart';
import '../features/network/data/services/network_info_service.dart';
import '../features/network/data/services/connectivity_service.dart';
import '../features/network/data/services/internet_service.dart';
import '../features/monitoring/data/services/latency_service.dart';

class ConstellationApp extends StatefulWidget {
  final LocationPermissionRequester? locationPermissionRequester;
  final NetworkInfoService? networkService;
  final ConnectivityService? connectivityService;
  final InternetService? internetService;
  final LatencyService? latencyService;

  const ConstellationApp({
    super.key,
    this.locationPermissionRequester,
    this.networkService,
    this.connectivityService,
    this.internetService,
    this.latencyService,
  });

  @override
  State<ConstellationApp> createState() => _ConstellationAppState();
}

class _ConstellationAppState extends State<ConstellationApp> {
  static const String _themePreferenceKey = 'constellation_theme_mode';

  ThemeMode _themeMode = ThemeMode.system;
  final AutomationSettingsService _automationSettingsService =
      AutomationSettingsService();
  AutomationSettings _automationSettings = const AutomationSettings();
  bool _automationSettingsLoaded = false;
  final PeriodicSpeedTestScheduler _speedTestScheduler =
      PeriodicSpeedTestScheduler();
  final PeriodicDeviceScanScheduler _deviceScanScheduler =
      PeriodicDeviceScanScheduler();
  final BackgroundTrafficMonitoringService _backgroundTrafficService =
      BackgroundTrafficMonitoringService();
  @override
  void initState() {
    super.initState();
    _loadThemePreference();
    _loadAutomationSettings();
  }

  Future<void> _loadAutomationSettings() async {
    final settings = await _automationSettingsService.load();

    await _speedTestScheduler.updateSchedule(
      enabled: settings.periodicSpeedTest,
      intervalMinutes: settings.speedTestIntervalMinutes,
    );
    await _deviceScanScheduler.updateSchedule(
      enabled: settings.periodicDeviceScan,
      intervalMinutes: settings.deviceScanIntervalMinutes,
    );
    if (settings.backgroundTrafficMonitoring) {
      try {
        final isRunning = await _backgroundTrafficService.isRunning();

        if (!isRunning) {
          await _backgroundTrafficService.start();
        }
      } catch (error) {
        debugPrint('Could not restore background traffic monitoring: $error');
      }
    }
    try {
      if (settings.persistentNotification) {
        await _backgroundTrafficService.showQuickActionsNotification();
      } else {
        await _backgroundTrafficService.hideQuickActionsNotification();
      }
    } catch (error) {
      debugPrint('Could not restore quick actions notification: $error');
    }
    if (!mounted) return;

    setState(() {
      _automationSettings = settings;
      _automationSettingsLoaded = true;
    });
  }

  Future<void> _updateAutomationSettings(AutomationSettings settings) async {
    final previousSettings = _automationSettings;

    setState(() {
      _automationSettings = settings;
    });

    try {
      if (settings.backgroundTrafficMonitoring !=
          previousSettings.backgroundTrafficMonitoring) {
        if (settings.backgroundTrafficMonitoring) {
          await _backgroundTrafficService.start();
        } else {
          await _backgroundTrafficService.stop();
        }
      }

      if (settings.persistentNotification !=
          previousSettings.persistentNotification) {
        if (settings.persistentNotification) {
          await _backgroundTrafficService.showQuickActionsNotification(
            requestPermission: true,
          );
        } else {
          await _backgroundTrafficService.hideQuickActionsNotification();
        }
      }

      await _automationSettingsService.save(settings);

      await _speedTestScheduler.updateSchedule(
        enabled: settings.periodicSpeedTest,
        intervalMinutes: settings.speedTestIntervalMinutes,
      );

      await _deviceScanScheduler.updateSchedule(
        enabled: settings.periodicDeviceScan,
        intervalMinutes: settings.deviceScanIntervalMinutes,
      );
    } catch (error) {
      debugPrint('Could not update automation settings: $error');

      if (!mounted) return;

      setState(() {
        _automationSettings = previousSettings;
      });
    }
  }

  Future<void> _loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themePreferenceKey);

    if (savedTheme == null || !mounted) return;

    setState(() {
      _themeMode = ThemeMode.values.firstWhere(
        (mode) => mode.name == savedTheme,
        orElse: () => ThemeMode.system,
      );
    });
  }

  Future<void> _updateThemeMode(ThemeMode mode) async {
    setState(() {
      _themeMode = mode;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePreferenceKey, mode.name);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Constellation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      initialRoute: AppRoutes.home,
      themeAnimationDuration: Duration.zero,
      routes: {
        AppRoutes.home: (_) => AppShell(
          locationPermissionRequester: widget.locationPermissionRequester,
          networkService: widget.networkService,
          connectivityService: widget.connectivityService,
          internetService: widget.internetService,
          latencyService: widget.latencyService,
          themeMode: _themeMode,
          onThemeModeChanged: _updateThemeMode,
          automationSettings: _automationSettings,
          onAutomationSettingsChanged: _updateAutomationSettings,
          automationSettingsLoaded: _automationSettingsLoaded,
        ),
      },
    );
  }
}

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

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final pages = IndexedStack(
      index: _selectedIndex,
      children: [
        DashboardPage(
          key: const ValueKey('dashboard_page'),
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
              title: Row(
                children: [
                  const Icon(Icons.hub_outlined),
                  const SizedBox(width: 10),
                  const Text('Constellation'),
                ],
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
                          child: Image.asset(
                            'assets/icon/constellation_foreground.png',
                            width: 42,
                            height: 42,
                            fit: BoxFit.contain,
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

class DevicesPage extends StatefulWidget {
  final ValueChanged<int> onScanCompleted;
  final bool autoScanOnLaunch;
  final bool automationSettingsLoaded;
  final int quickScanRequest;

  const DevicesPage({
    super.key,
    required this.onScanCompleted,
    this.autoScanOnLaunch = false,
    this.automationSettingsLoaded = false,
    this.quickScanRequest = 0,
  });

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> with WidgetsBindingObserver {
  final DevicePreferencesService _preferencesService =
      DevicePreferencesService();
  final DeviceScanSnapshotService _snapshotService =
      DeviceScanSnapshotService();
  DateTime? _lastScanTime;
  String? _gatewayIp;
  String? _localIp;
  bool _showTopology = false;
  List<String> _devices = [];
  Map<String, String> _macAddresses = {};
  Map<String, String> _hostnames = {};
  Map<String, DeviceTypeResult> _deviceTypes = {};
  Map<String, DevicePreference> _preferences = {};
  bool _isScanning = false;
  bool _isLoadingPreferences = true;
  bool _preferencesLoaded = false;
  bool _launchScanChecked = false;
  bool _favoritesOnly = false;
  String? _error;
  bool _hasScanned = false;
  int _completed = 0;
  int _total = 254;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPreferences();
  }

  Future<void> _loadSavedSnapshot() async {
    final snapshot = await _snapshotService.load();
    final timestamp = await _snapshotService.loadTimestamp();

    if (!mounted) return;

    setState(() {
      if (snapshot != null) {
        _devices = snapshot.devices;
        _macAddresses = snapshot.macAddresses;
        _hostnames = snapshot.hostnames;
        _deviceTypes = snapshot.deviceTypes;
        _gatewayIp = snapshot.gatewayIp;
        _localIp = snapshot.localIp;
        _hasScanned = true;
      }

      _lastScanTime = timestamp;
    });

    if (snapshot != null) {
      widget.onScanCompleted(snapshot.devices.length);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSavedSnapshot();
    }
  }

  @override
  void didUpdateWidget(covariant DevicesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quickScanRequest != widget.quickScanRequest) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isScanning) {
          _scanNetwork();
        }
      });
    }
    if (!oldWidget.automationSettingsLoaded &&
        widget.automationSettingsLoaded) {
      _checkLaunchScan();
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final saved = await _preferencesService.loadAll();

      if (!mounted) return;

      setState(() {
        _preferences = saved;
        _isLoadingPreferences = false;
        _preferencesLoaded = true;
      });
      await _loadSavedSnapshot();
      _checkLaunchScan();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingPreferences = false;
        _preferencesLoaded = true;
      });

      _checkLaunchScan();
      debugPrint('Could not load device preferences: $error');
    }
  }

  void _checkLaunchScan() {
    if (_launchScanChecked ||
        !widget.automationSettingsLoaded ||
        !_preferencesLoaded) {
      return;
    }

    _launchScanChecked = true;

    if (!widget.autoScanOnLaunch) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isScanning) {
        _scanNetwork();
      }
    });
  }

  String _preferenceKey(String ip) {
    final mac = _macAddresses[ip]?.trim();

    if (mac == null || mac.isEmpty) {
      return ip;
    }

    return mac.toUpperCase();
  }

  DevicePreference _settings(String ip) =>
      _preferences[_preferenceKey(ip)] ??
      _preferences[ip] ??
      const DevicePreference();

  Future<void> _updateSettings(
    String ip, {
    String? label,
    bool? favorite,
  }) async {
    final key = _preferenceKey(ip);
    final old = _settings(ip);

    final updated = DevicePreference(
      label: label ?? old.label,
      isFavorite: favorite ?? old.isFavorite,
    );

    setState(() {
      _preferences[key] = updated;

      if (key != ip) {
        _preferences.remove(ip);
      }
    });

    try {
      await _preferencesService.save(key, updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save device preference.')),
        );
      }
    }
  }

  Future<void> _rename(String ip) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) =>
          _RenameDeviceDialog(initialName: _settings(ip).label ?? ''),
    );
    if (value == null || !mounted) return;
    await _updateSettings(ip, label: value);
  }

  Future<void> _scanNetwork() async {
    setState(() {
      _isScanning = true;
      _error = null;
      _hasScanned = true;
      _devices = [];
      _completed = 0;
      _total = 254;
    });

    try {
      final result = await DeviceScanService().scan(
        concurrency: 32,
        onProgress: (completed, total) {
          if (mounted) {
            setState(() {
              _completed = completed;
              _total = total;
            });
          }
        },
        onDevice: (ip) {
          if (mounted) {
            setState(() {
              if (!_devices.contains(ip)) {
                _devices.add(ip);
                _devices.sort();
              }
            });
          }
        },
      );
      final lastScanTime = await _snapshotService.loadTimestamp();

      if (!mounted) return;

      setState(() {
        _devices = result.devices;
        _macAddresses = result.macAddresses;
        _hostnames = result.hostnames;
        _deviceTypes = result.deviceTypes;
        _preferences = result.preferences;
        _gatewayIp = result.gatewayIp;
        _localIp = result.localIp;
        _lastScanTime = lastScanTime;
        _completed = _total;
      });

      widget.onScanCompleted(_devices.length);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  IconData _deviceTypeIcon(DeviceType type) {
    switch (type) {
      case DeviceType.smartphone:
        return Icons.smartphone;
      case DeviceType.computer:
        return Icons.computer;
      case DeviceType.router:
        return Icons.router;
      case DeviceType.printer:
        return Icons.print;
      case DeviceType.smartTv:
        return Icons.tv;
      case DeviceType.other:
        return Icons.devices_other;
      case DeviceType.unknown:
        return Icons.devices_outlined;
    }
  }

  void _showDeviceDetails(NetworkDevice device) {
    final typeResult = _deviceTypes[device.ipAddress];
    final isLocal = device.ipAddress == _localIp;

    showDialog<void>(
      context: context,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;

        Widget detailRow(String label, String value) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 105,
                  child: Text(
                    label,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
                Expanded(
                  child: SelectableText(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          );
        }

        return AlertDialog(
          title: Row(
            children: [
              Icon(
                _deviceTypeIcon(typeResult?.type ?? DeviceType.unknown),
                color: colors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  device.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLocal)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Chip(
                      avatar: const Icon(Icons.phone_android, size: 18),
                      label: const Text('This device'),
                    ),
                  ),
                detailRow('Device type', typeResult?.displayName ?? 'Unknown'),
                detailRow('Confidence', typeResult?.confidence.name ?? 'none'),
                if (typeResult?.manufacturer != null)
                  detailRow('Manufacturer', typeResult!.manufacturer!),
                detailRow('IP address', device.ipAddress),
                detailRow('MAC address', device.macAddress ?? 'Unavailable'),
                detailRow('Hostname', device.hostname ?? 'Unavailable'),
                if (typeResult?.reason.isNotEmpty == true) ...[
                  const Divider(height: 24),
                  Text(
                    'Recognition details',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(typeResult!.reason),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = _total == 0 ? 0.0 : (_completed / _total).clamp(0.0, 1.0);
    final shownDevices = _favoritesOnly
        ? _devices.where((ip) => _settings(ip).isFavorite).toList()
        : _devices;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Local network devices',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Scan the Wi-Fi network your phone is connected to. Your laptop must be on the same Wi-Fi network and allow ping replies to be discovered.',
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DeviceHistoryPage()),
            );
          },
          icon: const Icon(Icons.history),
          label: const Text('Device History'),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isScanning ? null : _scanNetwork,
          icon: _isScanning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.radar),
          label: Text(_isScanning ? 'Scanning...' : 'Scan network'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.schedule, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _lastScanTime == null
                    ? 'Last scan: Never'
                    : 'Last scan: ${MaterialLocalizations.of(context).formatMediumDate(_lastScanTime!)} '
                          '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_lastScanTime!))}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (_isScanning) ...[
          const SizedBox(height: 20),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text(
            'Checking $_completed of $_total addresses (${(progress * 100).round()}%)',
          ),
          const SizedBox(height: 4),
          Text('${_devices.length} responsive device(s) found so far'),
        ],
        const SizedBox(height: 20),
        if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: TextStyle(color: colors.error)),
            ),
          ),
        if (!_isScanning && _error == null && _devices.isNotEmpty) ...[
          Text(
            '${_devices.length} responsive device(s) found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Cards'),
                icon: Icon(Icons.view_list),
              ),
              ButtonSegment(
                value: true,
                label: Text('Topology'),
                icon: Icon(Icons.hub_outlined),
              ),
            ],
            selected: {_showTopology},
            onSelectionChanged: (selection) {
              setState(() => _showTopology = selection.first);
            },
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('All devices')),
              ButtonSegment(value: true, label: Text('Favorites')),
            ],
            selected: {_favoritesOnly},
            onSelectionChanged: (selection) =>
                setState(() => _favoritesOnly = selection.first),
          ),
        ],
        if (!_isScanning && _error == null && _hasScanned && _devices.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No responsive devices were found. Some devices may not respond to discovery probes.',
              ),
            ),
          ),
        if (!_hasScanned)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Tap Scan network to look for devices on your Wi-Fi.',
              ),
            ),
          ),
        if (_isLoadingPreferences)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_favoritesOnly &&
            !_isScanning &&
            _devices.isNotEmpty &&
            shownDevices.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'No favorite devices yet. Star a device to save it here.',
            ),
          ),
        if (_showTopology)
          SizedBox(
            height: 520,
            child: DeviceTopologyView(
              devices: shownDevices.map((ip) {
                final settings = _settings(ip);

                return NetworkDevice(
                  id: _macAddresses[ip]?.toUpperCase() ?? ip,
                  ipAddress: ip,
                  macAddress: _macAddresses[ip],
                  hostname: _hostnames[ip],
                  label: settings.label,
                  discoveredAt: DateTime.now(),
                );
              }).toList(),
              deviceTypes: _deviceTypes,
              gatewayIp: _gatewayIp,
              localIp: _localIp,
              onDeviceTap: (device) {
                _showDeviceDetails(device);
              },
            ),
          )
        else
          ...shownDevices.map((ip) {
            final settings = _settings(ip);
            final label = settings.label?.trim();

            return Card(
              child: ListTile(
                leading: Icon(
                  _deviceTypeIcon(_deviceTypes[ip]?.type ?? DeviceType.unknown),
                ),
                title: Text(label == null || label.isEmpty ? 'Device' : label),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Type: ${_deviceTypes[ip]?.displayName ?? 'Unknown'}'),
                    const SizedBox(height: 4),
                    SelectableText('IP: $ip'),
                    const SizedBox(height: 4),
                    SelectableText(
                      'Hostname: ${_hostnames[ip] ?? 'Unavailable'}',
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      'MAC: ${_macAddresses[ip] ?? (_isScanning ? 'Fetching...' : 'Unavailable')}',
                    ),
                  ],
                ),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: settings.isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      onPressed: () =>
                          _updateSettings(ip, favorite: !settings.isFavorite),
                      icon: Icon(
                        settings.isFavorite ? Icons.star : Icons.star_border,
                        color: settings.isFavorite
                            ? Colors.amber.shade700
                            : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Rename device',
                      onPressed: () => _rename(ip),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _RenameDeviceDialog extends StatefulWidget {
  final String initialName;

  const _RenameDeviceDialog({required this.initialName});

  @override
  State<_RenameDeviceDialog> createState() => _RenameDeviceDialogState();
}

class _RenameDeviceDialogState extends State<_RenameDeviceDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename device'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 32,
        decoration: const InputDecoration(
          labelText: 'Device name',
          hintText: 'e.g. My Laptop',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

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
