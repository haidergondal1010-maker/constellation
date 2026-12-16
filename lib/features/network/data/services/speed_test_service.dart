import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'dart:math';

class SpeedTestAlreadyRunningException implements Exception {
  const SpeedTestAlreadyRunningException();

  @override
  String toString() => 'A speed test is already running.';
}

class SpeedTestResult {
  final double downloadMbps;
  final double uploadMbps;

  const SpeedTestResult({required this.downloadMbps, required this.uploadMbps});
}

class SpeedTestService {
  static const String _downloadUrl =
      'https://speed.cloudflare.com/__down?bytes=10000000';

  static const String _uploadUrl = 'https://speed.cloudflare.com/__up';

  static const Duration _staleLockDuration = Duration(minutes: 10);

  Future<({File file, String token})> _acquireLock() async {
    final lockFile = File(
      '${Directory.systemTemp.path}/constellation_speed_test.lock',
    );

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        // Exclusive creation is atomic across competing execution contexts.
        await lockFile.create(exclusive: true);

        final token =
            '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

        await lockFile.writeAsString(token, flush: true);

        return (file: lockFile, token: token);
      } on FileSystemException {
        if (!await lockFile.exists()) {
          rethrow;
        }

        final stat = await lockFile.stat();
        final lockAge = DateTime.now().difference(stat.modified);

        if (lockAge > _staleLockDuration) {
          // Recover a lock left behind by a terminated execution.
          await lockFile.delete();
          continue;
        }

        throw const SpeedTestAlreadyRunningException();
      }
    }

    throw const SpeedTestAlreadyRunningException();
  }

  Future<void> _releaseLock(({File file, String token}) lock) async {
    try {
      if (await lock.file.exists()) {
        final currentToken = await lock.file.readAsString();

        // Never delete a lock acquired by another execution.
        if (currentToken == lock.token) {
          await lock.file.delete();
        }
      }
    } catch (_) {
      // A later execution can recover an abandoned lock.
    }
  }

  Future<double> measureDownloadSpeed({
    void Function(double progress)? onProgress,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 20);

    final stopwatch = Stopwatch()..start();
    var receivedBytes = 0;

    try {
      final request = await client.getUrl(Uri.parse(_downloadUrl));
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');

      final response = await request.close().timeout(
        const Duration(seconds: 90),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Download server returned ${response.statusCode}.');
      }

      final expectedBytes = response.contentLength > 0
          ? response.contentLength
          : 10000000;

      await for (final chunk in response.timeout(const Duration(seconds: 90))) {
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
    client.connectionTimeout = const Duration(seconds: 20);

    final random = Random();
    const dataSize = 2000000;

    final block = Uint8List.fromList(
      List.generate(65536, (_) => random.nextInt(256)),
    );

    final stopwatch = Stopwatch()..start();

    try {
      final request = await client.postUrl(Uri.parse(_uploadUrl));

      request.headers.contentType = ContentType('application', 'octet-stream');

      request.contentLength = dataSize;

      const chunkSize = 65536;

      for (var offset = 0; offset < dataSize; offset += chunkSize) {
        final end = min(offset + chunkSize, dataSize);
        request.add(Uint8List.sublistView(block, 0, end - offset));
        onProgress?.call(end / dataSize);
      }

      final response = await request.close().timeout(
        const Duration(seconds: 90),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Upload server returned ${response.statusCode}.');
      }

      await response.drain<void>().timeout(const Duration(seconds: 90));

      stopwatch.stop();

      if (stopwatch.elapsedMilliseconds == 0) {
        throw Exception('Upload completed too quickly to measure.');
      }

      return dataSize * 8 / stopwatch.elapsedMilliseconds / 1000;
    } finally {
      client.close(force: true);
    }
  }

  Future<SpeedTestResult> runTest({
    void Function(String stage, double progress)? onProgress,
  }) async {
    final lock = await _acquireLock();

    try {
      final download = await measureDownloadSpeed(
        onProgress: (progress) {
          onProgress?.call('download', progress);
        },
      );

      final upload = await measureUploadSpeed(
        onProgress: (progress) {
          onProgress?.call('upload', progress);
        },
      );

      return SpeedTestResult(downloadMbps: download, uploadMbps: upload);
    } finally {
      await _releaseLock(lock);
    }
  }
}
