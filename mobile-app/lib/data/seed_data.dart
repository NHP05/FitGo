import '../models/fitgo_models.dart';

class FitGoSeedData {
  static const int initialPoints = 1250;
  static const int dailyPointsCap = 500;
  static const int initialDailyEarned = 0;
  static const int initialStreakDays = 6;

  static const List<String> validGymCodes = [
    'FITGOGYM26',
    'FITGO-Q10-002',
    'FITGO-Q10-003',
  ];

  static const List<B2cPlanOption> b2cPlans = [
    B2cPlanOption(
      id: 'MONTHLY_79K',
      planCode: 'MONTHLY_79K',
      name: 'Gói 1 Tháng Linh hoạt',
      priceText: '79.000đ',
      periodText: '/tháng',
      highlightNote: 'Phổ biến nhất cho người mới bắt đầu',
      amountVnd: 79000,
      durationDays: 30,
    ),
    B2cPlanOption(
      id: 'QUARTERLY_199K',
      planCode: 'QUARTERLY_199K',
      name: 'Gói 3 Tháng Bứt phá',
      priceText: '199.000đ',
      periodText: '/3 tháng',
      highlightNote: 'Tiết kiệm 16% so với gói tháng',
      amountVnd: 199000,
      durationDays: 90,
    ),
    B2cPlanOption(
      id: 'YEARLY_599K',
      planCode: 'YEARLY_599K',
      name: 'Gói 12 Tháng Kỷ luật',
      priceText: '599.000đ',
      periodText: '/năm',
      highlightNote: 'Chỉ ~50.000đ/tháng',
      amountVnd: 599000,
      durationDays: 365,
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
      guideSummary:
          'Đặt máy ngang hông cách 1,5–2m, góc nghiêng 45°, thấy rõ toàn thân.',
      safetyNote:
          'Giữ lưng thẳng tự nhiên, gối mở nhẹ theo mũi chân, không sập gối vào trong.',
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
      guideSummary:
          'Đặt máy ngang thân người trên sàn cách 1,5–2m để bắt trọn góc khuỷu tay.',
      safetyNote:
          'Siết cơ bụng, giữ vai – hông – cổ chân thành một đường thẳng, không võng thắt lưng.',
    ),
    ExerciseItem(
      id: 'plank',
      exerciseCode: 'PLANK',
      orderLabel: '03',
      name: 'Forearm Plank',
      targetMuscles: 'Cơ bụng lõi (Core)',
      prescription: '3 hiệp × 45 giây',
      targetReps: 45,
      pointsPerRep: 2,
      guideSummary:
          'Đặt máy ngang hông để đo thẳng hàng Vai – Hông – Cổ chân.',
      safetyNote:
          'Không hạ hông quá thấp hoặc đẩy mông quá cao; duy trì nhịp thở đều.',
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
      guideSummary:
          'Đặt máy chếch 45° phía trước cách 1,5–2m để theo dõi độ gập hai gối.',
      safetyNote:
          'Giữ thân trên thẳng đứng, gối trước không vượt quá mũi chân quá mức.',
    ),
  ];

  /// Danh sách E-Voucher thuộc 3 nhóm đối tác chính thức (khớp seed PostgreSQL)
  static const List<VoucherItem> vouchers = [
    // Nhóm 1: F&B
    VoucherItem(
      id: 'v-lotteria',
      code: 'v-lotteria',
      brand: 'Lotteria',
      category: VoucherCategory.fnb,
      title: 'Ưu đãi Salad & Nước khoáng giảm 25.000đ',
      subtitle: 'Hạn sử dụng 14 ngày từ thời điểm đổi E-Voucher.',
      costPoints: 300,
      stock: 90,
      discountLabel: 'Giảm 25.000đ',
    ),
    VoucherItem(
      id: 'v-phuclong',
      code: 'v-phuclong',
      brand: 'Phúc Long',
      category: VoucherCategory.fnb,
      title: 'Giảm 30.000đ trà/cà phê',
      subtitle: 'Áp dụng tại toàn hệ thống Phúc Long Coffee & Tea cho đơn từ 60.000đ.',
      costPoints: 400,
      stock: 100,
      discountLabel: 'Giảm 30.000đ',
    ),
    VoucherItem(
      id: 'v-jollibee',
      code: 'v-jollibee',
      brand: 'Jollibee',
      category: VoucherCategory.fnb,
      title: 'Combo Ức gà Healthy giảm 35.000đ',
      subtitle: 'Xuất trình mã QR tại quầy Jollibee để nhận ưu đãi phần ăn giàu đạm.',
      costPoints: 450,
      stock: 80,
      discountLabel: 'Giảm 35.000đ',
    ),
    VoucherItem(
      id: 'v-freshbowl',
      code: 'v-freshbowl',
      brand: 'FreshBowl Healthy',
      category: VoucherCategory.fnb,
      title: 'Giảm 40.000đ Poke Bowl',
      subtitle: 'Áp dụng cho toàn bộ thực đơn Poke Bowl ức gà / cá hồi tươi.',
      costPoints: 500,
      stock: 75,
      discountLabel: 'Giảm 40.000đ',
    ),
    // Nhóm 2: Dinh dưỡng & Siêu thị
    VoucherItem(
      id: 'v-winmart',
      code: 'v-winmart',
      brand: 'WinMart',
      category: VoucherCategory.nutritionRetail,
      title: 'Giảm 30.000đ rau củ/ức gà',
      subtitle: 'Áp dụng tại WinMart / WinMart+ cho hóa đơn thực phẩm tươi sạch từ 100.000đ.',
      costPoints: 400,
      stock: 70,
      discountLabel: 'Giảm 30.000đ',
    ),
    VoucherItem(
      id: 'v-coopmart',
      code: 'v-coopmart',
      brand: 'Co.opmart',
      category: VoucherCategory.nutritionRetail,
      title: 'Phiếu mua thực phẩm sạch 50.000đ',
      subtitle: 'Áp dụng tại quầy thịt, trứng, cá và rau củ tươi sống trên hệ thống Co.opmart.',
      costPoints: 600,
      stock: 60,
      discountLabel: 'Phiếu 50.000đ',
    ),
    VoucherItem(
      id: 'v-wheystore',
      code: 'v-wheystore',
      brand: 'WheyStore VN',
      category: VoucherCategory.nutritionRetail,
      title: 'Giảm 100.000đ Whey/BCAA',
      subtitle: 'Áp dụng tại cửa hàng và đặt hàng trực tuyến cho đơn Whey Isolate hoặc BCAA.',
      costPoints: 800,
      stock: 50,
      discountLabel: 'Giảm 100.000đ',
    ),
    // Nhóm 3: Đồ tập thể thao
    VoucherItem(
      id: 'v-coolmate',
      code: 'v-coolmate',
      brand: 'Coolmate Active',
      category: VoucherCategory.sportswear,
      title: 'Giảm 80.000đ áo/quần tập Active',
      subtitle: 'Áp dụng cho dòng trang phục thể thao nhanh khô Coolmate Active.',
      costPoints: 700,
      stock: 45,
      discountLabel: 'Giảm 80.000đ',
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
      aiAccuracy: 94,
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
