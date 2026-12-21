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

const String _defaultFitGoApiUrl = String.fromEnvironment(
  'FITGO_API_URL',
  defaultValue: 'http://localhost:4000/api/v1',
);

class FitGoApiClient {
  FitGoApiClient({this.baseUrl = _defaultFitGoApiUrl});

  final String baseUrl;
  String? _accessToken;

  bool get hasAccessToken => _accessToken != null && _accessToken!.isNotEmpty;
  String? get accessToken => _accessToken;

  void setAccessToken(String? token) {
    _accessToken = (token != null && token.isNotEmpty) ? token : null;
  }

  void clearAccessToken() {
    _accessToken = null;
  }

  ({String? code, String message}) _extractErrorInfo(
    int statusCode,
    String body,
  ) {
    String? errorCode;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['code'] is String) {
          errorCode = decoded['code'] as String;
        }
        final rawMsg = decoded['message'];
        if (rawMsg is String && rawMsg.trim().isNotEmpty) {
          return (code: errorCode, message: rawMsg);
        }
        if (rawMsg is List && rawMsg.isNotEmpty) {
          return (code: errorCode, message: rawMsg.first.toString());
        }
      }
    } catch (_) {}

    final fallback = switch (statusCode) {
      400 => 'Dữ liệu gửi lên chưa hợp lệ.',
      401 => 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.',
      403 => 'Tài khoản không có quyền thực hiện thao tác này.',
      404 => 'Không tìm thấy dữ liệu yêu cầu.',
      409 => 'Dữ liệu đã tồn tại hoặc mã kích hoạt đã được sử dụng.',
      429 => 'Bạn thao tác quá nhanh, vui lòng đợi một phút rồi thử lại.',
      _ => 'Máy chủ phản hồi lỗi ($statusCode).',
    };
    return (code: errorCode, message: fallback);
  }

  Future<ApiActionResult<Map<String, dynamic>>> _sendJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (authenticated && hasAccessToken)
        'Authorization': 'Bearer $_accessToken',
    };

    try {
      late http.Response response;
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await http
              .post(
                uri,
                headers: headers,
                body: body != null ? jsonEncode(body) : null,
              )
              .timeout(timeout);
          break;
        case 'PATCH':
          response = await http
              .patch(
                uri,
                headers: headers,
                body: body != null ? jsonEncode(body) : null,
              )
              .timeout(timeout);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers).timeout(timeout);
          break;
        default:
          throw UnsupportedError('Unsupported HTTP method $method');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = response.body.isNotEmpty
            ? jsonDecode(response.body) as Map<String, dynamic>
            : <String, dynamic>{};
        return ApiActionResult(
          success: true,
          data: decoded,
          statusCode: response.statusCode,
        );
      }

      final errInfo = _extractErrorInfo(response.statusCode, response.body);
      return ApiActionResult(
        success: false,
        statusCode: response.statusCode,
        errorCode: errInfo.code,
        errorMessage: errInfo.message,
      );
    } catch (_) {
      return const ApiActionResult(
        success: false,
        statusCode: 0,
        errorMessage:
            'Không thể kết nối tới FitGo Backend (:4000). Vui lòng kiểm tra máy chủ.',
      );
    }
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
    } catch (_) {}
    return const ApiHealthStatus(
      online: false,
      dbStatus: 'offline',
      redisStatus: 'fallback_mode',
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> login(
    String email,
    String password,
  ) async {
    final res = await _sendJson(
      'POST',
      '/auth/login',
      authenticated: false,
      body: {
        'email': email.trim(),
        'password': password,
      },
    );
    if (res.success && res.data != null) {
      final token = res.data!['accessToken'] as String?;
      if (token != null && token.isNotEmpty) {
        _accessToken = token;
      }
    }
    return res;
  }

  Future<ApiActionResult<Map<String, dynamic>>> register({
    required String email,
    required String password,
    required String fullName,
    bool medicalDisclaimerAccepted = true,
    String? fitnessGoal,
    String? experienceLevel,
    int? sessionsPerWeek,
  }) async {
    final res = await _sendJson(
      'POST',
      '/auth/register',
      authenticated: false,
      body: {
        'email': email.trim(),
        'password': password,
        'fullName': fullName.trim(),
        'medicalDisclaimerAccepted': medicalDisclaimerAccepted,
        if (fitnessGoal != null && fitnessGoal.trim().isNotEmpty)
          'fitnessGoal': fitnessGoal.trim(),
        'experienceLevel': ?experienceLevel,
        'sessionsPerWeek': ?sessionsPerWeek,
      },
    );
    if (res.success && res.data != null) {
      final token = res.data!['accessToken'] as String?;
      if (token != null && token.isNotEmpty) {
        _accessToken = token;
      }
    }
    return res;
  }

  Future<Map<String, dynamic>?> loginDemoMember() async {
    final res = await login('member@fitgo.vn', 'FitGo@2026');
    return res.success ? res.data : null;
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchMe() {
    return _sendJson('GET', '/auth/me');
  }

  Future<ApiActionResult<Map<String, dynamic>>> updateProfile({
    String? fullName,
    String? email,
    String? fitnessGoal,
    String? experienceLevel,
    int? sessionsPerWeek,
    int? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    bool? medicalDisclaimerAccepted,
    bool? privacyConsentAccepted,
  }) {
    return _sendJson(
      'PATCH',
      '/auth/profile',
      body: {
        'fullName': ?fullName,
        'email': ?email,
        'fitnessGoal': ?fitnessGoal,
        'experienceLevel': ?experienceLevel,
        'sessionsPerWeek': ?sessionsPerWeek,
        'heightCm': ?heightCm,
        'weightKg': ?weightKg,
        'age': ?age,
        'gender': ?gender,
        'medicalDisclaimerAccepted': ?medicalDisclaimerAccepted,
        'privacyConsentAccepted': ?privacyConsentAccepted,
      },
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> wipeMyData() {
    return _sendJson('DELETE', '/auth/me/data');
  }

  Future<ApiActionResult<Map<String, dynamic>>> activateGymCode(String code) {
    return _sendJson(
      'POST',
      '/b2b2c/activate',
      body: {'code': code.trim().toUpperCase()},
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchSubscriptionPlans() {
    return _sendJson('GET', '/subscriptions/plans', authenticated: false);
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchPlanComparison() {
    return _sendJson('GET', '/subscriptions/comparison', authenticated: false);
  }

  Future<ApiActionResult<Map<String, dynamic>>> bankSubscribe({
    required String bankName,
    required String accountNumber,
    required bool autoRenewConsent,
  }) {
    return _sendJson(
      'POST',
      '/subscriptions/bank-subscribe',
      body: {
        'bankName': bankName,
        'accountNumber': accountNumber,
        'autoRenewConsent': autoRenewConsent,
      },
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> cancelAutoRenew() {
    return _sendJson('POST', '/subscriptions/cancel-auto-renew');
  }

  Future<ApiActionResult<Map<String, dynamic>>> checkoutB2cMock({
    required String planCode,
    required String paymentProvider,
  }) {
    return _sendJson(
      'POST',
      '/subscriptions/checkout-mock',
      body: {
        'planCode': planCode,
        'paymentProvider': paymentProvider,
      },
    );
  }

  // Nutrition APIs (Premium-Gated)
  Future<ApiActionResult<Map<String, dynamic>>> fetchNutritionFoods() {
    return _sendJson('GET', '/nutrition/foods');
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchNutritionToday() {
    return _sendJson('GET', '/nutrition/today');
  }

  Future<ApiActionResult<Map<String, dynamic>>> logNutritionMeal({
    required String foodItemId,
    required int grams,
  }) {
    return _sendJson(
      'POST',
      '/nutrition/meals',
      body: {
        'foodItemId': foodItemId,
        'grams': grams,
      },
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> deleteNutritionMeal(
    String mealId,
  ) {
    return _sendJson(
      'DELETE',
      '/nutrition/meals/${Uri.encodeComponent(mealId)}',
    );
  }

  // Workouts APIs
  Future<ApiActionResult<Map<String, dynamic>>> fetchExercises() {
    return _sendJson('GET', '/workouts/exercises', authenticated: false);
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchTodayPlan() {
    return _sendJson('GET', '/workouts/today-plan');
  }

  Future<ApiActionResult<Map<String, dynamic>>> startWorkoutSession({
    required String exerciseCode,
    String? title,
  }) {
    return _sendJson(
      'POST',
      '/workouts/sessions/start',
      body: {
        'exerciseCode': exerciseCode,
        'title': ?title,
      },
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchWorkoutHistory() {
    return _sendJson('GET', '/workouts/history');
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchLeaderboard({
    String? gymPartnerId,
  }) {
    final q = gymPartnerId != null && gymPartnerId.isNotEmpty
        ? '?gymPartnerId=${Uri.encodeComponent(gymPartnerId)}'
        : '';
    return _sendJson('GET', '/workouts/leaderboard$q');
  }

  Future<Map<String, dynamic>?> fetchWalletSummary() async {
    if (!hasAccessToken) {
      final login = await loginDemoMember();
      if (login == null) return null;
    }

    var res = await _sendJson('GET', '/wallet');
    if (!res.success && res.statusCode == 401) {
      final login = await loginDemoMember();
      if (login == null) return null;
      res = await _sendJson('GET', '/wallet');
    }
    return res.success ? res.data : null;
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchWalletTransactions() {
    return _sendJson('GET', '/wallet/transactions');
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchVouchers({
    VoucherCategory? category,
  }) {
    final q = category != null ? '?category=${category.apiValue}' : '';
    return _sendJson('GET', '/vouchers$q', authenticated: false);
  }

  Future<ApiActionResult<Map<String, dynamic>>> previewVoucher(
    String voucherId,
  ) {
    return _sendJson(
      'POST',
      '/vouchers/${Uri.encodeComponent(voucherId)}/preview',
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> redeemVoucher(
    String voucherId,
  ) {
    return _sendJson(
      'POST',
      '/vouchers/${Uri.encodeComponent(voucherId)}/redeem',
    );
  }

  Future<ApiActionResult<Map<String, dynamic>>> fetchMyVouchers() {
    return _sendJson('GET', '/vouchers/my');
  }

  Future<ApiActionResult<Map<String, dynamic>>> resetDemoData() {
    return _sendJson(
      'POST',
      '/demo/reset',
      authenticated: false,
      timeout: const Duration(seconds: 8),
    );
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

    var res = await _sendJson(
      'POST',
      '/workouts/sessions',
      body: payload.toJson(),
      timeout: const Duration(seconds: 6),
    );

    if (!res.success && res.statusCode == 401) {
      final login = await loginDemoMember();
      if (login != null) {
        res = await _sendJson(
          'POST',
          '/workouts/sessions',
          body: payload.toJson(),
          timeout: const Duration(seconds: 6),
        );
      }
    }

    if (res.success && res.data != null) {
      return WorkoutApiResponse(success: true, data: res.data);
    }

    return WorkoutApiResponse(
      success: false,
      errorMessage: res.errorMessage ?? 'Máy chủ từ chối dữ liệu.',
    );
  }
}
