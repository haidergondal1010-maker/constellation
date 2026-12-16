import 'package:material_ui/material_ui.dart';

import '../../../../app/widgets.dart';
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
  DeviceHistoryEventType? _selectedFilter;
  String _dateFilter = 'all';
  DateTime? _customDate;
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

  List<DeviceHistoryEvent> get filteredEvents {
    return _events.where((event) {
      final matchesType =
          _selectedFilter == null || event.type == _selectedFilter;

      final matchesDate = _matchesDateFilter(event.timestamp);

      return matchesType && matchesDate;
    }).toList();
  }

  bool _matchesDateFilter(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final localTimestamp = timestamp.toLocal();
    final eventDate = DateTime(
      localTimestamp.year,
      localTimestamp.month,
      localTimestamp.day,
    );

    switch (_dateFilter) {
      case 'today':
        return eventDate == today;

      case 'yesterday':
        return eventDate == today.subtract(const Duration(days: 1));

      case '7days':
        return !eventDate.isBefore(today.subtract(const Duration(days: 6))) &&
            !eventDate.isAfter(today);

      case 'custom':
        if (_customDate == null) return false;

        final selectedDate = DateTime(
          _customDate!.year,
          _customDate!.month,
          _customDate!.day,
        );

        return eventDate == selectedDate;

      default:
        return true;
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

  Future<void> _deleteShownEvents() async {
    final eventsToDelete = filteredEvents;

    if (eventsToDelete.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete history?'),
        content: Text(
          'Delete all ${eventsToDelete.length} event(s) currently shown? '
          'Known devices will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final eventIds = eventsToDelete.map((event) => event.id).toSet();

    try {
      await _historyService.deleteEvents(eventIds);

      if (!mounted) return;

      setState(() {
        _events.removeWhere((event) => eventIds.contains(event.id));
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${eventIds.length} history event(s) deleted.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete history: $error')),
      );
    }
  }

  Future<void> _deleteSingleEvent(DeviceHistoryEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text(
          'This history event will be permanently deleted. '
          'The associated device will remain in Known Devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _historyService.deleteEvent(event.id);

      if (!mounted) return;

      setState(() {
        _events.removeWhere((item) => item.id == event.id);
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('History event deleted.')));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not delete event: $error')));
    }
  }

  Future<void> _deleteKnownDevice(DeviceHistoryRecord record) async {
    final deviceName = record.hostname?.isNotEmpty == true
        ? record.hostname!
        : record.ipAddress;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete device?'),
        content: Text(
          'Delete "$deviceName" from Known Devices? '
          'Its associated history events will also be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _historyService.deleteDeviceHistory(record.id);

      if (!mounted) return;

      setState(() {
        _records.removeWhere((item) => item.id == record.id);
        _events.removeWhere((event) => event.deviceId == record.id);
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"$deviceName" deleted.')));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete device: $error')),
      );
    }
  }

  Future<void> _deleteAllKnownDevices() async {
    if (_records.isEmpty) return;

    final deviceCount = _records.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete all known devices?'),
        content: Text(
          'This will permanently delete all $deviceCount known devices '
          'and their associated history events. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _historyService.deleteAllDevices();

      if (!mounted) return;

      setState(() {
        _records.clear();
        _events.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All known devices deleted.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete devices: $error')),
      );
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
                _detail(
                  'Status',
                  record.isPresent
                      ? 'Detected in last scan'
                      : 'Not detected in last scan',
                ),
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

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            IconBadge(icon),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presentCount = _records.where((record) => record.isPresent).length;
    final absentCount = _records.length - presentCount;
    final visibleEvents = filteredEvents;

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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Known devices',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _records.isEmpty
                            ? null
                            : _deleteAllKnownDevices,
                        icon: const Icon(Icons.delete_sweep_outlined),
                        label: const Text('Delete all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_records.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No known devices recorded yet.'),
                      ),
                    )
                  else
                    ..._records.map(
                      (record) => Card(
                        child: ListTile(
                          leading: IconBadge(
                            record.isPresent
                                ? Icons.devices
                                : Icons.devices_other,
                            color: record.isPresent
                                ? Theme.of(context).colorScheme.tertiary
                                : Theme.of(context).colorScheme.outline,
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
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Delete device',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _deleteKnownDevice(record),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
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

                  DropdownButtonFormField<DeviceHistoryEventType?>(
                    initialValue: _selectedFilter,
                    decoration: const InputDecoration(
                      labelText: 'Filter events',
                                          ),
                    items: const [
                      DropdownMenuItem(value: null, child: Text('All events')),
                      DropdownMenuItem(
                        value: DeviceHistoryEventType.newDevice,
                        child: Text('New devices'),
                      ),
                      DropdownMenuItem(
                        value: DeviceHistoryEventType.ipChanged,
                        child: Text('IP address changed'),
                      ),
                      DropdownMenuItem(
                        value: DeviceHistoryEventType.returned,
                        child: Text('Device returned'),
                      ),
                      DropdownMenuItem(
                        value: DeviceHistoryEventType.notDetected,
                        child: Text('Device not detected'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedFilter = value);
                    },
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _dateFilter,
                    decoration: const InputDecoration(
                      labelText: 'Filter by date',
                                          ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All dates')),
                      DropdownMenuItem(value: 'today', child: Text('Today')),
                      DropdownMenuItem(
                        value: 'yesterday',
                        child: Text('Yesterday'),
                      ),
                      DropdownMenuItem(
                        value: '7days',
                        child: Text('Last 7 days'),
                      ),
                      DropdownMenuItem(
                        value: 'custom',
                        child: Text('Choose a date'),
                      ),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;

                      if (value == 'custom') {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: _customDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );

                        if (pickedDate == null || !mounted) return;

                        setState(() {
                          _dateFilter = 'custom';
                          _customDate = pickedDate;
                        });
                      } else {
                        setState(() {
                          _dateFilter = value;
                          _customDate = null;
                        });
                      }
                    },
                  ),

                  if (_dateFilter == 'custom' && _customDate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Selected date: '
                        '${_customDate!.day}/${_customDate!.month}/${_customDate!.year}',
                      ),
                    ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${visibleEvents.length} event(s) shown',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: visibleEvents.isEmpty
                            ? null
                            : _deleteShownEvents,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete shown'),
                      ),
                    ],
                  ),

                  if (_events.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No network changes recorded yet.'),
                      ),
                    )
                  else if (visibleEvents.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No events match the selected filters.'),
                      ),
                    )
                  else
                    ...visibleEvents.map(
                      (event) => Card(
                        child: ListTile(
                          leading: IconBadge(_eventIcon(event.type)),
                          title: Text(_eventTitle(event.type)),
                          subtitle: Text(
                            '${event.hostname?.isNotEmpty == true ? event.hostname : event.ipAddress}\n'
                            '${event.type == DeviceHistoryEventType.ipChanged ? '${event.previousIpAddress ?? 'Unknown'} → ${event.ipAddress}\n' : ''}'
                            '${_formatDate(event.timestamp)}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: 'Delete event',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteSingleEvent(event),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
