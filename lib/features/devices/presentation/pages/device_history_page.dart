
import 'package:flutter/material.dart';

import '../../data/services/device_history_service.dart';
import '../../domain/models/device_history_event.dart';
import '../../domain/models/device_history_record.dart';

class DeviceHistoryPage extends StatefulWidget {
  const DeviceHistoryPage({super.key});

  @override
  State<DeviceHistoryPage> createState() => _DeviceHistoryPageState();
}

class _DeviceHistoryPageState extends State<DeviceHistoryPage> {
  final DeviceHistoryService _historyService = DeviceHistoryService();

  List<DeviceHistoryRecord> _records = [];
  List<DeviceHistoryEvent> _events = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final records = await _historyService.loadRecords();
      final events = await _historyService.loadEvents();

      records.sort((a, b) => b.lastSeenAt.compareTo(a.lastSeenAt));
      events.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      if (!mounted) return;

      setState(() {
        _records = records;
        _events = events;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not load device history: $error';
        _isLoading = false;
      });
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '${local.day}/${local.month}/${local.year} at $hour:$minute';
  }

  String _eventTitle(DeviceHistoryEventType type) {
    switch (type) {
      case DeviceHistoryEventType.newDevice:
        return 'New device discovered';
      case DeviceHistoryEventType.ipChanged:
        return 'IP address changed';
      case DeviceHistoryEventType.returned:
        return 'Device detected again';
      case DeviceHistoryEventType.notDetected:
        return 'Device not detected';
    }
  }

  IconData _eventIcon(DeviceHistoryEventType type) {
    switch (type) {
      case DeviceHistoryEventType.newDevice:
        return Icons.add_circle_outline;
      case DeviceHistoryEventType.ipChanged:
        return Icons.swap_horiz;
      case DeviceHistoryEventType.returned:
        return Icons.wifi;
      case DeviceHistoryEventType.notDetected:
        return Icons.wifi_off;
    }
  }

  void _showDeviceDetails(DeviceHistoryRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  record.hostname?.isNotEmpty == true
                      ? record.hostname!
                      : record.ipAddress,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                _detail('Current IP', record.ipAddress),
                _detail('MAC address', record.macAddress ?? 'Unavailable'),
                _detail('Device type', record.deviceType.name),
                _detail('Status', record.isPresent
                    ? 'Detected in last scan'
                    : 'Not detected in last scan'),
                _detail('Times discovered', '${record.timesSeen}'),
                _detail('First seen', _formatDate(record.firstSeenAt)),
                _detail('Last seen', _formatDate(record.lastSeenAt)),
                const SizedBox(height: 12),
                Text(
                  'Previous IP addresses',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (record.previousIpAddresses.isEmpty)
                  const Text('No previous IP addresses recorded.')
                else
                  ...record.previousIpAddresses.map(
                    (ip) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.history),
                      title: Text(ip),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presentCount = _records.where((record) => record.isPresent).length;
    final absentCount = _records.length - presentCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device History'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _isLoading ? null : _loadHistory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _loadHistory,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _records.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No device history yet.\n'
                          'Scan your network to start recording discovered devices.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadHistory,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _summaryCard(
                                  'Total devices',
                                  '${_records.length}',
                                  Icons.devices,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _summaryCard(
                                  'Detected',
                                  '$presentCount',
                                  Icons.wifi,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _summaryCard(
                                  'Not detected',
                                  '$absentCount',
                                  Icons.wifi_off,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Known devices',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          ..._records.map(
                            (record) => Card(
                              child: ListTile(
                                leading: Icon(
                                  record.isPresent
                                      ? Icons.devices
                                      : Icons.devices_other,
                                ),
                                title: Text(
                                  record.hostname?.isNotEmpty == true
                                      ? record.hostname!
                                      : record.ipAddress,
                                ),
                                subtitle: Text(
                                  '${record.ipAddress}\n'
                                  '${record.timesSeen} discovery(s) · '
                                  '${record.isPresent ? 'Detected' : 'Not detected'}',
                                ),
                                isThreeLine: true,
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _showDeviceDetails(record),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Recent network changes',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          if (_events.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No network changes recorded yet.'),
                              ),
                            )
                          else
                            ..._events.take(50).map(
                              (event) => Card(
                                child: ListTile(
                                  leading: Icon(_eventIcon(event.type)),
                                  title: Text(_eventTitle(event.type)),
                                  subtitle: Text(
                                    '${event.hostname?.isNotEmpty == true ? event.hostname : event.ipAddress}\n'
                                    '${event.type == DeviceHistoryEventType.ipChanged ? '${event.previousIpAddress ?? 'Unknown'} → ${event.ipAddress}\n' : ''}'
                                    '${_formatDate(event.timestamp)}',
                                  ),
                                  isThreeLine: true,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}