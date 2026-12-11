import 'package:flutter/services.dart';

class MacAddressService {
  static const MethodChannel _channel = MethodChannel(
    'constellation/traffic_stats',
  );

  Future<Map<String, String>> getNeighborMacs() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getNeighborMacs',
      );

      if (result == null) return {};

      return result.map((ip, mac) => MapEntry(ip, mac.toString()));
    } on PlatformException {
      return {};
    } on MissingPluginException {
      return {};
    }
  }
}
