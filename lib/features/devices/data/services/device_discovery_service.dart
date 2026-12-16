import 'dart:async';
import 'dart:isolate';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../domain/models/device_type.dart';
import 'device_type_recognition_service.dart';
import '../../../network/data/services/network_info_service.dart';
import 'device_scan_worker.dart';
import 'mac_address_service.dart';

class DeviceDiscoveryService {
  final NetworkInfoService _networkInfoService = NetworkInfoService();
  final MacAddressService _macAddressService = MacAddressService();
  final DeviceTypeRecognitionService _typeRecognitionService =
      DeviceTypeRecognitionService();

  Future<Map<String, String>> getDiscoveredMacAddresses() async {
    return _macAddressService.getNeighborMacs();
  }

  Future<Map<String, String>> getDiscoveredHostnames(
    Iterable<String> ipAddresses,
  ) async {
    final ips = ipAddresses.toList();
    final names = <String, String>{};

    for (var i = 0; i < ips.length; i += 4) {
      await Future.wait(
        ips.skip(i).take(4).map((ip) async {
          try {
            final resolved = await InternetAddress(ip)
                .reverse()
                .timeout(const Duration(seconds: 4));
            final host = resolved.host.trim();
            if (host.isNotEmpty && host != ip) names[ip] = host;
          } catch (error) {
            debugPrint('No hostname for $ip: $error');
          }
        }),
      );
    }
    return names;
  }

  Future<Map<String, DeviceTypeResult>> recognizeDiscoveredDevices(
    List<String> devices, {
    Map<String, String>? hostnames,
    Map<String, String>? macAddresses,
  }) async {
    final resolvedMacAddresses =
        macAddresses ?? await getDiscoveredMacAddresses();

    final resolvedHostnames =
        hostnames ?? await getDiscoveredHostnames(devices);

    final gatewayIp = await _networkInfoService.getWifiGatewayIP();

    return {
      for (final ip in devices)
        ip: _typeRecognitionService.recognize(
          ipAddress: ip,
          gatewayIp: gatewayIp,
          hostname: resolvedHostnames[ip],
          macAddress: resolvedMacAddresses[ip],
        ),
    };
  }

  /// Returns the first three octets for an IPv4 address (for example,
  /// 192.168.1.25 -> 192.168.1), or null when [ipAddress] is not valid IPv4.
  static String? subnetPrefixForIpv4(String? ipAddress) {
    if (ipAddress == null) return null;

    final octets = ipAddress.split('.');
    if (octets.length != 4) return null;

    for (final octet in octets) {
      if (!RegExp(r'^\d{1,3}$').hasMatch(octet)) return null;
      final value = int.tryParse(octet);
      if (value == null || value < 0 || value > 255) return null;
    }

    return octets.take(3).join('.');
  }

  Future<List<String>> discoverDevices({
    int concurrency = 32,
    void Function(int completed, int total)? onProgress,
    void Function(String ip)? onDevice,
  }) async {
    final localIp = await _networkInfoService.getWifiIP();
    final subnet = subnetPrefixForIpv4(localIp);

    if (localIp == null || subnet == null) {
      throw Exception(
        'Could not read a valid IPv4 Wi-Fi address. '
        'Connect the phone to the same Wi-Fi network as the computer '
        'and try again.',
      );
    }

    final receivePort = ReceivePort();
    final completer = Completer<List<String>>();
    Isolate? worker;
    StreamSubscription<dynamic>? subscription;

    void finishWithError(Object error) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
      receivePort.close();
      unawaited(subscription?.cancel());
      worker?.kill(priority: Isolate.immediate);
    }

    subscription = receivePort.listen((message) {
      // Isolate error notifications arrive as a List; exit notifications
      // arrive as null. Convert either into a useful Future error instead
      // of leaving the scan waiting forever.
      if (message == null) {
        finishWithError(Exception('The device scanner stopped unexpectedly.'));
        return;
      }

      if (message is List) {
        final details = message.isNotEmpty
            ? message.first
            : 'Unknown isolate error';
        finishWithError(Exception('The device scanner failed: $details'));
        return;
      }

      if (message is SendPort) {
        message.send({
          'subnet': subnet,
          'localIp': localIp,
          'concurrency': concurrency.clamp(1, 32).toInt(),
        });
        return;
      }

      if (message is! Map) return;

      switch (message['type']) {
        case 'progress':
          onProgress?.call(
            message['completed'] as int,
            message['total'] as int,
          );
          break;
        case 'device':
          onDevice?.call(message['ip'] as String);
          break;
        case 'done':
          if (!completer.isCompleted) {
            completer.complete(List<String>.from(message['devices'] as List));
          }
          receivePort.close();
          unawaited(subscription?.cancel());
          worker?.kill(priority: Isolate.immediate);
          break;
        case 'error':
          finishWithError(
            Exception(message['message'] ?? 'Network scan failed.'),
          );
          break;
      }
    });

    try {
      worker = await Isolate.spawn<SendPort>(
        deviceScanWorker,
        receivePort.sendPort,
        debugName: 'ConstellationDeviceScanner',
        onError: receivePort.sendPort,
        onExit: receivePort.sendPort,
      );

      // If the worker exits without sending a completion or error message,
      // the onExit notification is delivered as null.
      final result = await completer.future;
      return result;
    } catch (error) {
      finishWithError(error);
      rethrow;
    }
  }
}
