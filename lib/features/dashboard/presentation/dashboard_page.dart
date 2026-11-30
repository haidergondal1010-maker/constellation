
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../network/data/services/network_info_service.dart';
import '../../network/data/services/connectivity_service.dart';
import '../../network/data/services/internet_service.dart';
import '../../monitoring/data/services/latency_service.dart';

import '../../network/data/services/cloudflare_speed_test_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final NetworkInfoService _networkService = NetworkInfoService();
  final ConnectivityService _connectivityService = ConnectivityService();
  final InternetService _internetService = InternetService();
  final LatencyService _latencyService = LatencyService();
  final CloudflareSpeedTestService _cloudflareService =
    CloudflareSpeedTestService(); 

    double? _downloadMbps;
    double? _uploadMbps;
    bool _isTestingSpeed = false;
    String? _speedTestError;
    String _speedTestStage = '';
      int? _latencyMs;
  bool? _internetAvailable;
  bool? _networkAvailable;

  String? _wifiName;
  String? _localIp;
  String? _gatewayIp;

  bool _isLoading = false;
  String? _message;

 
@override
void initState() {
  super.initState();

  _cloudflareService.results.addListener(_onCloudflareResults);
  _cloudflareService.status.addListener(_onCloudflareStatus);
  _cloudflareService.error.addListener(_onCloudflareError);

  _refreshNetworkInfo();
}


void _onCloudflareResults() {
  final result = _cloudflareService.results.value;
  if (!mounted || result == null) return;

  setState(() {
    final download = result['downloadBps'];
    final upload = result['uploadBps'];
    final latency = result['latencyMs'];

    _downloadMbps =
        download is num ? download.toDouble() / 1000000 : null;

    _uploadMbps =
        upload is num ? upload.toDouble() / 1000000 : null;

    if (latency is num) {
      _latencyMs = latency.round();
    }

    _isTestingSpeed = false;
    _speedTestStage = 'Test completed';
  });
}

void _onCloudflareStatus() {
  if (!mounted) return;

  setState(() {
    _speedTestStage = _cloudflareService.status.value;

    if (_speedTestStage == 'Test completed') {
      _isTestingSpeed = false;
    }
  });
}

void _onCloudflareError() {
  if (!mounted) return;

  final message = _cloudflareService.error.value;
  if (message == null) return;

  setState(() {
    _speedTestError = message;
  });
}


  Future<void> _refreshNetworkInfo() async {
    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      final permission = await Permission.locationWhenInUse.request();

      if (!permission.isGranted && mounted) {
        setState(() {
          _message =
              'Location permission was not granted. '
              'Some Wi-Fi details may be unavailable.';
        });
      }

      final networkAvailable =
    await _connectivityService.isConnectedToNetwork();

    final internetAvailable =
    await _internetService.isInternetAvailable();

    final latency = await _latencyService.measureLatency();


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
        _latencyMs = latency;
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
        });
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
  setState(() {
    _isTestingSpeed = true;
    _speedTestError = null;
    _speedTestStage = 'Preparing Cloudflare test...';
  });

  try {
    await _cloudflareService.startTest();

    // Results will be received through the WebView listener.
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _speedTestError = 'Could not start Cloudflare speed test: $e';
      _isTestingSpeed = false;
    });
  }
}


  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cardWidth = (MediaQuery.sizeOf(context).width - 44) / 2;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: 1,
          height: 1,
          child: WebViewWidget(
            controller: _cloudflareService.controller,
          ),
        ),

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
          Text(
            _message!,
            style: TextStyle(color: colors.error),
          ),
        ],

        const SizedBox(height: 24),

        Text(
          'Performance',
          style: Theme.of(context).textTheme.titleLarge,
        ),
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
                value: _isLoading
               ? '...'
              : _latencyMs?.toString() ?? '--',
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
              child: const _MetricCard(
                icon: Icons.devices,
                label: 'Devices',
                value: '--',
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
          const LinearProgressIndicator(),
        ],

        if (_speedTestError != null) ...[
          const SizedBox(height: 8),
          Text(
            _speedTestError!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],


        const SizedBox(height: 24),

        Text(
          'Recent activity',
          style: Theme.of(context).textTheme.titleLarge,
        ),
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

@override
void dispose() {
  _cloudflareService.results.removeListener(_onCloudflareResults);
  _cloudflareService.status.removeListener(_onCloudflareStatus);
  _cloudflareService.error.removeListener(_onCloudflareError);

  _cloudflareService.dispose();

  super.dispose();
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
