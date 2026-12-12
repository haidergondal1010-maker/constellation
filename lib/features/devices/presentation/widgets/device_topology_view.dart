import 'package:material_ui/material_ui.dart';

import '../../domain/models/device_type.dart';
import '../../../network/domain/models/network_device.dart';

class DeviceTopologyView extends StatelessWidget {
  final List<NetworkDevice> devices;
  final Map<String, DeviceTypeResult> deviceTypes;
  final String? gatewayIp;
  final String? localIp;
  final ValueChanged<NetworkDevice>? onDeviceTap;

  const DeviceTopologyView({
    super.key,
    required this.devices,
    required this.deviceTypes,
    required this.gatewayIp,
    required this.localIp,
    this.onDeviceTap,
  });

  IconData _iconFor(DeviceType type) {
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

  @override
  Widget build(BuildContext context) {
    if (gatewayIp == null || gatewayIp!.isEmpty) {
      return const Center(child: Text('Gateway information is unavailable.'));
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final clients = devices
        .where((device) => device.ipAddress != gatewayIp)
        .toList();

    final columns = MediaQuery.sizeOf(context).width < 600 ? 2 : 3;
    final rows = (clients.length / columns).ceil();

    const nodeWidth = 145.0;
    const nodeHeight = 112.0;
    const horizontalSpacing = 20.0;
    const verticalSpacing = 32.0;

    final canvasWidth = columns * nodeWidth + (columns + 1) * horizontalSpacing;

    final canvasHeight = 190.0 + rows * (nodeHeight + verticalSpacing) + 40.0;

    final gatewayCenter = Offset(canvasWidth / 2, 64);

    final positions = <Offset>[];

    for (var i = 0; i < clients.length; i++) {
      final row = i ~/ columns;
      final column = i % columns;

      final rowWidth = columns * nodeWidth + (columns - 1) * horizontalSpacing;

      final startX = (canvasWidth - rowWidth) / 2;

      positions.add(
        Offset(
          startX + column * (nodeWidth + horizontalSpacing),
          190 + row * (nodeHeight + verticalSpacing),
        ),
      );
    }

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 2.5,
      boundaryMargin: const EdgeInsets.all(100),
      child: SizedBox(
        width: canvasWidth,
        height: canvasHeight,
        child: Stack(
          children: [
            CustomPaint(
              size: Size(canvasWidth, canvasHeight),
              painter: _TopologyConnectionPainter(
                gatewayCenter: gatewayCenter,
                devicePositions: positions,
                nodeWidth: nodeWidth,
                nodeHeight: nodeHeight,
                color: colorScheme.outlineVariant,
              ),
            ),

            Positioned(
              left: gatewayCenter.dx - 65,
              top: 10,
              child: _GatewayNode(gatewayIp: gatewayIp!),
            ),

            for (var i = 0; i < clients.length; i++)
              Positioned(
                left: positions[i].dx,
                top: positions[i].dy,
                child: _DeviceNode(
                  device: clients[i],
                  type:
                      deviceTypes[clients[i].ipAddress]?.type ??
                      DeviceType.unknown,
                  icon: _iconFor(
                    deviceTypes[clients[i].ipAddress]?.type ??
                        DeviceType.unknown,
                  ),
                  isLocal: clients[i].ipAddress == localIp,
                  onTap: () => onDeviceTap?.call(clients[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GatewayNode extends StatelessWidget {
  final String gatewayIp;

  const _GatewayNode({required this.gatewayIp});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 130,
      height: 112,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.router, size: 30, color: colors.onPrimaryContainer),
          const SizedBox(height: 6),
          Text(
            'Gateway',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: colors.onPrimaryContainer,
            ),
          ),
          Text(
            gatewayIp,
            style: TextStyle(fontSize: 11, color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _DeviceNode extends StatelessWidget {
  final NetworkDevice device;
  final DeviceType type;
  final IconData icon;
  final bool isLocal;
  final VoidCallback? onTap;

  const _DeviceNode({
    required this.device,
    required this.type,
    required this.icon,
    required this.isLocal,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 145,
          height: 112,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isLocal ? colors.tertiaryContainer : colors.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isLocal ? colors.tertiary : colors.outlineVariant,
              width: isLocal ? 1.8 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 25,
                color: isLocal ? colors.onTertiaryContainer : colors.onSurface,
              ),
              const SizedBox(height: 5),
              Text(
                device.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              Text(
                device.ipAddress,
                style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
              ),
              if (isLocal)
                Text(
                  'This device',
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopologyConnectionPainter extends CustomPainter {
  final Offset gatewayCenter;
  final List<Offset> devicePositions;
  final double nodeWidth;
  final double nodeHeight;
  final Color color;

  const _TopologyConnectionPainter({
    required this.gatewayCenter,
    required this.devicePositions,
    required this.nodeWidth,
    required this.nodeHeight,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final gatewayBottom = Offset(gatewayCenter.dx, gatewayCenter.dy + 56);

    for (final position in devicePositions) {
      final deviceTop = Offset(position.dx + nodeWidth / 2, position.dy);

      final path = Path()
        ..moveTo(gatewayBottom.dx, gatewayBottom.dy)
        ..lineTo(gatewayBottom.dx, deviceTop.dy - 15)
        ..lineTo(deviceTop.dx, deviceTop.dy - 15)
        ..lineTo(deviceTop.dx, deviceTop.dy);

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopologyConnectionPainter oldDelegate) {
    return oldDelegate.gatewayCenter != gatewayCenter ||
        oldDelegate.devicePositions != devicePositions ||
        oldDelegate.color != color;
  }
}
