import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/fitgo_models.dart';

class FitGoApiClient {
  FitGoApiClient({this.baseUrl = 'http://localhost:4000/api/v1'});

  final String baseUrl;

  Future<ApiHealthStatus> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiHealthStatus(
          online: decoded['status'] == 'ok',
          dbStatus: (decoded['dbStatus'] as String?) ?? 'unknown',
          redisStatus: (decoded['redisStatus'] as String?) ?? 'unknown',
        );
      }
    } catch (_) {
      // Graceful fallback when running standalone Flutter Web demo
    }
    return const ApiHealthStatus(
      online: false,
      dbStatus: 'offline (demo-fallback)',
      redisStatus: 'offline (demo-fallback)',
    );
  }
}
