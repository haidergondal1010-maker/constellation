import 'package:http/http.dart' as http;

class LatencyService {
  Future<int?> measureLatency() async {
    final stopwatch = Stopwatch()..start();

    try {
      final response = await http
          .get(Uri.parse('https://connectivitycheck.gstatic.com/generate_204'))
          .timeout(const Duration(seconds: 5));

      stopwatch.stop();

      if (response.statusCode == 204) {
        return stopwatch.elapsedMilliseconds;
      }

      return null;
    } catch (_) {
      stopwatch.stop();
      return null;
    }
  }
}
