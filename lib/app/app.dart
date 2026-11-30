
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

import '../features/dashboard/presentation/dashboard_page.dart';

import '../features/devices/data/services/device_discovery_service.dart';

class ConstellationApp extends StatelessWidget {
  const ConstellationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Constellation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.home: (_) => const AppShell(),
      },
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    DashboardPage(),
    DevicesPage(),
    NetworkPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.hub_outlined),
            const SizedBox(width: 10),
            const Text('Constellation'),
            const Spacer(),
            Icon(
              Icons.circle,
              size: 10,
              color: Colors.grey.shade400,
            ),
            const SizedBox(width: 6),
            Text(
              'Demo',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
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
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final DeviceDiscoveryService _discoveryService =
      DeviceDiscoveryService();

  List<String> _devices = [];
  bool _isScanning = false;
  String? _error;
  bool _hasScanned = false;
  int _completed = 0;
  int _total = 254;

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
      final devices = await _discoveryService.discoverDevices(
        concurrency: 254,
        onProgress: (completed, total) {
          if (!mounted) return;

          setState(() {
            _completed = completed;
            _total = total;
          });
        },
        onDevice: (ip) {
          if (!mounted) return;

          setState(() {
            if (!_devices.contains(ip)) {
              _devices.add(ip);
              _devices.sort();
            }
          });
        },
      );

      if (!mounted) return;

      setState(() {
        _devices = {..._devices, ...devices}.toList()..sort();
        _completed = _total;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            'Could not scan the network. Check your Wi-Fi connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = _total == 0
        ? 0.0
        : (_completed / _total).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Local network devices',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Scan your local network for devices that respond to discovery probes.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isScanning ? null : _scanNetwork,
          icon: _isScanning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.radar),
          label: Text(
            _isScanning ? 'Scanning...' : 'Scan network',
          ),
        ),
        if (_isScanning) ...[
          const SizedBox(height: 20),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text(
            'Checking $_completed of $_total addresses '
            '(${(progress * 100).round()}%)',
          ),
          const SizedBox(height: 4),
          Text(
            '${_devices.length} responsive device(s) found so far',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: 20),
        if (_error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _error!,
                style: TextStyle(color: colors.error),
              ),
            ),
          ),
        if (!_isScanning && _error == null && _devices.isNotEmpty)
          Text(
            '${_devices.length} responsive device(s) found',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (!_isScanning &&
            _error == null &&
            _hasScanned &&
            _devices.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No responsive devices were found. '
                'Some devices may not respond to discovery probes.',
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
        const SizedBox(height: 8),
        ..._devices.map(
          (ip) => Card(
            child: ListTile(
              leading: const Icon(Icons.devices_outlined),
              title: const Text('Device'),
              subtitle: SelectableText(ip),
              trailing: Icon(
                Icons.circle,
                size: 10,
                color: colors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}


class NetworkPage extends StatelessWidget {
  const NetworkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderPage(
      icon: Icons.wifi_outlined,
      title: 'Network',
      description:
          'View connection details, monitor latency, '
          'and explore network performance.',
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderPage(
      icon: Icons.settings_outlined,
      title: 'Settings',
      description:
          'Configure application preferences, '
          'monitoring options, and supported router connections.',
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PlaceholderPage({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
