import 'dart:async';
import 'dart:io';
import 'dart:math';

class SpeedTestResult {
  final double downloadMbps;
  final double uploadMbps;

  const SpeedTestResult({required this.downloadMbps, required this.uploadMbps});
}

class SpeedTestService {
  static const String _downloadUrl =
      'https://speed.cloudflare.com/__down?bytes=10000000';

  static const String _uploadUrl = 'https://speed.cloudflare.com/__up';

  Future<double> measureDownloadSpeed({
    void Function(double progress)? onProgress,
  }) async {
    final client = HttpClient();
    final stopwatch = Stopwatch()..start();
    var receivedBytes = 0;

    try {
      final request = await client.getUrl(Uri.parse(_downloadUrl));
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');

      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Download server returned ${response.statusCode}.');
      }

      final expectedBytes = response.contentLength > 0
          ? response.contentLength
          : 10000000;

      await for (final chunk in response) {
        receivedBytes += chunk.length;
        onProgress?.call(min(1.0, receivedBytes / expectedBytes));
      }

      stopwatch.stop();

      if (receivedBytes == 0 || stopwatch.elapsedMilliseconds == 0) {
        throw Exception('No download data received.');
      }

      return receivedBytes * 8 / stopwatch.elapsedMilliseconds / 1000;
    } finally {
      client.close(force: true);
    }
  }

  Future<double> measureUploadSpeed({
    void Function(double progress)? onProgress,
  }) async {
    final client = HttpClient();
    final random = Random();
    const dataSize = 2000000;
    final data = List<int>.generate(
      dataSize,
      (_) => random.nextInt(256),
      growable: false,
    );

    final stopwatch = Stopwatch()..start();

    try {
      final request = await client.postUrl(Uri.parse(_uploadUrl));
      request.headers.contentType = ContentType('application', 'octet-stream');
      request.contentLength = data.length;

      // Send the payload in chunks so progress can update.
      const chunkSize = 65536;

      for (var offset = 0; offset < data.length; offset += chunkSize) {
        final end = min(offset + chunkSize, data.length);
        request.add(data.sublist(offset, end));
        onProgress?.call(end / data.length);
      }

      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Upload server returned ${response.statusCode}.');
      }

      await response.drain<void>();
      stopwatch.stop();

      if (stopwatch.elapsedMilliseconds == 0) {
        throw Exception('Upload completed too quickly to measure.');
      }

      return data.length * 8 / stopwatch.elapsedMilliseconds / 1000;
    } finally {
      client.close(force: true);
    }
  }

  Future<SpeedTestResult> runTest({
    void Function(String stage, double progress)? onProgress,
  }) async {
    final download = await measureDownloadSpeed(
      onProgress: (progress) => onProgress?.call('download', progress),
    );

    final upload = await measureUploadSpeed(
      onProgress: (progress) => onProgress?.call('upload', progress),
    );

    return SpeedTestResult(downloadMbps: download, uploadMbps: upload);
  }
}
