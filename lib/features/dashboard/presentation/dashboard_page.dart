import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../network/data/services/network_info_service.dart';
import '../../network/data/services/connectivity_service.dart';
import '../../network/data/services/internet_service.dart';
import '../../monitoring/data/services/latency_service.dart';
import '../../network/data/services/speed_test_service.dart';

typedef LocationPermissionRequester = Future<bool> Function();

Future<bool> _requestLocationPermission() async {
  final permission = await Permission.locationWhenInUse.request();
  return permission.isGranted;
}

class DashboardPage extends StatefulWidget {
  final int? discoveredDevicesCount;

  final LocationPermissionRequester locationPermissionRequester;
  final NetworkInfoService networkService;
  final ConnectivityService connectivityService;
  final InternetService internetService;
  final LatencyService latencyService;
  final bool autoSpeedTestOnLaunch;
  final bool automationSettingsLoaded;
  final int quickSpeedTestRequest;

  DashboardPage({
    super.key,
    this.discoveredDevicesCount,
    this.autoSpeedTestOnLaunch = false,
    this.automationSettingsLoaded = false,
    this.quickSpeedTestRequest = 0,
    LocationPermissionRequester? locationPermissionRequester,
    NetworkInfoService? networkService,
    ConnectivityService? connectivityService,
    InternetService? internetService,
    LatencyService? latencyService,
  }) : locationPermissionRequester =
           locationPermissionRequester ?? _requestLocationPermission,
       networkService = networkService ?? NetworkInfoService(),
       connectivityService = connectivityService ?? ConnectivityService(),
       internetService = internetService ?? InternetService(),
       latencyService = latencyService ?? LatencyService();

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  late final NetworkInfoService _networkService;
  late final ConnectivityService _connectivityService;
  late final InternetService _internetService;
  late final LatencyService _latencyService;

  final SpeedTestService _speedTestService = SpeedTestService();

  double? _downloadMbps;
  double? _uploadMbps;
  DateTime? _lastSpeedTestTime;

  bool _isTestingSpeed = false;
  String? _speedTestError;
  String _speedTestStage = '';
  double _speedTestProgress = 0;

  int? _latencyMs;
  bool? _internetAvailable;
  bool? _networkAvailable;

  bool _launchSpeedTestChecked = false;
  bool _speedTestInProgress = false;
  bool _hasStartedLaunchSpeedTest = false;

  String? _wifiName;
  String? _localIp;
  String? _gatewayIp;

  bool _isLoading = true;
  bool _hasCompletedInitialLoad = false;
  String? _message;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _networkService = widget.networkService;
    _connectivityService = widget.connectivityService;
    _internetService = widget.internetService;
    _latencyService = widget.latencyService;

    _loadLastSpeedTestTime();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshNetworkInfo();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadLastSpeedTestTime();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadLastSpeedTestTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Important: refresh the cached values written by WorkManager.
      await prefs.reload();

      final timestamp = prefs.getInt('last_speed_test_timestamp');
      final download = prefs.getDouble('last_speed_test_download');
      final upload = prefs.getDouble('last_speed_test_upload');

      if (!mounted) return;

      setState(() {
        _downloadMbps = download;
        _uploadMbps = upload;

        _lastSpeedTestTime = timestamp == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(timestamp);
      });

      debugPrint(
        'Loaded saved speed test: '
        'download=$download, upload=$upload, timestamp=$timestamp',
      );
    } catch (e) {
      debugPrint('Could not load saved speed test: $e');
    }
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quickSpeedTestRequest != widget.quickSpeedTestRequest) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isTestingSpeed) {
          _runSpeedTest();
        }
      });
    }
    if (!oldWidget.automationSettingsLoaded &&
        widget.automationSettingsLoaded) {
      _checkLaunchSpeedTest();
    }
  }

  void _checkLaunchSpeedTest() {
    if (_launchSpeedTestChecked ||
        !widget.automationSettingsLoaded ||
        !_hasCompletedInitialLoad) {
      return;
    }

    _launchSpeedTestChecked = true;

    if (!widget.autoSpeedTestOnLaunch) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isTestingSpeed && !_hasStartedLaunchSpeedTest) {
        _hasStartedLaunchSpeedTest = true;
        _runSpeedTest();
      }
    });
  }

  Future<void> _refreshNetworkInfo() async {
    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      final permissionGranted = await widget.locationPermissionRequester();

      if (!permissionGranted && mounted) {
        setState(() {
          _message =
              'Location permission was not granted. '
              'Some Wi-Fi details may be unavailable.';
        });
      }

      final networkAvailable = await _connectivityService
          .isConnectedToNetwork();

      final internetAvailable = await _internetService.isInternetAvailable();

      final results = await Future.wait([
        _networkService.getWifiName(),
        _networkService.getWifiIP(),
        _networkService.getWifiGatewayIP(),
      ]);

      if (!mounted) return;

      setState(() {
        _wifiName = _cleanWifiName(results[0]);
        _localIp = results[1];
        _gatewayIp = results[2];
        _networkAvailable = networkAvailable;
        _internetAvailable = internetAvailable;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _message = 'Could not retrieve network information.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasCompletedInitialLoad = true;
        });

        _checkLaunchSpeedTest();
      }
    }
  }

  String _cleanWifiName(String? name) {
    if (name == null || name.isEmpty || name == '<unknown ssid>') {
      return 'Unavailable';
    }

    return name.replaceAll('"', '');
  }

  String _displayValue(String? value) {
    if (value == null || value.isEmpty) {
      return 'Unavailable';
    }

    return value;
  }

  Future<void> _runSpeedTest() async {
    if (_speedTestInProgress) return;
    _speedTestInProgress = true;

    setState(() {
      _isTestingSpeed = true;
      _speedTestError = null;
      _speedTestStage = 'Preparing test...';
      _speedTestProgress = 0;
    });

    try {
      final result = await _speedTestService.runTest(
        onProgress: (stage, progress) {
          if (!mounted) return;

          setState(() {
            _speedTestStage = stage == 'download'
                ? 'Testing download...'
                : 'Testing upload...';
            _speedTestProgress = progress;
          });
        },
      );
      final latencyResult = await _latencyService.measureLatency();
      final completedAt = DateTime.now();
      final prefs = await SharedPreferences.getInstance();

      await prefs.setDouble('last_speed_test_download', result.downloadMbps);

      await prefs.setDouble('last_speed_test_upload', result.uploadMbps);

      await prefs.setInt(
        'last_speed_test_timestamp',
        completedAt.millisecondsSinceEpoch,
      );

      if (!mounted) return;

      setState(() {
        _downloadMbps = result.downloadMbps;
        _uploadMbps = result.uploadMbps;
        _latencyMs = latencyResult.latencyMs;
        _lastSpeedTestTime = completedAt;
      });

      debugPrint('Speed test saved successfully at $completedAt');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _speedTestError = e is SpeedTestAlreadyRunningException
            ? 'Another speed test is already running. Please wait.'
            : 'Speed test failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isTestingSpeed = false;
        });
      }

      _speedTestInProgress = false;
    }
  }

  String _formatLastTestTime() {
    if (_lastSpeedTestTime == null) {
      return 'Last successful test: Never';
    }

    final date = MaterialLocalizations.of(context)
        .formatMediumDate(_lastSpeedTestTime!);

    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(_lastSpeedTestTime!));

    return 'Last successful test: $date $time';
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasCompletedInitialLoad) {
      return const _DashboardLoadingView();
    }

    final colors = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final availableWidth =
        MediaQuery.sizeOf(context).width - (isLandscape ? 69 : 0);
    final cardWidth = (availableWidth - 44) / 2;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Your network at a glance',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),

        Card(
          child: ListTile(
            leading: Icon(
              _networkAvailable == true
                  ? Icons.cloud_done_outlined
                  : _networkAvailable == false
                  ? Icons.cloud_off_outlined
                  : Icons.cloud_outlined,
            ),
            title: const Text('Connection status'),
            subtitle: Text(
              _isLoading && _networkAvailable == null
                  ? 'Checking connection...'
                  : _networkAvailable == true
                  ? 'A network connection is available'
                  : _networkAvailable == false
                  ? 'No network connection detected'
                  : 'Not checked',
            ),
          ),
        ),

        Card(
          child: ListTile(
            leading: Icon(
              _internetAvailable == true
                  ? Icons.public
                  : _internetAvailable == false
                  ? Icons.public_off
                  : Icons.language,
            ),
            title: const Text('Internet access'),
            subtitle: Text(
              _isLoading && _internetAvailable == null
                  ? 'Checking internet access...'
                  : _internetAvailable == true
                  ? 'Internet is reachable'
                  : _internetAvailable == false
                  ? 'Internet could not be reached'
                  : 'Not checked',
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.wifi,
                    size: 30,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Wi-Fi network',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _wifiName ?? 'Not checked',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isLoading
                            ? 'Reading network information...'
                            : 'Information reported by your phone',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          child: Column(
            children: [
              _NetworkInfoRow(
                icon: Icons.phone_android,
                label: 'Phone IP address',
                value: _displayValue(_localIp),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              _NetworkInfoRow(
                icon: Icons.router_outlined,
                label: 'Gateway / router IP',
                value: _displayValue(_gatewayIp),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Refresh network information'),
                trailing: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _isLoading ? null : _refreshNetworkInfo,
              ),
            ],
          ),
        ),

        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: TextStyle(color: colors.error)),
        ],

        const SizedBox(height: 24),

        Text('Performance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                icon: Icons.speed,
                label: 'Latency',
                value: _isLoading ? '...' : _latencyMs?.toString() ?? '--',
                unit: 'ms',
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                icon: Icons.download,
                label: 'Download',
                value: _isTestingSpeed
                    ? '...'
                    : _downloadMbps?.toStringAsFixed(1) ?? '--',
                unit: 'Mbps',
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                icon: Icons.upload,
                label: 'Upload',
                value: _isTestingSpeed
                    ? '...'
                    : _uploadMbps?.toStringAsFixed(1) ?? '--',
                unit: 'Mbps',
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _MetricCard(
                icon: Icons.devices,
                label: 'Devices',
                value: widget.discoveredDevicesCount?.toString() ?? '--',
                unit: 'discovered',
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isTestingSpeed ? null : _runSpeedTest,
            icon: const Icon(Icons.speed),
            label: Text(
              _isTestingSpeed ? _speedTestStage : 'Test Internet Speed',
            ),
          ),
        ),

        if (_isTestingSpeed) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(value: _speedTestProgress),
        ],

        const SizedBox(height: 8),

        Row(
          children: [
            const Icon(Icons.schedule, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _formatLastTestTime(),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),

        if (_speedTestError != null) ...[
          const SizedBox(height: 8),
          Text(_speedTestError!, style: TextStyle(color: colors.error)),
        ],

        const SizedBox(height: 24),

        Text('Recent activity', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),

        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No activity recorded yet. '
                    'Network events will appear here when monitoring is added.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hub_rounded, size: 56, color: colors.primary),
          const SizedBox(height: 20),
          Text(
            'Constellation',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text('Preparing your network dashboard...'),
          const SizedBox(height: 24),
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
        ],
      ),
    );
  }
}

class _NetworkInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _NetworkInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: SelectableText(value),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.primary, size: 24),
            const SizedBox(height: 14),
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(unit, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
