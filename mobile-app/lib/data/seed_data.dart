import '../models/fitgo_models.dart';

class FitGoSeedData {
  static const int initialPoints = 1250;
  static const int dailyPointsCap = 500;
  static const int initialDailyEarned = 0;
  static const int initialStreakDays = 6;

  static const List<String> validGymCodes = [
    'FITGOGYM26',
    'FITGO2026',
    'BACHKHOA',
  ];

  static const List<B2cPlanOption> b2cPlans = [
    B2cPlanOption(
      id: 'b2c-1m',
      name: 'Gói 1 Tháng Linh hoạt',
      priceText: '79.000đ',
      periodText: '/tháng',
      highlightNote: 'Phổ biến nhất (36,7% khảo sát)',
    ),
    B2cPlanOption(
      id: 'b2c-3m',
      name: 'Gói 3 Tháng Bứt phá',
      priceText: '199.000đ',
      periodText: '/3 tháng',
      highlightNote: 'Tiết kiệm 16%',
    ),
    B2cPlanOption(
      id: 'b2c-12m',
      name: 'Gói 12 Tháng Kỷ luật',
      priceText: '599.000đ',
      periodText: '/năm',
      highlightNote: 'Chỉ ~50.000đ/tháng',
    ),
  ];

  static const List<ExerciseItem> exercises = [
    ExerciseItem(
      id: 'squat',
      exerciseCode: 'SQUAT',
      orderLabel: '01',
      name: 'Bodyweight Squat',
      targetMuscles: 'Đùi trước & Mông',
      prescription: '3 hiệp × 12 lần',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary: 'Đặt máy ngang hông cách 1,5–2m, góc nghiêng 45°, thấy rõ toàn thân.',
      safetyNote: 'Giữ lưng thẳng tự nhiên, gối mở nhẹ theo mũi chân, không sập gối vào trong.',
    ),
    ExerciseItem(
      id: 'pushup',
      exerciseCode: 'PUSHUP',
      orderLabel: '02',
      name: 'Standard Push-up',
      targetMuscles: 'Ngực, Vai & Tay sau',
      prescription: '3 hiệp × 10 lần',
      targetReps: 10,
      pointsPerRep: 12,
      guideSummary: 'Đặt máy ngang thân người trên sàn cách 1,5–2m để bắt trọn góc khuỷu tay.',
      safetyNote: 'Siết cơ bụng, giữ vai – hông – cổ chân thành một đường thẳng, không võng thắt lưng.',
    ),
    ExerciseItem(
      id: 'plank',
      exerciseCode: 'PLANK',
      orderLabel: '03',
      name: 'Forearm Plank',
      targetMuscles: 'Cơ bụng lõi (Core)',
      prescription: '3 hiệp × 30 giây',
      targetReps: 30,
      pointsPerRep: 2,
      guideSummary: 'Đặt máy ngang hông để đo thẳng hàng Vai – Hông – Cổ chân.',
      safetyNote: 'Không hạ hông quá thấp hoặc đẩy mông quá cao; duy trì nhịp thở đều.',
      isHoldExercise: true,
    ),
    ExerciseItem(
      id: 'lunge',
      exerciseCode: 'LUNGE',
      orderLabel: '04',
      name: 'Forward Lunge',
      targetMuscles: 'Đùi trước & Thăng bằng',
      prescription: '3 hiệp × 10 lần/chân',
      targetReps: 10,
      pointsPerRep: 12,
      guideSummary: 'Đặt máy chếch 45° phía trước cách 1,5–2m để theo dõi độ gập hai gối.',
      safetyNote: 'Giữ thân trên thẳng đứng, gối trước không vượt quá mũi chân quá mức.',
    ),
  ];

  /// Danh sách E-Voucher thuộc 3 nhóm đối tác chính thức
  static const List<VoucherItem> vouchers = [
    // Nhóm 1: F&B
    VoucherItem(
      id: 'v-phuclong',
      brand: 'Phúc Long',
      category: VoucherCategory.fnb,
      title: 'Giảm 25.000đ Trà Ô Long / Matcha ít đường',
      subtitle: 'Áp dụng toàn hệ thống Phúc Long Coffee & Tea',
      costPoints: 350,
    ),
    VoucherItem(
      id: 'v-freshbowl',
      brand: 'FreshBowl Healthy',
      category: VoucherCategory.fnb,
      title: 'Giảm 30.000đ Combo Ức Gà Gạo Lứt',
      subtitle: 'Áp dụng tại cửa hàng & đặt giao hàng',
      costPoints: 400,
    ),
    VoucherItem(
      id: 'v-jollibee',
      brand: 'Jollibee',
      category: VoucherCategory.fnb,
      title: 'Tặng 01 Phần Gà Không Xương + Nước Suối',
      subtitle: 'Bù đạm nhanh sau buổi tập tại cửa hàng',
      costPoints: 420,
    ),
    VoucherItem(
      id: 'v-lotteria',
      brand: 'Lotteria',
      category: VoucherCategory.fnb,
      title: 'Giảm 25.000đ Salad Ức Gà & Súp Dinh Dưỡng',
      subtitle: 'Hạn sử dụng 14 ngày từ lúc đổi mã QR',
      costPoints: 380,
    ),
    // Nhóm 2: Dinh dưỡng & Siêu thị
    VoucherItem(
      id: 'v-wheystore',
      brand: 'WheyStore VN',
      category: VoucherCategory.nutritionRetail,
      title: 'Giảm 15% Whey Isolate 2lbs + Tặng Shaker',
      subtitle: 'Đổi trực tiếp tại cửa hàng hoặc nhập mã online',
      costPoints: 800,
    ),
    VoucherItem(
      id: 'v-coopmart',
      brand: 'Co.opmart',
      category: VoucherCategory.nutritionRetail,
      title: 'Phiếu mua hàng 30.000đ Thực phẩm Tươi sống',
      subtitle: 'Áp dụng quầy thịt, cá, rau củ tại Co.opmart',
      costPoints: 450,
    ),
    VoucherItem(
      id: 'v-winmart',
      brand: 'WinMart',
      category: VoucherCategory.nutritionRetail,
      title: 'Giảm 20.000đ Sữa chua Hy Lạp & Trái cây',
      subtitle: 'Áp dụng hóa đơn từ 100.000đ tại WinMart',
      costPoints: 300,
    ),
    // Nhóm 3: Đồ tập thể thao
    VoucherItem(
      id: 'v-coolmate',
      brand: 'Coolmate Active',
      category: VoucherCategory.sportswear,
      title: 'Voucher 50.000đ Đồ tập Gym Dry-Tech',
      subtitle: 'Áp dụng đơn từ 299.000đ dòng thể thao Active',
      costPoints: 600,
    ),
  ];

  static const MealSuggestion dinnerSuggestion = MealSuggestion(
    title: 'Cơm gạo lứt ức gà áp chảo + Bông cải',
    calories: 520,
    proteinGrams: 45,
    tag: 'Gợi ý bữa tối sau tập • Bản địa hóa món Việt',
  );

  static const List<LeaderboardEntry> baseLeaderboard = [
    LeaderboardEntry(
      rank: 1,
      name: 'Trần Bảo Ngọc',
      streakDays: 14,
      aiAccuracy: 98,
      points: 2480,
    ),
    LeaderboardEntry(
      rank: 2,
      name: 'Lê Hoàng Nam',
      streakDays: 9,
      aiAccuracy: 94,
      points: 1820,
    ),
  ];
}
