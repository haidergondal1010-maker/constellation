import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets.dart';
import '../../data/services/device_preferences_service.dart';
import '../../data/services/device_scan_snapshot_service.dart';
import '../../data/services/device_scan_service.dart';
import '../../domain/models/device_type.dart';
import '../../../network/domain/models/network_device.dart';
import '../widgets/device_topology_view.dart';
import 'device_history_page.dart';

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
          if (mounted && (completed % 8 == 0 || completed == total)) {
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
      padding: const EdgeInsets.all(20),
      children: [
        const PageHeader(
          'Local network devices',
          subtitle:
              'Devices appear when they are on this Wi-Fi and reply to ping.',
        ),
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

            final theme = Theme.of(context);

            return Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(
                      _deviceTypeIcon(
                        _deviceTypes[ip]?.type ?? DeviceType.unknown,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label == null || label.isEmpty ? 'Device' : label,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(_deviceTypes[ip]?.displayName ?? 'Unknown'),
                          const SizedBox(height: 8),
                          SelectableText(ip, style: theme.textTheme.titleSmall),
                          SelectableText(
                            'Hostname: ${_hostnames[ip] ?? 'Unavailable'}\n'
                            'MAC: ${_macAddresses[ip] ?? (_isScanning ? 'Fetching...' : 'Unavailable')}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        IconButton(
                          tooltip: settings.isFavorite
                              ? 'Remove from favorites'
                              : 'Add to favorites',
                          onPressed: () => _updateSettings(
                            ip,
                            favorite: !settings.isFavorite,
                          ),
                          icon: Icon(
                            settings.isFavorite
                                ? Icons.star
                                : Icons.star_border,
                            color: settings.isFavorite
                                ? colors.secondary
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
