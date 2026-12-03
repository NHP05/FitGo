import 'package:flutter/foundation.dart';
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
  late int streakDays;
  late int currentCalories;
  late int currentProtein;
  late int currentCarbs;
  late int currentFat;
  late bool mealLogged;

  late ExerciseItem selectedExercise;
  late int repCount;
  late int sessionPoints;
  late bool isSimulationMode;
  late AiFeedback aiFeedback;
  late List<RedeemedVoucher> redeemedVouchers;
  late bool medicalDisclaimerAccepted;
  ApiHealthStatus apiHealth = const ApiHealthStatus(
    online: false,
    dbStatus: 'đang kiểm tra…',
    redisStatus: 'đang kiểm tra…',
  );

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
    streakDays = FitGoSeedData.initialStreakDays;
    currentCalories = 1450;
    currentProtein = 112;
    currentCarbs = 165;
    currentFat = 38;
    mealLogged = false;

    selectedExercise = FitGoSeedData.exercises.first;
    repCount = 8;
    sessionPoints = 200;
    isSimulationMode = true;
    aiFeedback = const AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Tư thế rất ổn định! Giữ ngực mở và hạ hông sâu thêm chút nữa nhé.',
      kneeAngleLabel: '92° (Chuẩn)',
      backAngleLabel: '168° (Thẳng)',
      accuracyPercent: 96,
    );
    redeemedVouchers = [];
    medicalDisclaimerAccepted = true;
    if (notify) {
      notifyListeners();
    }
  }

  void resetDemo() {
    _resetInternal(notify: true);
    refreshHealth();
  }

  Future<void> refreshHealth() async {
    apiHealth = await _apiClient.checkHealth();
    notifyListeners();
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
      kneeAngleLabel: '175° (Chuẩn bị)',
      backAngleLabel: '172° (Thẳng)',
      accuracyPercent: 95,
    );
    notifyListeners();
  }

  void toggleAiMode(bool simulation) {
    isSimulationMode = simulation;
    notifyListeners();
  }

  /// Returns warning message if Daily Cap reached, otherwise null.
  String? simulateGoodRep() {
    repCount = (repCount + 1).clamp(0, selectedExercise.targetReps);
    const rewardPerRep = 25;
    final remainingCap = FitGoSeedData.dailyPointsCap - dailyEarnedPoints;

    if (remainingCap <= 0) {
      aiFeedback = const AiFeedback(
        isFormCorrect: true,
        coachingMessage:
            'Rep chuẩn lắm! Bạn đã chạm trần 300 FitPoints/ngày (Daily Cap) để đảm bảo tập luyện lành mạnh nhé.',
        kneeAngleLabel: '90° (Đạt chuẩn)',
        backAngleLabel: '170° (Thẳng)',
        accuracyPercent: 98,
      );
      notifyListeners();
      return 'Đã đạt trần 300 FitPoints/ngày (Daily Cap chống gian lận).';
    }

    final granted = rewardPerRep <= remainingCap ? rewardPerRep : remainingCap;
    fitPoints += granted;
    dailyEarnedPoints += granted;
    sessionPoints += granted;

    aiFeedback = AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Tuyệt vời! Rep #$repCount chuẩn kỹ thuật (+$granted FitPoints). Giữ nhịp thở đều nhé!',
      kneeAngleLabel: '90° (Đạt chuẩn)',
      backAngleLabel: '170° (Thẳng)',
      accuracyPercent: 98,
    );
    notifyListeners();
    return null;
  }

  void simulateBadPosture() {
    aiFeedback = const AiFeedback(
      isFormCorrect: false,
      coachingMessage:
          'Hạ hông thêm chút nữa và giữ lưng thẳng nhé, bạn sắp hoàn thành hiệp này rồi!',
      kneeAngleLabel: '124° (Chưa đủ sâu)',
      backAngleLabel: '141° (Hơi gù lưng)',
      accuracyPercent: 68,
    );
    notifyListeners();
  }

  void retryAiSet() {
    repCount = 0;
    sessionPoints = 0;
    aiFeedback = const AiFeedback(
      isFormCorrect: true,
      coachingMessage:
          'Đã đặt lại hiệp tập! Hít sâu, siết nhẹ cơ bụng và bắt đầu Rep đầu tiên cùng FitGo.',
      kneeAngleLabel: '176° (Sẵn sàng)',
      backAngleLabel: '172° (Thẳng)',
      accuracyPercent: 95,
    );
    notifyListeners();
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
