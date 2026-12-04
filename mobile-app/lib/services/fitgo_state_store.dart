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

  late ExerciseItem selectedExercise;
  late int repCount;
  late int sessionPoints;
  late AiPoseMode aiMode;
  late bool soundEnabled;
  late bool isDemoAuthConnected;
  late bool isSubmittingWorkout;
  late AiFeedback aiFeedback;
  late List<RedeemedVoucher> redeemedVouchers;
  late bool medicalDisclaimerAccepted;
  ApiHealthStatus apiHealth = const ApiHealthStatus(
    online: false,
    dbStatus: 'đang kiểm tra…',
    redisStatus: 'đang kiểm tra…',
  );

  bool get isSimulationMode => aiMode == AiPoseMode.simulation;

  void _resetInternal({bool notify = true}) {
    profile = const UserProfile(
      fullName: 'Minh Khôi',
      goal: 'Giảm mỡ & Tăng cơ bền vững',
      experienceLevel: 'Người mới tập (0–3 tháng)',
      sessionsPerWeek: 3,
      profileCompleted: false,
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

    selectedExercise = FitGoSeedData.exercises.first;
    repCount = 0;
    sessionPoints = 0;
    aiMode = AiPoseMode.camera;
    soundEnabled = true;
    isDemoAuthConnected = _apiClient.hasAccessToken;
    isSubmittingWorkout = false;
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

  void resetDemo() {
    _apiClient.clearAccessToken();
    _resetInternal(notify: true);
    refreshHealth();
  }

  Future<void> refreshHealth() async {
    apiHealth = await _apiClient.checkHealth();
    if (apiHealth.online && !isDemoAuthConnected) {
      await ensureDemoMemberConnected(notify: false);
    }
    notifyListeners();
  }

  Future<bool> ensureDemoMemberConnected({bool notify = true}) async {
    final loginData = await _apiClient.loginDemoMember();
    if (loginData == null) {
      isDemoAuthConnected = false;
      if (notify) notifyListeners();
      return false;
    }

    isDemoAuthConnected = true;
    final userMap = loginData['user'] as Map<String, dynamic>?;
    final walletMap = loginData['wallet'] as Map<String, dynamic>?;

    if (userMap != null) {
      streakDays = (userMap['streakDays'] as num?)?.toInt() ?? streakDays;
    }
    if (walletMap != null) {
      fitPoints = (walletMap['balanceFitPoints'] as num?)?.toInt() ?? fitPoints;
      dailyEarnedPoints =
          (walletMap['dailyEarned'] as num?)?.toInt() ?? dailyEarnedPoints;
      dailyCap = (walletMap['dailyCap'] as num?)?.toInt() ?? dailyCap;
    }

    if (notify) notifyListeners();
    return true;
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
    notifyListeners();
  }

  String? activateGymCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return 'Vui lòng nhập mã phòng gym hoặc bấm mã mẫu FITGOGYM26.';
    }
    if (!FitGoSeedData.validGymCodes.contains(code)) {
      return 'Mã "$code" không hợp lệ trong bản Demo. Hãy thử FITGOGYM26.';
    }

    membership = MembershipStatus(
      tier: MembershipTier.b2b2cGym,
      title: 'FitGo Premium B2B2C',
      badgeText: 'Tài trợ bởi FitGym Q.10',
      description:
          'Mã $code hợp lệ! Phòng gym đối tác đã tài trợ toàn bộ đặc quyền FitGo Premium cho bạn.',
      partnerGymName: 'FitGym Fitness & Yoga Q.10',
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

  void activateB2cPlan(B2cPlanOption plan) {
    membership = MembershipStatus(
      tier: MembershipTier.b2cPersonal,
      title: 'FitGo Premium Cá nhân (${plan.priceText}${plan.periodText})',
      badgeText: 'Gói B2C • Dùng thử 7 ngày',
      description:
          'Đã kích hoạt ${plan.name}. Thanh toán qua Google Play / Apple IAP (Chế độ dùng thử).',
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
        apiHealth = const ApiHealthStatus(
          online: true,
          dbStatus: 'connected',
          redisStatus: 'connected',
        );

        repCount = 0;
        sessionPoints = 0;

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
      final isCapped = awarded < rawPts || (dailyEarnedPoints >= dailyCap && rawPts > 0);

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

  RedeemedVoucher? redeemVoucher(VoucherItem voucher) {
    if (fitPoints < voucher.costPoints) {
      return null;
    }
    fitPoints -= voucher.costPoints;
    final codeNum = 100000 + (DateTime.now().millisecondsSinceEpoch % 899999);
    final redeemed = RedeemedVoucher(
      id: 'rv-${DateTime.now().microsecondsSinceEpoch}',
      voucher: voucher,
      qrCodeValue: 'FG-$codeNum',
      redeemedAtLabel: 'Vừa đổi hôm nay',
    );
    redeemedVouchers = [redeemed, ...redeemedVouchers];
    notifyListeners();
    return redeemed;
  }
}
