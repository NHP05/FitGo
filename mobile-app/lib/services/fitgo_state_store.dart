import 'package:flutter/foundation.dart';
import '../ai/exercise_analyzers.dart';
import '../ai/workout_session_tracker.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import 'api_client.dart';

class FitGoStateStore extends ChangeNotifier {
  FitGoStateStore({FitGoApiClient? apiClient})
      : _apiClient = apiClient ?? FitGoApiClient() {
    if (kIsWeb) {
      if (Uri.base.queryParameters['mode'] == 'lowfi') {
        isWireframeMode = true;
      }
      if (Uri.base.queryParameters['qa'] == '1') {
        isQaMode = true;
      }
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

  late List<ExerciseItem> exercises;
  late List<B2cPlanOption> b2cPlans;
  late List<PlanComparisonRowModel> planComparisonRows;
  late List<String> supportedBanks;
  late List<VoucherItem> vouchers;
  late List<FoodItemModel> foodCatalog;
  late NutritionTodaySummary nutritionToday;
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
  late bool isStartingAiSession;
  late bool isAuthBusy;
  late bool isActivatingCode;
  late bool isCheckingOutB2c;
  late bool isSavingProfile;
  late bool isLoadingNutrition;
  late bool isLoggingMeal;
  late bool isRedeemingVoucher;
  late bool isResettingDemo;
  late bool isWipingData;
  late bool isLoadingLeaderboard;
  late bool isLoadingVouchers;

  late AiFeedback aiFeedback;
  late List<RedeemedVoucher> redeemedVouchers;
  late bool medicalDisclaimerAccepted;
  bool isWireframeMode = false;
  bool isQaMode = false;

  ApiHealthStatus apiHealth = const ApiHealthStatus(
    online: false,
    dbStatus: 'đang kiểm tra…',
    redisStatus: 'đang kiểm tra…',
  );

  bool get isSimulationMode => aiMode == AiPoseMode.simulation;
  bool get isPremium => membership.isPremium;
  int get aiTurnsRemaining => profile.aiTurnsRemaining;

  List<ExerciseItem> get todayFeaturedExercises {
    final featured = exercises.where((e) => e.isTodayFeatured).toList();
    if (featured.isNotEmpty) return featured;
    return exercises.take(3).toList();
  }

  List<ExerciseItem> exercisesForGroup(ExerciseGroupCode group) {
    return exercises.where((e) => e.groupCode == group).toList();
  }

  void toggleWireframeMode() {
    isWireframeMode = !isWireframeMode;
    notifyListeners();
  }

  void setWireframeMode(bool enabled) {
    if (isWireframeMode == enabled) return;
    isWireframeMode = enabled;
    notifyListeners();
  }

  void selectExercise(ExerciseItem item) {
    selectedExercise = item;
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Sẵn sàng tập ${item.name} (${item.prescription}). Nhấn Bắt đầu để AI tự chấm tư thế.',
      kneeAngleLabel: '--°',
      backAngleLabel: '--°',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  void toggleSound() {
    soundEnabled = !soundEnabled;
    notifyListeners();
  }

  void setAiMode(AiPoseMode mode) {
    aiMode = mode;
    notifyListeners();
  }

  void applyLivePoseAnalysis(PoseAnalysisResult result) {
    repCount = result.repCount;
    final multiplier = membership.isPremium ? 2 : 1;
    sessionPoints = result.repCount * selectedExercise.pointsPerRep * multiplier;
    aiFeedback = AiFeedback(
      isFormCorrect: result.isFormCorrect,
      coachingMessage: result.coachingMessage,
      kneeAngleLabel: result.primaryAngleLabel,
      backAngleLabel: result.secondaryAngleLabel,
      accuracyPercent: result.instantAccuracy.round().clamp(0, 100),
    );
    notifyListeners();
  }

  void resetAiSession() {
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Sẵn sàng tập ${selectedExercise.name} (${selectedExercise.prescription}). Nhấn Bắt đầu để AI tự chấm tư thế.',
      kneeAngleLabel: '--°',
      backAngleLabel: '--°',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  void _resetInternal({bool notify = true}) {
    profile = const UserProfile(
      email: 'member@fitgo.vn',
      fullName: 'Nguyễn Minh Khôi',
      goal: 'Giảm mỡ',
      experienceLevel: 'Người mới tập (0–3 tháng)',
      sessionsPerWeek: 3,
      profileCompleted: false,
      aiTurnsRemaining: FitGoSeedData.freeAiTurnsDefault,
      medicalDisclaimerAccepted: false,
      privacyConsentAccepted: false,
      homeGymName: 'FitGym Q.10',
    );
    membership = const MembershipStatus(
      tier: MembershipTier.freemium,
      title: 'Gói Free (Miễn phí)',
      badgeText: 'Free · 10 lượt AI',
      description:
          'Gói miễn phí gồm video hướng dẫn, lộ trình chung và 10 lượt AI Pose.',
      unlockedBenefits: [
        'Video hướng dẫn & lộ trình chung',
        'AI Pose tối đa 10 lượt miễn phí',
      ],
    );
    fitPoints = FitGoSeedData.initialPoints;
    dailyEarnedPoints = FitGoSeedData.initialDailyEarned;
    dailyCap = FitGoSeedData.dailyPointsCap;
    streakDays = FitGoSeedData.initialStreakDays;

    exercises = List<ExerciseItem>.from(FitGoSeedData.exercises);
    b2cPlans = List<B2cPlanOption>.from(FitGoSeedData.b2cPlans);
    planComparisonRows =
        List<PlanComparisonRowModel>.from(FitGoSeedData.planComparisonRows);
    supportedBanks = List<String>.from(FitGoSeedData.supportedBanks);
    vouchers = List<VoucherItem>.from(FitGoSeedData.vouchers);
    foodCatalog = List<FoodItemModel>.from(FitGoSeedData.foods);
    nutritionToday = NutritionTodaySummary.empty;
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
    todayPlanTitle = 'Lộ trình chung';

    selectedExercise = exercises.first;
    repCount = 0;
    sessionPoints = 0;
    aiMode = AiPoseMode.camera;
    soundEnabled = true;
    isDemoAuthConnected = _apiClient.hasAccessToken;
    isAuthenticated = _apiClient.hasAccessToken;

    isSubmittingWorkout = false;
    isStartingAiSession = false;
    isAuthBusy = false;
    isActivatingCode = false;
    isCheckingOutB2c = false;
    isSavingProfile = false;
    isLoadingNutrition = false;
    isLoggingMeal = false;
    isRedeemingVoucher = false;
    isResettingDemo = false;
    isWipingData = false;
    isLoadingLeaderboard = false;
    isLoadingVouchers = false;

    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Sẵn sàng tập ${selectedExercise.name} (${selectedExercise.prescription}). Nhấn Bắt đầu để AI tự chấm tư thế.',
      kneeAngleLabel: '--°',
      backAngleLabel: '--°',
      accuracyPercent: 95,
    );
    redeemedVouchers = [];
    medicalDisclaimerAccepted = false;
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

  static String formatDateShort(String? iso) {
    if (iso == null || iso.isEmpty) return '--/--/----';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year}';
  }

  static String _formatDateTimeLabel(String? iso) {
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
    int? aiTurns,
  }) {
    final expiresLabel =
        expiresAtIso != null ? formatDateShort(expiresAtIso) : null;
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
                'Không giới hạn AI Pose 12 bài tập 4 nhóm cơ',
                'Lộ trình cá nhân hóa & Dinh dưỡng theo hồ sơ',
                'Nhập thực phẩm tính calo & x2 FitPoints',
              ],
      );
    }
    if (tierApi == 'PREMIUM_B2C') {
      return MembershipStatus(
        tier: MembershipTier.b2cPersonal,
        title: 'FitGo Premium (79.000đ/tháng)',
        badgeText: 'Premium',
        description:
            'Không giới hạn AI Pose, lộ trình cá nhân hóa, dinh dưỡng và x2 điểm thưởng FitPoints.',
        expiresAtLabel: expiresLabel,
        unlockedBenefits: unlockedBenefits.isNotEmpty
            ? unlockedBenefits
            : const [
                'Không giới hạn AI Pose 12 bài tập 4 nhóm cơ',
                'Lộ trình cá nhân hóa & Dinh dưỡng theo hồ sơ',
                'Nhập thực phẩm tính calo & x2 FitPoints',
              ],
      );
    }
    final remaining = aiTurns ?? profile.aiTurnsRemaining;
    return MembershipStatus(
      tier: MembershipTier.freemium,
      title: 'Gói Free (Miễn phí)',
      badgeText: 'Free · còn $remaining/10 lượt AI',
      description:
          'Gói Free: còn $remaining/10 lượt AI · Lộ trình chung, chưa mở khóa dinh dưỡng.',
      unlockedBenefits: unlockedBenefits.isNotEmpty
          ? unlockedBenefits
          : const [
              'Video hướng dẫn & lộ trình chung',
              'AI Pose tối đa 10 lượt miễn phí',
            ],
    );
  }

  void _applyUserPayload(
    Map<String, dynamic> userMap, {
    Map<String, dynamic>? homeGymMap,
    List<String>? benefits,
    String? activatedCode,
  }) {
    final gymName = (homeGymMap?['name'] as String?) ??
        (userMap['homeGymId'] == null ? null : profile.homeGymName);
    final rawAiTurns =
        (userMap['aiTurnsRemaining'] as num?)?.toInt() ?? profile.aiTurnsRemaining;

    profile = UserProfile(
      email: (userMap['email'] as String?) ?? profile.email,
      fullName: (userMap['fullName'] as String?) ?? profile.fullName,
      goal: (userMap['fitnessGoal'] as String?) ?? 'Giảm mỡ',
      experienceLevel: mapExperienceLevelToLabel(
        userMap['experienceLevel'] as String?,
      ),
      sessionsPerWeek:
          (userMap['sessionsPerWeek'] as num?)?.toInt() ?? profile.sessionsPerWeek,
      profileCompleted: (userMap['profileCompleted'] as bool?) ?? false,
      heightCm: (userMap['heightCm'] as num?)?.toInt(),
      weightKg: (userMap['weightKg'] as num?)?.toDouble(),
      age: (userMap['age'] as num?)?.toInt(),
      gender: userMap['gender'] != null
          ? GenderOption.fromApi(userMap['gender'] as String?)
          : null,
      bmi: (userMap['bmi'] as num?)?.toDouble(),
      targetKcal: (userMap['targetKcal'] as num?)?.toInt(),
      targetProteinG: (userMap['targetProteinG'] as num?)?.toInt(),
      aiTurnsRemaining: rawAiTurns,
      linkedBankName: userMap['linkedBankName'] as String?,
      linkedBankLast4: userMap['linkedBankLast4'] as String?,
      linkedBankDisplay: userMap['linkedBankDisplay'] as String?,
      autoRenew: (userMap['autoRenew'] as bool?) ?? false,
      daysRemaining: (userMap['daysRemaining'] as num?)?.toInt(),
      isExpiringSoon: (userMap['isExpiringSoon'] as bool?) ?? false,
      membershipExpiresAtIso: userMap['membershipExpiresAt'] as String?,
      medicalDisclaimerAccepted:
          (userMap['medicalDisclaimerAccepted'] as bool?) ?? false,
      privacyConsentAccepted:
          (userMap['privacyConsentAccepted'] as bool?) ?? false,
      homeGymName: gymName,
    );
    medicalDisclaimerAccepted = profile.medicalDisclaimerAccepted;
    streakDays = (userMap['streakDays'] as num?)?.toInt() ?? streakDays;
    isSamplePlan = !profile.profileCompleted;

    final tierApi = (userMap['effectiveMembershipTier'] as String?) ??
        (userMap['membershipTier'] as String?);
    membership = _buildMembershipStatus(
      tierApi: tierApi,
      unlockedBenefits: benefits ?? const [],
      gymName: gymName,
      activatedCode: activatedCode ?? membership.activatedCode,
      expiresAtIso: userMap['membershipExpiresAt'] as String?,
      aiTurns: rawAiTurns,
    );
  }

  void _applyWalletPayload(Map<String, dynamic>? walletMap) {
    if (walletMap == null) return;
    fitPoints = (walletMap['balanceFitPoints'] as num?)?.toInt() ?? fitPoints;
    dailyEarnedPoints =
        (walletMap['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
    dailyCap = (walletMap['dailyCap'] as num?)?.toInt() ?? dailyCap;
  }

  ExerciseItem _parseExercise(Map<String, dynamic> raw, int index) {
    final code = (raw['code'] as String?) ?? 'SQUAT';
    final measType = (raw['measurementType'] as String?) ?? 'REPS';
    return ExerciseItem(
      id: (raw['id'] as String?) ?? code.toLowerCase(),
      exerciseCode: code,
      orderLabel: (index + 1).toString().padLeft(2, '0'),
      name: (raw['name'] as String?) ?? code,
      groupCode: ExerciseGroupCode.fromApi(raw['groupCode'] as String?),
      groupName: (raw['groupName'] as String?) ?? 'Tập chân',
      videoUrl: raw['videoUrl'] as String?,
      isTodayFeatured: (raw['isTodayFeatured'] as bool?) ?? false,
      targetMuscles: (raw['targetMuscles'] as String?) ?? '',
      prescription: (raw['prescription'] as String?) ?? '3×12',
      targetReps: (raw['targetReps'] as num?)?.toInt() ?? 12,
      pointsPerRep: (raw['pointsPerRep'] as num?)?.toInt() ?? 10,
      guideSummary: (raw['guideSummary'] as String?) ?? '',
      safetyNote: (raw['safetyNote'] as String?) ?? '',
      isHoldExercise:
          measType == 'SECONDS' || code == 'PLANK' || code == 'ARM_CIRCLES',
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

  FoodItemModel _parseFoodItem(Map<String, dynamic> raw) {
    return FoodItemModel(
      id: (raw['id'] as String?) ?? '',
      code: (raw['code'] as String?) ?? '',
      name: (raw['name'] as String?) ?? '',
      kcalPer100g: (raw['kcalPer100g'] as num?)?.toInt() ?? 0,
      proteinPer100g: (raw['proteinPer100g'] as num?)?.toDouble() ?? 0,
      carbsPer100g: (raw['carbsPer100g'] as num?)?.toDouble() ?? 0,
      fatPer100g: (raw['fatPer100g'] as num?)?.toDouble() ?? 0,
    );
  }

  NutritionTodaySummary _parseNutritionSummary(Map<String, dynamic> raw) {
    final profileMap = (raw['profile'] as Map<String, dynamic>?) ?? {};
    final rawMeals = (raw['meals'] as List<dynamic>?) ?? const [];
    final meals = rawMeals.map((e) {
      final m = e as Map<String, dynamic>;
      return MealLogItem(
        id: (m['id'] as String?) ?? '',
        foodItemId: (m['foodItemId'] as String?) ?? '',
        foodNameSnapshot: (m['foodNameSnapshot'] as String?) ?? '',
        grams: (m['grams'] as num?)?.toInt() ?? 0,
        kcal: (m['kcal'] as num?)?.toInt() ?? 0,
        proteinG: (m['proteinG'] as num?)?.toDouble() ?? 0,
        loggedDateKey: (m['loggedDateKey'] as String?) ?? '',
        loggedAtLabel: _formatDateTimeLabel(m['loggedAt'] as String?),
      );
    }).toList();

    return NutritionTodaySummary(
      dateKey: (raw['dateKey'] as String?) ?? '',
      meals: meals,
      totalKcal: (raw['totalKcal'] as num?)?.toInt() ?? 0,
      totalProteinG: (raw['totalProteinG'] as num?)?.toDouble() ?? 0,
      isOverTarget: (raw['isOverTarget'] as bool?) ?? false,
      overByKcal: (raw['overByKcal'] as num?)?.toInt() ?? 0,
      targetKcal: (profileMap['targetKcal'] as num?)?.toInt(),
      targetProteinG: (profileMap['targetProteinG'] as num?)?.toInt(),
      bmi: (profileMap['bmi'] as num?)?.toDouble(),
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
          errorCode: res.errorCode,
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
          errorCode: res.errorCode,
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
    nutritionToday = NutritionTodaySummary.empty;
    notifyListeners();
  }

  Future<void> loadPublicCatalogs({bool notify = true}) async {
    final results = await Future.wait([
      _apiClient.fetchSubscriptionPlans(),
      _apiClient.fetchPlanComparison(),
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

    final compRes = results[1];
    if (compRes.success && compRes.data != null) {
      final rawRows = compRes.data!['rows'] as List<dynamic>?;
      if (rawRows != null && rawRows.isNotEmpty) {
        planComparisonRows = rawRows.map((item) {
          final m = item as Map<String, dynamic>;
          return PlanComparisonRowModel(
            feature: (m['feature'] as String?) ?? '',
            freeValue: (m['freeValue'] as String?) ?? '',
            premiumValue: (m['premiumValue'] as String?) ?? '',
            freeIncluded: (m['freeIncluded'] as bool?) ?? false,
            premiumIncluded: (m['premiumIncluded'] as bool?) ?? true,
          );
        }).toList();
      }
      final rawBanks = compRes.data!['supportedBanks'] as List<dynamic>?;
      if (rawBanks != null && rawBanks.isNotEmpty) {
        supportedBanks = rawBanks.map((e) => e.toString()).toList();
      }
    }

    final exRes = results[2];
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

    final vRes = results[3];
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
        dbStatus:
            apiHealth.dbStatus == 'offline' ? 'connected' : apiHealth.dbStatus,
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
      if (membership.isPremium) loadNutritionData(notify: false),
    ]);

    if (notify) notifyListeners();
  }

  Future<void> loadNutritionData({bool notify = true}) async {
    if (!_apiClient.hasAccessToken || !membership.isPremium) {
      nutritionToday = NutritionTodaySummary.empty;
      if (notify) notifyListeners();
      return;
    }
    isLoadingNutrition = true;
    if (notify) notifyListeners();
    try {
      final results = await Future.wait([
        _apiClient.fetchNutritionFoods(),
        _apiClient.fetchNutritionToday(),
      ]);
      final foodsRes = results[0];
      if (foodsRes.success && foodsRes.data != null) {
        final rawFoods = foodsRes.data!['foods'] as List<dynamic>?;
        if (rawFoods != null && rawFoods.isNotEmpty) {
          foodCatalog = rawFoods
              .map((e) => _parseFoodItem(e as Map<String, dynamic>))
              .toList();
        }
      }
      final todayRes = results[1];
      if (todayRes.success && todayRes.data != null) {
        nutritionToday = _parseNutritionSummary(todayRes.data!);
      }
    } finally {
      isLoadingNutrition = false;
      if (notify) notifyListeners();
    }
  }

  Future<ApiActionResult<void>> acceptPrivacyConsentRemote() async {
    if (_apiClient.hasAccessToken) {
      final res = await _apiClient.updateProfile(
        privacyConsentAccepted: true,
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
      if (res.statusCode != 0) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage,
        );
      }
    }
    profile = profile.copyWith(
      privacyConsentAccepted: true,
      medicalDisclaimerAccepted: true,
    );
    medicalDisclaimerAccepted = true;
    notifyListeners();
    return const ApiActionResult(success: true);
  }

  Future<ApiActionResult<void>> saveProfileV2Remote({
    String? fullName,
    String? email,
    int? heightCm,
    double? weightKg,
    int? age,
    GenderOption? gender,
    String? fitnessGoal,
  }) async {
    isSavingProfile = true;
    notifyListeners();
    try {
      if (_apiClient.hasAccessToken) {
        final res = await _apiClient.updateProfile(
          fullName: fullName,
          email: email,
          heightCm: heightCm,
          weightKg: weightKg,
          age: age,
          gender: gender?.apiValue,
          fitnessGoal: fitnessGoal,
        );
        if (res.success && res.data != null) {
          final userMap = res.data!['user'] as Map<String, dynamic>?;
          final benefits = (res.data!['unlockedBenefits'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList();
          if (userMap != null) {
            _applyUserPayload(userMap, benefits: benefits);
          }
          if (membership.isPremium) {
            await loadNutritionData(notify: false);
          }
          return const ApiActionResult(success: true);
        }
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorCode: res.errorCode,
          errorMessage: res.errorMessage ?? 'Không thể lưu hồ sơ.',
        );
      }

      // Offline calculation fallback
      final nextH = heightCm ?? profile.heightCm;
      final nextW = weightKg ?? profile.weightKg;
      final nextA = age ?? profile.age;
      final nextG = gender ?? profile.gender;
      final nextGoal = fitnessGoal ?? profile.goal;
      MifflinStJeorMetrics? metrics;
      if (nextH != null && nextW != null && nextA != null && nextG != null) {
        metrics = calculateMifflinStJeorDart(
          heightCm: nextH,
          weightKg: nextW,
          age: nextA,
          gender: nextG,
          fitnessGoal: nextGoal,
        );
      }
      profile = profile.copyWith(
        fullName: fullName ?? profile.fullName,
        email: email ?? profile.email,
        heightCm: nextH,
        weightKg: nextW,
        age: nextA,
        gender: nextG,
        goal: nextGoal,
        bmi: metrics?.bmi ?? profile.bmi,
        targetKcal: metrics?.targetKcal ?? profile.targetKcal,
        targetProteinG: metrics?.targetProteinG ?? profile.targetProteinG,
        profileCompleted: true,
      );
      return const ApiActionResult(success: true);
    } finally {
      isSavingProfile = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<NutritionTodaySummary>> logNutritionMealRemote({
    required String foodItemId,
    required int grams,
  }) async {
    isLoggingMeal = true;
    notifyListeners();
    try {
      final res = await _apiClient.logNutritionMeal(
        foodItemId: foodItemId,
        grams: grams,
      );
      if (res.success && res.data != null) {
        final summaryMap = res.data!['summary'] as Map<String, dynamic>?;
        if (summaryMap != null) {
          nutritionToday = _parseNutritionSummary(summaryMap);
        } else {
          await loadNutritionData(notify: false);
        }
        return ApiActionResult(success: true, data: nutritionToday);
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorCode: res.errorCode,
        errorMessage: res.errorMessage ?? 'Không thể thêm thực phẩm.',
      );
    } finally {
      isLoggingMeal = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<NutritionTodaySummary>> deleteNutritionMealRemote(
    String mealId,
  ) async {
    isLoggingMeal = true;
    notifyListeners();
    try {
      final res = await _apiClient.deleteNutritionMeal(mealId);
      if (res.success && res.data != null) {
        final summaryMap = res.data!['summary'] as Map<String, dynamic>?;
        if (summaryMap != null) {
          nutritionToday = _parseNutritionSummary(summaryMap);
        } else {
          await loadNutritionData(notify: false);
        }
        return ApiActionResult(success: true, data: nutritionToday);
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorCode: res.errorCode,
        errorMessage: res.errorMessage ?? 'Không thể xóa bữa ăn.',
      );
    } finally {
      isLoggingMeal = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<void>> bankSubscribeRemote({
    required String bankName,
    required String accountNumber,
    required bool autoRenewConsent,
  }) async {
    isCheckingOutB2c = true;
    notifyListeners();
    try {
      final res = await _apiClient.bankSubscribe(
        bankName: bankName,
        accountNumber: accountNumber,
        autoRenewConsent: autoRenewConsent,
      );
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorCode: res.errorCode,
          errorMessage: res.errorMessage ?? 'Liên kết ngân hàng thất bại.',
        );
      }
      await hydrateAuthenticatedSession(notify: false);
      return const ApiActionResult(success: true);
    } finally {
      isCheckingOutB2c = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<String>> cancelAutoRenewRemote() async {
    isCheckingOutB2c = true;
    notifyListeners();
    try {
      final res = await _apiClient.cancelAutoRenew();
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage ?? 'Không thể hủy gia hạn gói tháng.',
        );
      }
      await hydrateAuthenticatedSession(notify: false);
      return ApiActionResult(
        success: true,
        data: (res.data!['message'] as String?) ??
            'Đã hủy tự động gia hạn. Gói Premium còn hiệu lực đến hết hạn.',
      );
    } finally {
      isCheckingOutB2c = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<void>> wipeAccountDataRemote() async {
    if (isWipingData) {
      return const ApiActionResult(success: false, errorMessage: 'Đang xóa…');
    }
    isWipingData = true;
    notifyListeners();
    try {
      final res = await _apiClient.wipeMyData();
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage ?? 'Không thể xóa dữ liệu tài khoản.',
        );
      }
      final userMap = res.data!['user'] as Map<String, dynamic>?;
      final walletMap = res.data!['wallet'] as Map<String, dynamic>?;
      final benefits = (res.data!['unlockedBenefits'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList();
      if (userMap != null) {
        _applyUserPayload(userMap, homeGymMap: null, benefits: benefits);
      }
      _applyWalletPayload(walletMap);
      redeemedVouchers = [];
      walletTransactions = const [];
      nutritionToday = NutritionTodaySummary.empty;
      return const ApiActionResult(success: true);
    } finally {
      isWipingData = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<StartSessionResult>> startAiWorkoutSessionRemote(
    ExerciseItem exercise,
  ) async {
    if (isStartingAiSession) {
      return const ApiActionResult(
        success: false,
        errorMessage: 'Đang khởi tạo phiên tập…',
      );
    }
    isStartingAiSession = true;
    notifyListeners();
    try {
      if (!_apiClient.hasAccessToken) {
        final login = await _apiClient.loginDemoMember();
        if (login != null) {
          isAuthenticated = true;
          isDemoAuthConnected = true;
        }
      }
      final res = await _apiClient.startWorkoutSession(
        exerciseCode: exercise.exerciseCode,
        title: '${exercise.name} · AI Pose',
      );
      if (res.success && res.data != null) {
        final d = res.data!;
        final nextTurns =
            (d['aiTurnsRemaining'] as num?)?.toInt() ?? profile.aiTurnsRemaining;
        final unlimited = (d['isUnlimited'] as bool?) ?? membership.isPremium;
        profile = profile.copyWith(aiTurnsRemaining: nextTurns);
        if (!unlimited) {
          membership = _buildMembershipStatus(
            tierApi: 'FREE',
            unlockedBenefits: membership.unlockedBenefits,
            aiTurns: nextTurns,
          );
        }
        return ApiActionResult(
          success: true,
          data: StartSessionResult(
            sessionId: (d['sessionId'] as String?) ?? '',
            isUnlimited: unlimited,
            aiTurnsRemaining: nextTurns,
          ),
        );
      }
      if (res.errorCode == 'AI_QUOTA_EXCEEDED') {
        profile = profile.copyWith(aiTurnsRemaining: 0);
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorCode: res.errorCode,
        errorMessage: res.errorMessage ?? 'Không thể bắt đầu phiên tập AI.',
      );
    } finally {
      isStartingAiSession = false;
      notifyListeners();
    }
  }

  Future<void> loadTodayPlan({bool notify = true}) async {
    if (!_apiClient.hasAccessToken) return;
    final res = await _apiClient.fetchTodayPlan();
    if (res.success && res.data != null) {
      final d = res.data!;
      isSamplePlan = (d['isSamplePlan'] as bool?) ?? isSamplePlan;
      todayPlanTitle = (d['planTitle'] as String?) ?? 'Lộ trình chung';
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
        leaderboardGymName = (d['gymName'] as String?) ?? leaderboardGymName;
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
            redeemedAtLabel: _formatDateTimeLabel(m['redeemedAt'] as String?),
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
            createdAtLabel: _formatDateTimeLabel(m['createdAt'] as String?),
          );
        }).toList();
      }
      if (notify) notifyListeners();
    }
  }

  Future<ApiActionResult<String>> activateGymCodeRemote(String rawCode) async {
    final normalized = rawCode.trim().toUpperCase();
    if (normalized.isEmpty) {
      return const ApiActionResult(
        success: false,
        errorMessage: 'Vui lòng nhập mã kích hoạt từ phòng gym đối tác.',
      );
    }

    isActivatingCode = true;
    notifyListeners();
    try {
      final res = await _apiClient.activateGymCode(normalized);
      if (res.success && res.data != null) {
        final d = res.data!;
        final gymMap = d['gymPartner'] as Map<String, dynamic>?;
        final gymName = (gymMap?['name'] as String?) ?? 'FitGym Q.10';
        final bonus = (d['welcomeBonusFitPoints'] as num?)?.toInt() ?? 100;
        await hydrateAuthenticatedSession(notify: false);
        return ApiActionResult(
          success: true,
          data:
              'Kích hoạt thành công FitGo Premium B2B2C tài trợ bởi $gymName (+$bonus FitPoints)!',
        );
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorMessage: res.errorMessage ?? 'Không thể kích hoạt mã phòng gym.',
      );
    } finally {
      isActivatingCode = false;
      notifyListeners();
    }
  }

  Future<ApiActionResult<VoucherPreviewResult>> previewVoucherRemote(
    VoucherItem voucher,
  ) async {
    if (_apiClient.hasAccessToken) {
      final res = await _apiClient.previewVoucher(voucher.id);
      if (res.success && res.data != null) {
        final d = res.data!;
        return ApiActionResult(
          success: true,
          data: VoucherPreviewResult(
            voucherId: (d['voucherId'] as String?) ?? voucher.id,
            partnerName: (d['partnerName'] as String?) ?? voucher.brand,
            title: (d['title'] as String?) ?? voucher.title,
            costFitPoints:
                (d['costFitPoints'] as num?)?.toInt() ?? voucher.costPoints,
            balanceBefore: (d['balanceBefore'] as num?)?.toInt() ?? fitPoints,
            balanceAfter: (d['balanceAfter'] as num?)?.toInt() ??
                (fitPoints - voucher.costPoints),
            stock: (d['stock'] as num?)?.toInt() ?? voucher.stock,
            canRedeem: (d['canRedeem'] as bool?) ?? false,
            missingPoints: (d['missingPoints'] as num?)?.toInt() ?? 0,
          ),
        );
      }
      return ApiActionResult(
        success: false,
        statusCode: res.statusCode,
        errorMessage: res.errorMessage,
      );
    }

    final canRedeem = fitPoints >= voucher.costPoints && voucher.stock > 0;
    return ApiActionResult(
      success: true,
      data: VoucherPreviewResult(
        voucherId: voucher.id,
        partnerName: voucher.brand,
        title: voucher.title,
        costFitPoints: voucher.costPoints,
        balanceBefore: fitPoints,
        balanceAfter: fitPoints - voucher.costPoints,
        stock: voucher.stock,
        canRedeem: canRedeem,
        missingPoints: canRedeem ? 0 : (voucher.costPoints - fitPoints),
      ),
    );
  }

  Future<ApiActionResult<RedeemedVoucher>> redeemVoucherRemote(
    VoucherItem voucher,
  ) async {
    if (isRedeemingVoucher) {
      return const ApiActionResult(
        success: false,
        errorMessage: 'Đang xử lý đổi ưu đãi…',
      );
    }
    isRedeemingVoucher = true;
    notifyListeners();

    try {
      final res = await _apiClient.redeemVoucher(voucher.id);
      if (!res.success || res.data == null) {
        return ApiActionResult(
          success: false,
          statusCode: res.statusCode,
          errorMessage: res.errorMessage ?? 'Không thể đổi E-Voucher.',
        );
      }

      final d = res.data!;
      final walletMap = d['wallet'] as Map<String, dynamic>?;
      _applyWalletPayload(walletMap);

      final code = (d['redemptionCode'] as String?) ?? '';
      final redeemed = RedeemedVoucher(
        id: (d['redemptionId'] as String?) ?? code,
        voucher: voucher,
        qrCodeValue: (d['qrPayload'] as String?) ?? code,
        redemptionCode: code,
        costFitPoints:
            (d['costFitPoints'] as num?)?.toInt() ?? voucher.costPoints,
        status: (d['status'] as String?) ?? 'ISSUED',
        redeemedAtLabel: _formatDateTimeLabel(d['redeemedAt'] as String?),
      );

      await Future.wait([
        loadVouchers(notify: false),
        loadMyVouchers(notify: false),
        loadWalletTransactions(notify: false),
        loadLeaderboard(notify: false),
      ]);

      return ApiActionResult(success: true, data: redeemed);
    } finally {
      isRedeemingVoucher = false;
      notifyListeners();
    }
  }

  Future<WorkoutSubmissionResult> submitRealWorkoutSession(
    WorkoutSessionPayload payload,
  ) async {
    isSubmittingWorkout = true;
    notifyListeners();

    try {
      final apiRes = await _apiClient.submitWorkoutSession(payload);
      if (apiRes.success && apiRes.data != null) {
        final d = apiRes.data!;
        final walletMap = d['wallet'] as Map<String, dynamic>?;
        _applyWalletPayload(walletMap);

        final pointsAwarded = (d['pointsAwarded'] as num?)?.toInt() ?? 0;
        final rawPoints = (d['rawPoints'] as num?)?.toInt() ?? pointsAwarded;
        final multiplier =
            (d['multiplier'] as num?)?.toInt() ?? (membership.isPremium ? 2 : 1);
        final capped = (d['capped'] as bool?) ?? false;
        dailyEarnedPoints =
            (d['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
        dailyCap = (d['dailyCap'] as num?)?.toInt() ?? dailyCap;
        final remainingCap = (d['remainingDailyCap'] as num?)?.toInt() ??
            (dailyCap - dailyEarnedPoints).clamp(0, dailyCap);
        streakDays = (d['streakDays'] as num?)?.toInt() ?? streakDays;

        await Future.wait([
          loadWalletTransactions(notify: false),
          loadLeaderboard(notify: false),
        ]);

        return WorkoutSubmissionResult(
          syncedToBackend: true,
          statusMessage: capped
              ? 'Đã lưu phiên tập! Chạm trần $dailyCap FitPoints/ngày.'
              : 'Đã lưu phiên tập và cộng +$pointsAwarded FitPoints vào ví.',
          exerciseCode: payload.exerciseCode,
          repCount: payload.repCount,
          accuracyScore: payload.accuracyScore,
          postureErrors: payload.postureErrors,
          pointsAwarded: pointsAwarded,
          rawPoints: rawPoints,
          multiplier: multiplier,
          capped: capped,
          dailyEarned: dailyEarnedPoints,
          dailyCap: dailyCap,
          remainingDailyCap: remainingCap,
          streakDays: streakDays,
          walletBalance: fitPoints,
          payloadByteSize: payload.payloadByteSize,
        );
      }

      return WorkoutSubmissionResult(
        syncedToBackend: false,
        statusMessage:
            apiRes.errorMessage ?? 'Không thể đồng bộ buổi tập lên máy chủ.',
        exerciseCode: payload.exerciseCode,
        repCount: payload.repCount,
        accuracyScore: payload.accuracyScore,
        postureErrors: payload.postureErrors,
        pointsAwarded: 0,
        rawPoints: 0,
        multiplier: membership.isPremium ? 2 : 1,
        capped: false,
        dailyEarned: dailyEarnedPoints,
        dailyCap: dailyCap,
        remainingDailyCap: (dailyCap - dailyEarnedPoints).clamp(0, dailyCap),
        streakDays: streakDays,
        walletBalance: fitPoints,
        payloadByteSize: payload.payloadByteSize,
      );
    } finally {
      isSubmittingWorkout = false;
      notifyListeners();
    }
  }
}
