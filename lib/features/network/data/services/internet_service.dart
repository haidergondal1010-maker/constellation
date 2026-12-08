import 'package:http/http.dart' as http;

class InternetService {
  Future<bool> isInternetAvailable() async {
    try {
      final response = await http
          .get(Uri.parse('https://connectivitycheck.gstatic.com/generate_204'))
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 204;
    } catch (_) {
      return false;
    }
  }
}
