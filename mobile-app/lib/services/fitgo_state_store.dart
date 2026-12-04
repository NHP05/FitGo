import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import '../ai/exercise_analyzers.dart';
import '../ai/workout_session_tracker.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import 'api_client.dart';

class FitGoStateStore extends ChangeNotifier {
  FitGoStateStore({FitGoApiClient? apiClient})
      : _apiClient = apiClient ?? FitGoApiClient() {
    if (kIsWeb && Uri.base.queryParameters['mode'] == 'lowfi') {
      isWireframeMode = true;
    }
    _resetInternal(notify: false);
    refreshHealth();
  }

  final FitGoApiClient _apiClient;

  late UserProfile profile;
  late MembershipStatus membership;
  late int fitPoints;
  late int dailyEarnedPoints;
  late int dailyCap;
  late int streakDays;
  late int currentCalories;
  late int currentProtein;
  late int currentCarbs;
  late int currentFat;
  late bool mealLogged;

  late List<ExerciseItem> exercises;
  late List<B2cPlanOption> b2cPlans;
  late List<VoucherItem> vouchers;
  late List<LeaderboardEntry> leaderboardEntries;
  late String leaderboardGymName;
  late String leaderboardSource;
  late List<WalletTransactionItem> walletTransactions;

  late bool isSamplePlan;
  late String todayPlanTitle;

  late ExerciseItem selectedExercise;
  late int repCount;
  late int sessionPoints;
  late AiPoseMode aiMode;
  late bool soundEnabled;
  late bool isDemoAuthConnected;
  late bool isAuthenticated;

  late bool isSubmittingWorkout;
  late bool isAuthBusy;
  late bool isActivatingCode;
  late bool isCheckingOutB2c;
  late bool isSavingProfile;
  late bool isRedeemingVoucher;
  late bool isResettingDemo;
  late bool isLoadingLeaderboard;
  late bool isLoadingVouchers;

  late AiFeedback aiFeedback;
  late List<RedeemedVoucher> redeemedVouchers;
  late bool medicalDisclaimerAccepted;
  bool isWireframeMode = false;
  ApiHealthStatus apiHealth = const ApiHealthStatus(
    online: false,
    dbStatus: 'đang kiểm tra…',
    redisStatus: 'đang kiểm tra…',
  );

  bool get isSimulationMode => aiMode == AiPoseMode.simulation;

  void toggleWireframeMode() {
    isWireframeMode = !isWireframeMode;
    notifyListeners();
  }

  void setWireframeMode(bool enabled) {
    if (isWireframeMode == enabled) return;
    isWireframeMode = enabled;
    notifyListeners();
  }

  void _resetInternal({bool notify = true}) {
    profile = const UserProfile(
      email: 'member@fitgo.vn',
      fullName: 'Nguyễn Minh Khôi',
      goal: 'Giảm mỡ & Tăng cơ bền vững',
      experienceLevel: 'Người mới tập (0–3 tháng)',
      sessionsPerWeek: 3,
      profileCompleted: false,
      medicalDisclaimerAccepted: true,
      homeGymName: 'FitGym Q.10',
    );
    membership = const MembershipStatus(
      tier: MembershipTier.freemium,
      title: 'Freemium (Cơ bản)',
      badgeText: 'Giới hạn 2 bài AI/ngày',
      description:
          'Bạn đang dùng bản miễn phí. Nhập mã từ quầy lễ tân phòng gym đối tác (B2B2C) hoặc chọn gói cá nhân (B2C) bên dưới.',
      unlockedBenefits: [
        'Xem Lịch mẫu tân thủ theo khuyến nghị ACSM',
        'Giới hạn 2 lượt AI Pose/ngày',
      ],
    );
    fitPoints = FitGoSeedData.initialPoints;
    dailyEarnedPoints = FitGoSeedData.initialDailyEarned;
    dailyCap = FitGoSeedData.dailyPointsCap;
    streakDays = FitGoSeedData.initialStreakDays;
    currentCalories = 1450;
    currentProtein = 112;
    currentCarbs = 165;
    currentFat = 38;
    mealLogged = false;

    exercises = List<ExerciseItem>.from(FitGoSeedData.exercises);
    b2cPlans = List<B2cPlanOption>.from(FitGoSeedData.b2cPlans);
    vouchers = List<VoucherItem>.from(FitGoSeedData.vouchers);
    leaderboardEntries = [
      ...FitGoSeedData.baseLeaderboard,
      LeaderboardEntry(
        rank: 3,
        name: '${profile.fullName} (Bạn)',
        streakDays: streakDays,
        aiAccuracy: 95,
        points: fitPoints,
        isCurrentUser: true,
      ),
    ];
    leaderboardGymName = 'FitGym Q.10';
    leaderboardSource = 'offline';
    walletTransactions = const [];
    isSamplePlan = true;
    todayPlanTitle = 'Lịch mẫu tân thủ (Khuyến nghị ACSM)';

    selectedExercise = exercises.first;
    repCount = 0;
    sessionPoints = 0;
    aiMode = AiPoseMode.camera;
    soundEnabled = true;
    isDemoAuthConnected = _apiClient.hasAccessToken;
    isAuthenticated = _apiClient.hasAccessToken;

    isSubmittingWorkout = false;
    isAuthBusy = false;
    isActivatingCode = false;
    isCheckingOutB2c = false;
    isSavingProfile = false;
    isRedeemingVoucher = false;
    isResettingDemo = false;
    isLoadingLeaderboard = false;
    isLoadingVouchers = false;

    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Sẵn sàng tập ${selectedExercise.name}! Bật Camera AI hoặc chọn Video Mẫu để đếm rep tự động.',
      kneeAngleLabel: '175° (Chuẩn bị)',
      backAngleLabel: '172° (Thẳng)',
      accuracyPercent: 95,
    );
    redeemedVouchers = [];
    medicalDisclaimerAccepted = true;
    if (notify) {
      notifyListeners();
    }
  }

  static String mapExperienceLevelToLabel(String? apiLevel) {
    switch (apiLevel) {
      case 'INTERMEDIATE':
        return 'Trung cấp (3–12 tháng)';
      case 'ADVANCED':
        return 'Nâng cao (12+ tháng)';
      case 'BEGINNER':
      default:
        return 'Người mới tập (0–3 tháng)';
    }
  }

  static String mapExperienceLabelToApi(String label) {
    if (label.contains('Trung cấp')) return 'INTERMEDIATE';
    if (label.contains('Nâng cao')) return 'ADVANCED';
    return 'BEGINNER';
  }

  static String _formatDateLabel(String? iso) {
    if (iso == null || iso.isEmpty) return 'Gần đây';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$min';
  }

  static String _formatVndPrice(int amount) {
    final s = amount.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final revIdx = s.length - i;
      if (i > 0 && revIdx % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    buf.write('đ');
    return buf.toString();
  }

  MembershipStatus _buildMembershipStatus({
    required String? tierApi,
    required List<String> unlockedBenefits,
    String? gymName,
    String? activatedCode,
    String? expiresAtIso,
  }) {
    final expiresLabel =
        expiresAtIso != null ? _formatDateLabel(expiresAtIso) : null;
    if (tierApi == 'PREMIUM_B2B2C') {
      final gymLabel = gymName ?? profile.homeGymName ?? 'Phòng Gym Đối tác';
      return MembershipStatus(
        tier: MembershipTier.b2b2cGym,
        title: 'FitGo Premium B2B2C',
        badgeText: 'Tài trợ bởi $gymLabel',
        description:
            'Phòng gym đối tác đã tài trợ toàn bộ đặc quyền FitGo Premium cho bạn.',
        partnerGymName: gymLabel,
        activatedCode: activatedCode,
        expiresAtLabel: expiresLabel,
        unlockedBenefits: unlockedBenefits.isNotEmpty
            ? unlockedBenefits
            : const [
                'Không giới hạn AI Pose phân tích 33 điểm khớp (MediaPipe Edge AI)',
                'Mở khóa toàn bộ lộ trình cá nhân hóa theo khuyến nghị ACSM',
                'Thực đơn Macro món Việt tự động điều chỉnh theo buổi tập',
                'Nhân đôi (x2) tốc độ tích lũy FitPoints đổi quà Reward Hub',
              ],
      );
    }
    if (tierApi == 'PREMIUM_B2C') {
      return MembershipStatus(
        tier: MembershipTier.b2cPersonal,
        title: 'FitGo Premium Cá nhân (B2C)',
        badgeText: 'Gói Cá nhân Active',
        description:
            'Bạn đang sử dụng đặc quyền FitGo Premium Cá nhân với x2 FitPoints mỗi ngày.',
        expiresAtLabel: expiresLabel,
        unlockedBenefits: unlockedBenefits.isNotEmpty
            ? unlockedBenefits
            : const [
                'Không giới hạn AI Pose sửa tư thế thời gian thực',
                'Thực đơn Macro & Calo bản địa hóa theo mục tiêu',
                'Nhân đôi (x2) tốc độ tích lũy FitPoints mỗi ngày',
              ],
      );
    }
    return MembershipStatus(
      tier: MembershipTier.freemium,
      title: 'Freemium (Cơ bản)',
      badgeText: 'Giới hạn 2 bài AI/ngày',
      description:
          'Bạn đang dùng bản miễn phí. Nhập mã từ quầy lễ tân phòng gym đối tác (B2B2C) hoặc chọn gói cá nhân (B2C) bên dưới.',
      unlockedBenefits: unlockedBenefits.isNotEmpty
          ? unlockedBenefits
          : const [
              'Xem Lịch mẫu tân thủ theo khuyến nghị ACSM',
              'Giới hạn 2 lượt AI Pose/ngày',
            ],
    );
  }

  void _applyUserPayload(
    Map<String, dynamic> userMap, {
    Map<String, dynamic>? homeGymMap,
    List<String>? benefits,
    String? activatedCode,
  }) {
    final gymName = (homeGymMap?['name'] as String?) ?? profile.homeGymName;
    profile = UserProfile(
      email: (userMap['email'] as String?) ?? profile.email,
      fullName: (userMap['fullName'] as String?) ?? profile.fullName,
      goal: (userMap['fitnessGoal'] as String?) ?? profile.goal,
      experienceLevel: mapExperienceLevelToLabel(
        userMap['experienceLevel'] as String?,
      ),
      sessionsPerWeek:
          (userMap['sessionsPerWeek'] as num?)?.toInt() ?? profile.sessionsPerWeek,
      profileCompleted:
          (userMap['profileCompleted'] as bool?) ?? profile.profileCompleted,
      medicalDisclaimerAccepted:
          (userMap['medicalDisclaimerAccepted'] as bool?) ??
              profile.medicalDisclaimerAccepted,
      homeGymName: gymName,
    );
    medicalDisclaimerAccepted = profile.medicalDisclaimerAccepted;
    streakDays = (userMap['streakDays'] as num?)?.toInt() ?? streakDays;
    isSamplePlan = !profile.profileCompleted;

    final tierApi = userMap['membershipTier'] as String?;
    membership = _buildMembershipStatus(
      tierApi: tierApi,
      unlockedBenefits: benefits ?? const [],
      gymName: gymName,
      activatedCode: activatedCode ?? membership.activatedCode,
      expiresAtIso: userMap['membershipExpiresAt'] as String?,
    );
  }

  void _applyWalletPayload(Map<String, dynamic>? walletMap) {
    if (walletMap == null) return;
    fitPoints =
        (walletMap['balanceFitPoints'] as num?)?.toInt() ?? fitPoints;
    dailyEarnedPoints =
        (walletMap['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
    dailyCap = (walletMap['dailyCap'] as num?)?.toInt() ?? dailyCap;
  }

  ExerciseItem _parseExercise(Map<String, dynamic> raw, int index) {
    final code = (raw['code'] as String?) ?? 'SQUAT';
    return ExerciseItem(
      id: (raw['id'] as String?) ?? code.toLowerCase(),
      exerciseCode: code,
      orderLabel: (index + 1).toString().padLeft(2, '0'),
      name: (raw['name'] as String?) ?? code,
      targetMuscles: (raw['targetMuscles'] as String?) ?? '',
      prescription: (raw['prescription'] as String?) ?? '3 hiệp',
      targetReps: (raw['targetReps'] as num?)?.toInt() ?? 12,
      pointsPerRep: (raw['pointsPerRep'] as num?)?.toInt() ?? 10,
      guideSummary: (raw['guideSummary'] as String?) ?? '',
      safetyNote: (raw['safetyNote'] as String?) ?? '',
      isHoldExercise: code == 'PLANK',
    );
  }

  VoucherItem _parseVoucher(Map<String, dynamic> raw) {
    return VoucherItem(
      id: (raw['id'] as String?) ?? '',
      code: (raw['code'] as String?) ?? '',
      brand: (raw['partnerName'] as String?) ?? '',
      category: VoucherCategoryLabel.fromApi(raw['category'] as String?),
      title: (raw['title'] as String?) ?? '',
      subtitle: (raw['description'] as String?) ?? '',
      costPoints: (raw['costFitPoints'] as num?)?.toInt() ?? 0,
      stock: (raw['stock'] as num?)?.toInt() ?? 0,
      discountLabel: raw['discountLabel'] as String?,
    );
  }

  void resetDemo() {
    _apiClient.clearAccessToken();
    _resetInternal(notify: true);
    refreshHealth();
  }

  Future<ApiActionResult<void>> resetDemoRemote() async {
    if (isResettingDemo) {
      return const ApiActionResult(success: false, errorMessage: 'Đang đặt lại…');
    }
    isResettingDemo = true;
    notifyListeners();

    try {
      final resetRes = await _apiClient.resetDemoData();
      if (!resetRes.success) {
        return ApiActionResult(
          success: false,
          statusCode: resetRes.statusCode,
          errorMessage: resetRes.errorMessage,
        );
      }

      _apiClient.clearAccessToken();
      _resetInternal(notify: false);

      final loginRes = await _apiClient.login('member@fitgo.vn', 'FitGo@2026');
      if (loginRes.success) {
        await hydrateAuthenticatedSession(notify: false);
      }
      apiHealth = await _apiClient.checkHealth();
      return const ApiActionResult(success: true);
    } finally {
      isResettingDemo = false;
      notifyListeners();
    }
  }

  Future<void> refreshHealth() async {
    apiHealth = await _apiClient.checkHealth();
    if (apiHealth.online) {
      if (!isAuthenticated) {
        await ensureDemoMemberConnected(notify: false);
      } else {
        await hydrateAuthenticatedSession(notify: false);
      }
    } else {
      await loadPublicCatalogs(notify: false);
    }
    notifyListeners();
  }

  Future<bool> ensureDemoMemberConnected({bool notify = true}) async {
    final loginData = await _apiClient.loginDemoMember();
    if (loginData == null) {
      isDemoAuthConnected = false;
      isAuthenticated = false;
      if (notify) notifyListeners();
      return false;
    }

    isDemoAuthConnected = true;
    isAuthenticated = true;
    await hydrateAuthenticatedSession(notify: notify);
    return true;
  }

  Future<ApiActionResult<void>> loginWithCredentials(
    String email,
    String password,
  ) async {
    isAuthBusy = true;
    notifyListeners();
    try {
      final res = await _apiClient.login(email, password);
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage,
        );
      }
      isAuthenticated = true;
      isDemoAuthConnected = true;
      await hydrateAuthenticatedSession(notify: false);
      return const ApiActionResult(success: true);
    } finally {
      isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<void>> registerMember({
    required String email,
    required String password,
    required String fullName,
    bool medicalDisclaimerAccepted = true,
  }) async {
    isAuthBusy = true;
    notifyListeners();
    try {
      final res = await _apiClient.register(
        email: email,
        password: password,
        fullName: fullName,
        medicalDisclaimerAccepted: medicalDisclaimerAccepted,
      );
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage,
        );
      }
      isAuthenticated = true;
      isDemoAuthConnected = true;
      await hydrateAuthenticatedSession(notify: false);
      return const ApiActionResult(success: true);
    } finally {
      isAuthBusy = false;
      notifyListeners();
    }
  }

  void logout() {
    _apiClient.clearAccessToken();
    isAuthenticated = false;
    isDemoAuthConnected = false;
    redeemedVouchers = [];
    walletTransactions = const [];
    notifyListeners();
  }

  Future<void> loadPublicCatalogs({bool notify = true}) async {
    final results = await Future.wait([
      _apiClient.fetchSubscriptionPlans(),
      _apiClient.fetchExercises(),
      _apiClient.fetchVouchers(),
    ]);

    final plansRes = results[0];
    if (plansRes.success && plansRes.data != null) {
      final rawPlans = plansRes.data!['plans'] as List<dynamic>?;
      if (rawPlans != null && rawPlans.isNotEmpty) {
        b2cPlans = rawPlans.map((item) {
          final m = item as Map<String, dynamic>;
          final code = (m['planCode'] as String?) ?? 'MONTHLY_79K';
          final amount = (m['amountVnd'] as num?)?.toInt() ?? 79000;
          return B2cPlanOption(
            id: code,
            planCode: code,
            name: (m['name'] as String?) ?? code,
            priceText: (m['priceText'] as String?) ?? _formatVndPrice(amount),
            periodText: (m['periodLabel'] as String?) ?? '',
            highlightNote: (m['highlightNote'] as String?) ?? '',
            amountVnd: amount,
            durationDays: (m['durationDays'] as num?)?.toInt() ?? 30,
          );
        }).toList();
      }
    }

    final exRes = results[1];
    if (exRes.success && exRes.data != null) {
      final rawEx = exRes.data!['exercises'] as List<dynamic>?;
      if (rawEx != null && rawEx.isNotEmpty) {
        exercises = [
          for (var i = 0; i < rawEx.length; i++)
            _parseExercise(rawEx[i] as Map<String, dynamic>, i),
        ];
        final match = exercises.where(
          (e) => e.exerciseCode == selectedExercise.exerciseCode,
        );
        selectedExercise = match.isNotEmpty ? match.first : exercises.first;
      }
    }

    final vRes = results[2];
    if (vRes.success && vRes.data != null) {
      final rawVouchers = vRes.data!['vouchers'] as List<dynamic>?;
      if (rawVouchers != null) {
        vouchers = rawVouchers
            .map((e) => _parseVoucher(e as Map<String, dynamic>))
            .toList();
      }
    }

    if (notify) notifyListeners();
  }

  Future<void> hydrateAuthenticatedSession({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;

    final meRes = await _apiClient.fetchMe();
    if (meRes.success && meRes.data != null) {
      final data = meRes.data!;
      final userMap = data['user'] as Map<String, dynamic>?;
      final homeGymMap = data['homeGym'] as Map<String, dynamic>?;
      final walletMap = data['wallet'] as Map<String, dynamic>?;
      final benefits = (data['unlockedBenefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];

      if (userMap != null) {
        _applyUserPayload(
          userMap,
          homeGymMap: homeGymMap,
          benefits: benefits,
        );
      }
      _applyWalletPayload(walletMap);
      isAuthenticated = true;
      isDemoAuthConnected = true;
      apiHealth = ApiHealthStatus(
        online: true,
        dbStatus: apiHealth.dbStatus == 'offline' ? 'connected' : apiHealth.dbStatus,
        redisStatus: apiHealth.redisStatus,
      );
    } else if (meRes.statusCode == 401) {
      logout();
      return;
    }

    await Future.wait([
      loadPublicCatalogs(notify: false),
      loadTodayPlan(notify: false),
      loadLeaderboard(notify: false),
      loadMyVouchers(notify: false),
      loadWalletTransactions(notify: false),
    ]);

    if (notify) notifyListeners();
  }

  Future<void> loadTodayPlan({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;
    final res = await _apiClient.fetchTodayPlan();
    if (res.success && res.data != null) {
      final d = res.data!;
      isSamplePlan = (d['isSamplePlan'] as bool?) ?? isSamplePlan;
      todayPlanTitle =
          (d['planTitle'] as String?) ?? 'Lịch mẫu tân thủ (Khuyến nghị ACSM)';
      dailyEarnedPoints =
          (d['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
      dailyCap = (d['dailyCap'] as num?)?.toInt() ?? dailyCap;
      streakDays = (d['streakDays'] as num?)?.toInt() ?? streakDays;
      final rawEx = d['exercises'] as List<dynamic>?;
      if (rawEx != null && rawEx.isNotEmpty) {
        exercises = [
          for (var i = 0; i < rawEx.length; i++)
            _parseExercise(rawEx[i] as Map<String, dynamic>, i),
        ];
      }
      if (notify) notifyListeners();
    }
  }

  Future<void> loadLeaderboard({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;
    isLoadingLeaderboard = true;
    if (notify) notifyListeners();

    try {
      final res = await _apiClient.fetchLeaderboard();
      if (res.success && res.data != null) {
        final d = res.data!;
        leaderboardGymName =
            (d['gymName'] as String?) ?? leaderboardGymName;
        leaderboardSource = (d['source'] as String?) ?? 'postgres';
        final rawEntries = d['entries'] as List<dynamic>?;
        if (rawEntries != null) {
          leaderboardEntries = rawEntries.map((item) {
            final m = item as Map<String, dynamic>;
            return LeaderboardEntry(
              rank: (m['rank'] as num?)?.toInt() ?? 1,
              name: (m['fullName'] as String?) ?? 'Hội viên',
              streakDays: (m['streakDays'] as num?)?.toInt() ?? 0,
              aiAccuracy: (m['aiAccuracy'] as num?)?.toInt() ?? 0,
              points: (m['fitPoints'] as num?)?.toInt() ?? 0,
              isCurrentUser: (m['isCurrentUser'] as bool?) ?? false,
            );
          }).toList();
        }
      }
    } finally {
      isLoadingLeaderboard = false;
      if (notify) notifyListeners();
    }
  }

  Future<void> loadVouchers({
    VoucherCategory? category,
    bool notify = true,
  }) async {
    isLoadingVouchers = true;
    if (notify) notifyListeners();

    try {
      final res = await _apiClient.fetchVouchers(category: category);
      if (res.success && res.data != null) {
        final raw = res.data!['vouchers'] as List<dynamic>?;
        if (raw != null) {
          vouchers = raw
              .map((e) => _parseVoucher(e as Map<String, dynamic>))
              .toList();
        }
      }
    } finally {
      isLoadingVouchers = false;
      if (notify) notifyListeners();
    }
  }

  Future<void> loadMyVouchers({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;
    final res = await _apiClient.fetchMyVouchers();
    if (res.success && res.data != null) {
      final raw = res.data!['redemptions'] as List<dynamic>?;
      if (raw != null) {
        redeemedVouchers = raw.map((item) {
          final m = item as Map<String, dynamic>;
          final vMap = (m['voucher'] as Map<String, dynamic>?) ?? {};
          final parsedVoucher = _parseVoucher({
            'id': vMap['id'] ?? '',
            'code': vMap['code'] ?? '',
            'partnerName': vMap['partnerName'] ?? '',
            'category': vMap['category'] ?? 'F_AND_B',
            'title': vMap['title'] ?? '',
            'description': '',
            'costFitPoints': m['costFitPoints'] ?? 0,
            'discountLabel': vMap['discountLabel'],
          });
          final code = (m['redemptionCode'] as String?) ?? '';
          return RedeemedVoucher(
            id: (m['id'] as String?) ?? code,
            voucher: parsedVoucher,
            qrCodeValue: (m['qrPayload'] as String?) ?? code,
            redemptionCode: code,
            costFitPoints: (m['costFitPoints'] as num?)?.toInt() ?? 0,
            status: (m['status'] as String?) ?? 'ISSUED',
            redeemedAtLabel: _formatDateLabel(m['redeemedAt'] as String?),
          );
        }).toList();
      }
      if (notify) notifyListeners();
    }
  }

  Future<void> loadWalletTransactions({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;
    final res = await _apiClient.fetchWalletTransactions();
    if (res.success && res.data != null) {
      final raw = res.data!['transactions'] as List<dynamic>?;
      if (raw != null) {
        walletTransactions = raw.map((item) {
          final m = item as Map<String, dynamic>;
          return WalletTransactionItem(
            id: (m['id'] as String?) ?? '',
            type: (m['type'] as String?) ?? 'ADJUST',
            amount: (m['amount'] as num?)?.toInt() ?? 0,
            balanceBefore: (m['balanceBefore'] as num?)?.toInt() ?? 0,
            balanceAfter: (m['balanceAfter'] as num?)?.toInt() ?? 0,
            description: (m['description'] as String?) ?? '',
            createdAtLabel: _formatDateLabel(m['createdAt'] as String?),
          );
        }).toList();
      }
      if (notify) notifyListeners();
    }
  }

  Future<ApiActionResult<void>> updateProfileRemote({
    required String goal,
    required String experienceLevel,
    required int sessionsPerWeek,
    bool medicalDisclaimerAccepted = true,
  }) async {
    isSavingProfile = true;
    notifyListeners();
    try {
      if (_apiClient.hasAccessToken) {
        final res = await _apiClient.updateProfile(
          fitnessGoal: goal,
          experienceLevel: mapExperienceLabelToApi(experienceLevel),
          sessionsPerWeek: sessionsPerWeek,
          medicalDisclaimerAccepted: medicalDisclaimerAccepted,
        );
        if (res.success && res.data != null) {
          final userMap = res.data!['user'] as Map<String, dynamic>?;
          final benefits = (res.data!['unlockedBenefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList();
          if (userMap != null) {
            _applyUserPayload(userMap, benefits: benefits);
          }
          await loadTodayPlan(notify: false);
          return const ApiActionResult(success: true);
        }
        if (res.statusCode != 0) {
          return ApiActionResult(
            success: false,
            statusCode: res.statusCode,
            errorMessage: res.errorMessage,
          );
        }
      }

      // Offline fallback
      updateProfile(
        goal: goal,
        experienceLevel: experienceLevel,
        sessionsPerWeek: sessionsPerWeek,
      );
      return const ApiActionResult(success: true);
    } finally {
      isSavingProfile = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<void>> acceptMedicalDisclaimerRemote() async {
    if (_apiClient.hasAccessToken) {
      final res = await _apiClient.updateProfile(
        medicalDisclaimerAccepted: true,
      );
      if (res.success && res.data != null) {
        final userMap = res.data!['user'] as Map<String, dynamic>?;
        if (userMap != null) {
          _applyUserPayload(userMap);
        }
        notifyListeners();
        return const ApiActionResult(success: true);
      }
    }
    medicalDisclaimerAccepted = true;
    profile = profile.copyWith(medicalDisclaimerAccepted: true);
    notifyListeners();
    return const ApiActionResult(success: true);
  }

  void updateProfile({
    required String goal,
    required String experienceLevel,
    required int sessionsPerWeek,
  }) {
    profile = profile.copyWith(
      goal: goal,
      experienceLevel: experienceLevel,
      sessionsPerWeek: sessionsPerWeek,
      profileCompleted: true,
    );
    isSamplePlan = false;
    todayPlanTitle = 'Lộ trình cá nhân hóa ($experienceLevel)';
    notifyListeners();
  }

  Future<ApiActionResult<Map<String, dynamic>>> activateGymCodeRemote(
    String rawCode,
  ) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return const ApiActionResult(
        success: false,
        statusCode: 400,
        errorMessage: 'Vui lòng nhập mã phòng gym hoặc chọn mã mẫu FITGOGYM26.',
      );
    }

    isActivatingCode = true;
    notifyListeners();

    try {
      if (!apiHealth.online && !_apiClient.hasAccessToken) {
        final fallbackErr = activateGymCode(code);
        return ApiActionResult(
          success: fallbackErr == null,
          statusCode: fallbackErr == null ? 200 : 400,
          errorMessage: fallbackErr,
        );
      }

      if (!_apiClient.hasAccessToken) {
        return const ApiActionResult(
          success: false,
          statusCode: 401,
          errorMessage: 'Vui lòng đăng nhập tài khoản hội viên trước khi kích hoạt mã.',
        );
      }

      final res = await _apiClient.activateGymCode(code);
      if (!res.success || res.data == null) {
        if (res.statusCode == 0) {
          final fallbackErr = activateGymCode(code);
          return ApiActionResult(
            success: fallbackErr == null,
            errorMessage: fallbackErr ?? res.errorMessage,
          );
        }
        return res;
      }

      final data = res.data!;
      final gymMap = data['gymPartner'] as Map<String, dynamic>?;
      final gymName = (gymMap?['name'] as String?) ?? 'FitGym Q.10';
      final benefits = (data['unlockedBenefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      final walletMap = data['wallet'] as Map<String, dynamic>?;
      _applyWalletPayload(walletMap);

      membership = _buildMembershipStatus(
        tierApi: data['membershipTier'] as String?,
        unlockedBenefits: benefits,
        gymName: gymName,
        activatedCode: (data['activatedCode'] as String?) ?? code,
        expiresAtIso: data['membershipExpiresAt'] as String?,
      );
      profile = profile.copyWith(homeGymName: gymName);

      await Future.wait([
        loadLeaderboard(notify: false),
        loadWalletTransactions(notify: false),
      ]);

      return res;
    } finally {
      isActivatingCode = false;
      notifyListeners();
    }
  }

  String? activateGymCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return 'Vui lòng nhập mã phòng gym hoặc bấm mã mẫu FITGOGYM26.';
    }
    if (!FitGoSeedData.validGymCodes.contains(code)) {
      return 'Mã "$code" không hợp lệ trong chế độ dự phòng. Hãy thử FITGOGYM26.';
    }

    membership = MembershipStatus(
      tier: MembershipTier.b2b2cGym,
      title: 'FitGo Premium B2B2C',
      badgeText: 'Tài trợ bởi FitGym Q.10',
      description:
          'Mã $code hợp lệ! Phòng gym đối tác đã tài trợ toàn bộ đặc quyền FitGo Premium cho bạn.',
      partnerGymName: 'FitGym Q.10',
      activatedCode: code,
      unlockedBenefits: const [
        'Không giới hạn AI Pose phân tích 33 điểm khớp (MediaPipe Edge AI)',
        'Mở khóa toàn bộ lộ trình cá nhân hóa theo khuyến nghị ACSM',
        'Thực đơn Macro món Việt tự động điều chỉnh theo buổi tập',
        'Nhân đôi (x2) tốc độ tích lũy FitPoints đổi quà Reward Hub',
      ],
    );
    notifyListeners();
    return null;
  }

  Future<ApiActionResult<B2cOrderReceipt>> checkoutB2cRemote(
    B2cPlanOption plan,
    String paymentProvider,
  ) async {
    isCheckingOutB2c = true;
    notifyListeners();
    try {
      if (!_apiClient.hasAccessToken) {
        if (!apiHealth.online) {
          activateB2cPlan(plan);
          return ApiActionResult(
            success: true,
            data: B2cOrderReceipt(
              orderCode: 'FG-B2C-OFFLINE',
              planCode: plan.planCode,
              amountVnd: plan.amountVnd,
              durationDays: plan.durationDays,
              paymentProvider: paymentProvider,
              status: 'PAID',
            ),
          );
        }
        return const ApiActionResult(
          success: false,
          statusCode: 401,
          errorMessage: 'Vui lòng đăng nhập tài khoản hội viên trước khi thanh toán.',
        );
      }

      final res = await _apiClient.checkoutB2cMock(
        planCode: plan.planCode,
        paymentProvider: paymentProvider,
      );

      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage,
        );
      }

      final d = res.data!;
      final orderMap = (d['order'] as Map<String, dynamic>?) ?? {};
      final benefits = (d['unlockedBenefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      final expiresIso = d['membershipExpiresAt'] as String?;

      membership = _buildMembershipStatus(
        tierApi: d['membershipTier'] as String?,
        unlockedBenefits: benefits,
        expiresAtIso: expiresIso,
      );

      return ApiActionResult(
        success: true,
        statusCode: 201,
        data: B2cOrderReceipt(
          orderCode: (orderMap['orderCode'] as String?) ?? 'FG-B2C',
          planCode: (orderMap['planCode'] as String?) ?? plan.planCode,
          amountVnd: (orderMap['amountVnd'] as num?)?.toInt() ?? plan.amountVnd,
          durationDays:
              (orderMap['durationDays'] as num?)?.toInt() ?? plan.durationDays,
          paymentProvider:
              (orderMap['paymentProvider'] as String?) ?? paymentProvider,
          status: (orderMap['status'] as String?) ?? 'PAID',
          expiresAtLabel: _formatDateLabel(expiresIso),
        ),
      );
    } finally {
      isCheckingOutB2c = false;
      notifyListeners();
    }
  }

  void activateB2cPlan(B2cPlanOption plan) {
    membership = MembershipStatus(
      tier: MembershipTier.b2cPersonal,
      title: 'FitGo Premium Cá nhân (${plan.priceText}${plan.periodText})',
      badgeText: 'Gói B2C • Thanh toán giả lập',
      description:
          'Đã kích hoạt ${plan.name}. Giao dịch giả lập qua cổng thanh toán B2C.',
      unlockedBenefits: const [
        'Không giới hạn AI Pose sửa tư thế thời gian thực',
        'Thực đơn Macro & Calo bản địa hóa theo mục tiêu',
        'Nhân đôi (x2) tốc độ tích lũy FitPoints mỗi ngày',
      ],
    );
    notifyListeners();
  }

  void selectExercise(ExerciseItem item) {
    selectedExercise = item;
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Sẵn sàng tập ${item.name}! Đặt điện thoại đúng khung hướng dẫn để AI bắt rõ 33 điểm khớp nhé.',
      kneeAngleLabel: item.isHoldExercise ? 'Độ thẳng: --°' : 'Chuẩn bị: 175°',
      backAngleLabel: item.isHoldExercise ? 'Giữ chuẩn: 0s' : 'Thẳng: 172°',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  void setAiMode(AiPoseMode mode) {
    if (aiMode == mode) return;
    aiMode = mode;
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage: mode == AiPoseMode.simulation
          ? 'Chế độ Mô phỏng Dự phòng sẵn sàng — bấm Rep chuẩn để thử nghiệm nhanh.'
          : 'Sẵn sàng tập ${selectedExercise.name}! Bắt đầu để AI phân tích 33 điểm khớp.',
      kneeAngleLabel:
          selectedExercise.isHoldExercise ? 'Độ thẳng: --°' : 'Chuẩn bị: 175°',
      backAngleLabel:
          selectedExercise.isHoldExercise ? 'Giữ chuẩn: 0s' : 'Thẳng: 172°',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  void toggleAiMode(bool simulation) {
    setAiMode(simulation ? AiPoseMode.simulation : AiPoseMode.camera);
  }

  void toggleSound() {
    soundEnabled = !soundEnabled;
    notifyListeners();
  }

  void updateLivePoseAnalysis(PoseAnalysisResult result) {
    final multiplier = membership.isPremium ? 2 : 1;
    final estimated =
        result.repCount * selectedExercise.pointsPerRep * multiplier;
    final remainingCap = math.max(0, dailyCap - dailyEarnedPoints);

    repCount = result.repCount;
    sessionPoints = math.min(estimated, remainingCap);
    aiFeedback = AiFeedback(
      isFormCorrect: result.isFormCorrect,
      coachingMessage: result.coachingMessage,
      kneeAngleLabel: result.primaryAngleLabel,
      backAngleLabel: result.secondaryAngleLabel,
      accuracyPercent: result.instantAccuracy.round().clamp(0, 100),
    );
    notifyListeners();
  }

  /// Returns warning message if Daily Cap reached, otherwise null.
  String? simulateGoodRep() {
    final increment = selectedExercise.isHoldExercise ? 5 : 1;
    repCount = (repCount + increment).clamp(0, 500);

    final multiplier = membership.isPremium ? 2 : 1;
    final rewardPerStep =
        increment * selectedExercise.pointsPerRep * multiplier;
    final remainingCap = math.max(0, dailyCap - dailyEarnedPoints);
    final projectedTotal = math.min(
      repCount * selectedExercise.pointsPerRep * multiplier,
      remainingCap,
    );
    sessionPoints = projectedTotal;

    if (remainingCap <= 0) {
      aiFeedback = AiFeedback(
        isFormCorrect: true,
        coachingMessage:
            'Tuyệt vời! Bạn đã chạm trần $dailyCap FitPoints/ngày (Daily Cap) để đảm bảo tập luyện lành mạnh nhé.',
        kneeAngleLabel:
            selectedExercise.isHoldExercise ? 'Độ thẳng: 176°' : 'Đạt chuẩn: 90°',
        backAngleLabel:
            selectedExercise.isHoldExercise ? 'Giữ chuẩn: ${repCount}s' : 'Thẳng: 170°',
        accuracyPercent: 98,
      );
      notifyListeners();
      return 'Đã đạt trần $dailyCap FitPoints/ngày (Daily Cap chống gian lận).';
    }

    final unitLabel = selectedExercise.isHoldExercise
        ? '${repCount}s chuẩn'
        : 'Rep #$repCount';
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Tuyệt vời! $unitLabel (+${math.min(rewardPerStep, remainingCap)} FitPoints dự kiến). Bấm Hoàn thành để lưu vào ví nhé!',
      kneeAngleLabel:
          selectedExercise.isHoldExercise ? 'Độ thẳng: 176°' : 'Đạt chuẩn: 90°',
      backAngleLabel:
          selectedExercise.isHoldExercise ? 'Giữ chuẩn: ${repCount}s' : 'Thẳng: 170°',
      accuracyPercent: 98,
    );
    notifyListeners();
    return null;
  }

  void simulateBadPosture() {
    aiFeedback = AiFeedback(
      isFormCorrect: false,
      coachingMessage: selectedExercise.isHoldExercise
          ? 'Hông hơi võng xuống rồi! Siết nhẹ cơ bụng để giữ đường thẳng vai–hông–gót chân.'
          : 'Hạ hông thêm chút nữa và giữ lưng thẳng nhé, bạn sắp hoàn thành hiệp này rồi!',
      kneeAngleLabel:
          selectedExercise.isHoldExercise ? 'Độ thẳng: 142° (Võng)' : '124° (Chưa đủ sâu)',
      backAngleLabel:
          selectedExercise.isHoldExercise ? 'Tạm dừng đếm' : '141° (Hơi gù lưng)',
      accuracyPercent: 68,
    );
    notifyListeners();
  }

  void retryAiSet() {
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Đã đặt lại hiệp tập! Hít sâu, siết nhẹ cơ bụng và bắt đầu ${selectedExercise.name} cùng FitGo.',
      kneeAngleLabel:
          selectedExercise.isHoldExercise ? 'Độ thẳng: --°' : 'Sẵn sàng: 176°',
      backAngleLabel:
          selectedExercise.isHoldExercise ? 'Giữ chuẩn: 0s' : 'Thẳng: 172°',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  Future<WorkoutSubmissionResult> completeWorkoutSession(
    WorkoutSessionPayload payload,
  ) async {
    isSubmittingWorkout = true;
    notifyListeners();

    try {
      final apiRes = await _apiClient.submitWorkoutSession(payload);
      if (apiRes.success && apiRes.data != null) {
        final data = apiRes.data!;
        final walletMap = data['wallet'] as Map<String, dynamic>?;
        final awarded = (data['pointsAwarded'] as num?)?.toInt() ?? 0;
        final rawPts = (data['rawPoints'] as num?)?.toInt() ?? awarded;
        final mult = (data['multiplier'] as num?)?.toInt() ?? 1;
        final isCapped = (data['capped'] as bool?) ?? false;
        final nextDailyEarned =
            (data['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
        final nextDailyCap = (data['dailyCap'] as num?)?.toInt() ?? dailyCap;
        final nextRemaining = (data['remainingDailyCap'] as num?)?.toInt() ??
            math.max(0, nextDailyCap - nextDailyEarned);
        final nextStreak =
            (data['streakDays'] as num?)?.toInt() ?? streakDays;
        final nextBalance =
            (walletMap?['balanceFitPoints'] as num?)?.toInt() ??
                (fitPoints + awarded);

        fitPoints = nextBalance;
        dailyEarnedPoints = nextDailyEarned;
        dailyCap = nextDailyCap;
        streakDays = nextStreak;
        isDemoAuthConnected = true;
        isAuthenticated = true;
        apiHealth = const ApiHealthStatus(
          online: true,
          dbStatus: 'connected',
          redisStatus: 'connected',
        );

        repCount = 0;
        sessionPoints = 0;

        await Future.wait([
          loadLeaderboard(notify: false),
          loadWalletTransactions(notify: false),
        ]);

        return WorkoutSubmissionResult(
          syncedToBackend: true,
          statusMessage: 'Đã đồng bộ dữ liệu thật với máy chủ FitGo',
          exerciseCode: payload.exerciseCode,
          repCount: payload.repCount,
          accuracyScore: payload.accuracyScore,
          postureErrors: payload.postureErrors,
          pointsAwarded: awarded,
          rawPoints: rawPts,
          multiplier: mult,
          capped: isCapped,
          dailyEarned: nextDailyEarned,
          dailyCap: nextDailyCap,
          remainingDailyCap: nextRemaining,
          streakDays: nextStreak,
          walletBalance: nextBalance,
          payloadByteSize: payload.payloadByteSize,
        );
      }

      // Offline graceful fallback
      final multiplier = membership.isPremium ? 2 : 1;
      final rawPts = payload.accuracyScore >= 50 && payload.repCount > 0
          ? payload.repCount * selectedExercise.pointsPerRep * multiplier
          : 0;
      final remaining = math.max(0, dailyCap - dailyEarnedPoints);
      final awarded = math.min(rawPts, remaining);
      final isCapped =
          awarded < rawPts || (dailyEarnedPoints >= dailyCap && rawPts > 0);

      fitPoints += awarded;
      dailyEarnedPoints += awarded;
      streakDays = math.max(1, streakDays);
      repCount = 0;
      sessionPoints = 0;

      return WorkoutSubmissionResult(
        syncedToBackend: false,
        statusMessage: apiRes.errorMessage ??
            'Máy chủ ngoại tuyến — đã lưu kết quả cục bộ trên thiết bị.',
        exerciseCode: payload.exerciseCode,
        repCount: payload.repCount,
        accuracyScore: payload.accuracyScore,
        postureErrors: payload.postureErrors,
        pointsAwarded: awarded,
        rawPoints: rawPts,
        multiplier: multiplier,
        capped: isCapped,
        dailyEarned: dailyEarnedPoints,
        dailyCap: dailyCap,
        remainingDailyCap: math.max(0, dailyCap - dailyEarnedPoints),
        streakDays: streakDays,
        walletBalance: fitPoints,
        payloadByteSize: payload.payloadByteSize,
      );
    } finally {
      isSubmittingWorkout = false;
      notifyListeners();
    }
  }

  bool logSuggestedMeal() {
    if (mealLogged) return false;
    mealLogged = true;
    currentCalories += FitGoSeedData.dinnerSuggestion.calories;
    currentProtein += FitGoSeedData.dinnerSuggestion.proteinGrams;
    currentCarbs += 48;
    currentFat += 12;
    notifyListeners();
    return true;
  }

  Future<ApiActionResult<VoucherPreviewResult>> previewVoucherRemote(
    VoucherItem voucher,
  ) async {
    if (!_apiClient.hasAccessToken) {
      final after = fitPoints - voucher.costPoints;
      return ApiActionResult(
        success: true,
        data: VoucherPreviewResult(
          voucherId: voucher.id,
          partnerName: voucher.brand,
          title: voucher.title,
          costFitPoints: voucher.costPoints,
          balanceBefore: fitPoints,
          balanceAfter: after,
          stock: voucher.stock,
          canRedeem: after >= 0 && voucher.stock > 0,
          missingPoints: after < 0 ? after.abs() : 0,
        ),
      );
    }

    final res = await _apiClient.previewVoucher(voucher.id);
    if (!res.success || res.data == null) {
      if (res.statusCode == 0) {
        final after = fitPoints - voucher.costPoints;
        return ApiActionResult(
          success: true,
          data: VoucherPreviewResult(
            voucherId: voucher.id,
            partnerName: voucher.brand,
            title: voucher.title,
            costFitPoints: voucher.costPoints,
            balanceBefore: fitPoints,
            balanceAfter: after,
            stock: voucher.stock,
            canRedeem: after >= 0 && voucher.stock > 0,
            missingPoints: after < 0 ? after.abs() : 0,
          ),
        );
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorMessage: res.errorMessage,
      );
    }

    final d = res.data!;
    return ApiActionResult(
      success: true,
      statusCode: 200,
      data: VoucherPreviewResult(
        voucherId: (d['voucherId'] as String?) ?? voucher.id,
        partnerName: (d['partnerName'] as String?) ?? voucher.brand,
        title: (d['title'] as String?) ?? voucher.title,
        costFitPoints: (d['costFitPoints'] as num?)?.toInt() ?? voucher.costPoints,
        balanceBefore: (d['balanceBefore'] as num?)?.toInt() ?? fitPoints,
        balanceAfter: (d['balanceAfter'] as num?)?.toInt() ?? fitPoints,
        stock: (d['stock'] as num?)?.toInt() ?? voucher.stock,
        canRedeem: (d['canRedeem'] as bool?) ?? false,
        missingPoints: (d['missingPoints'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  Future<ApiActionResult<RedeemedVoucher>> redeemVoucherRemote(
    VoucherItem voucher,
  ) async {
    isRedeemingVoucher = true;
    notifyListeners();
    try {
      if (!_apiClient.hasAccessToken) {
        if (!apiHealth.online) {
          final local = redeemVoucher(voucher);
          if (local == null) {
            return ApiActionResult(
              success: false,
              statusCode: 400,
              errorMessage:
                  'Bạn còn thiếu ${voucher.costPoints - fitPoints} FitPoints để đổi ưu đãi ${voucher.brand}.',
            );
          }
          return ApiActionResult(success: true, data: local);
        }
        return const ApiActionResult(
          success: false,
          statusCode: 401,
          errorMessage: 'Vui lòng đăng nhập tài khoản hội viên trước khi đổi quà.',
        );
      }

      final res = await _apiClient.redeemVoucher(voucher.id);
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage,
        );
      }

      final d = res.data!;
      final code = (d['redemptionCode'] as String?) ?? '';
      final qr = (d['qrPayload'] as String?) ?? code;
      final balanceAfter = (d['balanceAfter'] as num?)?.toInt();
      if (balanceAfter != null) {
        fitPoints = balanceAfter;
      }

      final redeemed = RedeemedVoucher(
        id: (d['id'] as String?) ?? code,
        voucher: voucher,
        qrCodeValue: qr,
        redemptionCode: code,
        costFitPoints: (d['costFitPoints'] as num?)?.toInt() ?? voucher.costPoints,
        status: (d['status'] as String?) ?? 'ISSUED',
        redeemedAtLabel: _formatDateLabel(d['redeemedAt'] as String?),
      );

      await Future.wait([
        loadVouchers(notify: false),
        loadMyVouchers(notify: false),
        loadWalletTransactions(notify: false),
        loadLeaderboard(notify: false),
      ]);

      return ApiActionResult(
        success: true,
        statusCode: 201,
        data: redeemed,
      );
    } finally {
      isRedeemingVoucher = false;
      notifyListeners();
    }
  }

  RedeemedVoucher? redeemVoucher(VoucherItem voucher) {
    if (fitPoints < voucher.costPoints) {
      return null;
    }
    fitPoints -= voucher.costPoints;
    final codeNum = 100000 + (DateTime.now().millisecondsSinceEpoch % 899999);
    final redeemed = RedeemedVoucher(
      id: 'rv-${DateTime.now().microsecondsSinceEpoch}',
      voucher: voucher,
      qrCodeValue: 'FITGO:VOUCHER:FG-$codeNum',
      redemptionCode: 'FG-$codeNum',
      costFitPoints: voucher.costPoints,
      redeemedAtLabel: 'Vừa đổi hôm nay',
    );
    redeemedVouchers = [redeemed, ...redeemedVouchers];
    notifyListeners();
    return redeemed;
  }
}
