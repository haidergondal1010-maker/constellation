import 'dart:async';
import 'dart:isolate';

import 'package:dart_ping/dart_ping.dart';

@pragma('vm:entry-point')
void deviceScanWorker(SendPort mainSendPort) async {
  final commands = ReceivePort();
  mainSendPort.send(commands.sendPort);

  await for (final message in commands) {
    if (message is! Map) continue;

    try {
      final subnet = message['subnet'] as String;
      final localIp = message['localIp'] as String;
      final maxConcurrentPings =
          ((message['concurrency'] as int?) ?? 32).clamp(1, 32).toInt();

      const timeout = Duration(seconds: 1);
      var completed = 0;
      const total = 254;
      final devices = <String>{};

      for (var start = 1; start <= 254; start += maxConcurrentPings) {
        final end = (start + maxConcurrentPings - 1).clamp(1, 254);
        final batch = <Future<void>>[];

        for (var hostId = start; hostId <= end; hostId++) {
          final ip = '$subnet.$hostId';

          if (ip == localIp) {
            completed++;
            mainSendPort.send({
              'type': 'progress',
              'completed': completed,
              'total': total,
            });
            continue;
          }

          batch.add(_pingHost(ip, timeout).then((isActive) {
            if (isActive) {
              devices.add(ip);
              mainSendPort.send({
                'type': 'device',
                'ip': ip,
              });
            }

            completed++;
            mainSendPort.send({
              'type': 'progress',
              'completed': completed,
              'total': total,
            });
          }));
        }

        await Future.wait(batch);
      }

      final result = devices.toList()..sort();
      mainSendPort.send({
        'type': 'done',
        'devices': result,
      });
    } catch (error) {
      mainSendPort.send({
        'type': 'error',
        'message': error.toString(),
      });
    }
  }
}

Future<bool> _pingHost(String ip, Duration timeout) async {
  try {
    await for (final event in Ping(
      ip,
      count: 1,
      timeout: timeout.inSeconds,
    ).stream) {
      if (event is PingResponse) return true;
      if (event is PingError) return false;
    }
  } catch (_) {
    return false;
  }

  return false;
}
