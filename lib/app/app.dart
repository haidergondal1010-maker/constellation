import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_shell.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import 'router.dart';
import 'theme.dart';
import '../features/monitoring/data/services/background_traffic_monitoring_service.dart';
import '../features/devices/data/services/periodic_device_scan_scheduler.dart';
import '../features/network/data/services/periodic_speed_test_scheduler.dart';
import '../features/settings/data/services/automation_settings_service.dart';
import '../features/settings/domain/models/automation_settings.dart';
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
