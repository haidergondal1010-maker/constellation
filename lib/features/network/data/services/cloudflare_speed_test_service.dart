
import 'dart:convert';

import 'package:webview_flutter/webview_flutter.dart';
import 'package:material_ui/material_ui.dart';
class CloudflareSpeedTestService {
  late final WebViewController controller;

  final ValueNotifier<bool> isReady = ValueNotifier(false);

  final ValueNotifier<Map<String, dynamic>?> results =
      ValueNotifier(null);

  final ValueNotifier<String?> error = ValueNotifier(null);

  final ValueNotifier<String> status =
      ValueNotifier('Preparing Cloudflare Speed Test...');

  CloudflareSpeedTestService() {
    _initialize();
  }

  Future<void> _initialize() async {
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF));

    await controller.addJavaScriptChannel(
      'SpeedTestChannel',
      onMessageReceived: _handleMessage,
    );

    await controller.loadFlutterAsset(
      'assets/web/speedtest.html',
    );
  }

  void _handleMessage(JavaScriptMessage message) {
    try {
      final decoded = jsonDecode(message.message);

      if (decoded is! Map<String, dynamic>) return;

      final type = decoded['type'];
      final data = decoded['data'];

      switch (type) {
        case 'ready':
          isReady.value = true;
          status.value = 'Ready';
          break;

        case 'running':
          status.value = data['running']
              ? 'Testing connection...'
              : 'Test finished';
          break;

        case 'progress':
          status.value =
              'Measuring ${data['measurement']}...';
          break;

        case 'finished':
          results.value = Map<String, dynamic>.from(data);
          status.value = 'Test completed';
          break;

        case 'error':
          error.value = data['message']?.toString() ??
              'Cloudflare speed test failed.';
          status.value = 'Test failed';
          break;
      }
    } catch (e) {
      error.value = 'Could not read speed test results: $e';
    }
  }

  Future<void> startTest() async {
    if (!isReady.value) {
      error.value = 'Speed test is not ready yet.';
      return;
    }

    results.value = null;
    error.value = null;
    status.value = 'Starting test...';

    await controller.runJavaScript(
      'window.startCloudflareTest();',
    );
  }

  void dispose() {
    isReady.dispose();
    results.dispose();
    error.dispose();
    status.dispose();
  }
}
