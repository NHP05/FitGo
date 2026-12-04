import 'dart:convert';
import 'package:http/http.dart' as http;
import '../ai/workout_session_tracker.dart';
import '../models/fitgo_models.dart';

class WorkoutApiResponse {
  const WorkoutApiResponse({
    required this.success,
    this.data,
    this.errorMessage,
  });

  final bool success;
  final Map<String, dynamic>? data;
  final String? errorMessage;
}

class FitGoApiClient {
  FitGoApiClient({this.baseUrl = 'http://localhost:4000/api/v1'});

  final String baseUrl;
  String? _accessToken;

  bool get hasAccessToken => _accessToken != null && _accessToken!.isNotEmpty;

  void clearAccessToken() {
    _accessToken = null;
  }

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

  Future<Map<String, dynamic>?> loginDemoMember() async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(const {
              'email': 'member@fitgo.vn',
              'password': 'FitGo@2026',
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final token = decoded['accessToken'] as String?;
        if (token != null && token.isNotEmpty) {
          _accessToken = token;
          return decoded;
        }
      }
    } catch (_) {
      // Backend unreachable; caller handles offline fallback
    }
    return null;
  }

  Future<Map<String, dynamic>?> fetchWalletSummary() async {
    if (!hasAccessToken) {
      final login = await loginDemoMember();
      if (login == null) return null;
    }

    try {
      var response = await http
          .get(
            Uri.parse('$baseUrl/wallet'),
            headers: {
              'Authorization': 'Bearer $_accessToken',
            },
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 401) {
        final login = await loginDemoMember();
        if (login == null) return null;
        response = await http
            .get(
              Uri.parse('$baseUrl/wallet'),
              headers: {
                'Authorization': 'Bearer $_accessToken',
              },
            )
            .timeout(const Duration(seconds: 4));
      }

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      // Offline fallback
    }
    return null;
  }

  Future<WorkoutApiResponse> submitWorkoutSession(
    WorkoutSessionPayload payload,
  ) async {
    if (!hasAccessToken) {
      final login = await loginDemoMember();
      if (login == null) {
        return const WorkoutApiResponse(
          success: false,
          errorMessage: 'Không thể kết nối máy chủ để xác thực tài khoản.',
        );
      }
    }

    final bodyJson = jsonEncode(payload.toJson());

    Future<http.Response> sendPost() {
      return http
          .post(
            Uri.parse('$baseUrl/workouts/sessions'),
            headers: {
              'Authorization': 'Bearer $_accessToken',
              'Content-Type': 'application/json',
            },
            body: bodyJson,
          )
          .timeout(const Duration(seconds: 6));
    }

    try {
      var response = await sendPost();

      if (response.statusCode == 401) {
        final login = await loginDemoMember();
        if (login != null) {
          response = await sendPost();
        }
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return WorkoutApiResponse(success: true, data: decoded);
      }

      String? serverMessage;
      try {
        final decodedErr = jsonDecode(response.body);
        if (decodedErr is Map<String, dynamic>) {
          final rawMsg = decodedErr['message'];
          if (rawMsg is String) {
            serverMessage = rawMsg;
          } else if (rawMsg is List && rawMsg.isNotEmpty) {
            serverMessage = rawMsg.first.toString();
          }
        }
      } catch (_) {}

      return WorkoutApiResponse(
        success: false,
        errorMessage: serverMessage ?? 'Máy chủ từ chối dữ liệu (${response.statusCode}).',
      );
    } catch (_) {
      return const WorkoutApiResponse(
        success: false,
        errorMessage: 'Máy chủ đang ngoại tuyến, chuyển sang lưu cục bộ.',
      );
    }
  }
}
