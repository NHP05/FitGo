enum MembershipTier {
  freemium,
  b2b2cGym,
  b2cPersonal,
}

enum GenderOption {
  male,
  female;

  String get apiValue => this == GenderOption.male ? 'MALE' : 'FEMALE';
  String get label => this == GenderOption.male ? 'Nam' : 'Nữ';

  static GenderOption fromApi(String? raw) {
    if (raw?.toUpperCase() == 'FEMALE') return GenderOption.female;
    return GenderOption.male;
  }
}

enum ExerciseGroupCode {
  leg,
  chest,
  shoulder,
  core;

  String get apiValue {
    switch (this) {
      case ExerciseGroupCode.leg:
        return 'LEG';
      case ExerciseGroupCode.chest:
        return 'CHEST';
      case ExerciseGroupCode.shoulder:
        return 'SHOULDER';
      case ExerciseGroupCode.core:
        return 'CORE';
    }
  }

  String get label {
    switch (this) {
      case ExerciseGroupCode.leg:
        return 'Tập chân';
      case ExerciseGroupCode.chest:
        return 'Tập ngực';
      case ExerciseGroupCode.shoulder:
        return 'Tập vai';
      case ExerciseGroupCode.core:
        return 'Tập bụng';
    }
  }

  static ExerciseGroupCode fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'CHEST':
        return ExerciseGroupCode.chest;
      case 'SHOULDER':
        return ExerciseGroupCode.shoulder;
      case 'CORE':
        return ExerciseGroupCode.core;
      case 'LEG':
      default:
        return ExerciseGroupCode.leg;
    }
  }
}

enum AiPoseMode {
  camera,
  video,
  simulation,
}

enum VoucherCategory {
  fnb,
  nutritionRetail,
  sportswear,
}

extension VoucherCategoryLabel on VoucherCategory {
  String get label {
    switch (this) {
      case VoucherCategory.fnb:
        return 'F&B';
      case VoucherCategory.nutritionRetail:
        return 'Dinh dưỡng & Siêu thị';
      case VoucherCategory.sportswear:
        return 'Đồ tập thể thao';
    }
  }

  String get apiValue {
    switch (this) {
      case VoucherCategory.fnb:
        return 'F_AND_B';
      case VoucherCategory.nutritionRetail:
        return 'NUTRITION_MART';
      case VoucherCategory.sportswear:
        return 'APPAREL';
    }
  }

  static VoucherCategory fromApi(String? raw) {
    switch (raw) {
      case 'NUTRITION_MART':
        return VoucherCategory.nutritionRetail;
      case 'APPAREL':
        return VoucherCategory.sportswear;
      case 'F_AND_B':
      default:
        return VoucherCategory.fnb;
    }
  }
}

class MifflinStJeorMetrics {
  const MifflinStJeorMetrics({
    required this.bmi,
    required this.bmr,
    required this.tdee,
    required this.targetKcal,
    required this.targetProteinG,
  });

  final double bmi;
  final int bmr;
  final int tdee;
  final int targetKcal;
  final int targetProteinG;
}

MifflinStJeorMetrics calculateMifflinStJeorDart({
  required int heightCm,
  required double weightKg,
  required int age,
  required GenderOption gender,
  required String fitnessGoal,
}) {
  final bmr =
      10 * weightKg + 6.25 * heightCm - 5 * age + (gender == GenderOption.male ? 5 : -161);
  final tdee = (bmr * 1.4).round();
  final int delta;
  if (fitnessGoal == 'Giảm mỡ') {
    delta = -400;
  } else if (fitnessGoal == 'Tăng cơ') {
    delta = 300;
  } else if (fitnessGoal == 'Giữ dáng') {
    delta = 0;
  } else {
    delta = 150;
  }
  final targetKcal = (tdee + delta).clamp(800, 10000);
  final heightM = heightCm / 100.0;
  final bmi = double.parse((weightKg / (heightM * heightM)).toStringAsFixed(1));
  final targetProteinG = (weightKg * 1.8).round();

  return MifflinStJeorMetrics(
    bmi: bmi,
    bmr: bmr.round(),
    tdee: tdee,
    targetKcal: targetKcal,
    targetProteinG: targetProteinG,
  );
}

class ApiActionResult<T> {
  const ApiActionResult({
    required this.success,
    this.data,
    this.statusCode = 0,
    this.errorCode,
    this.errorMessage,
  });

  final bool success;
  final T? data;
  final int statusCode;
  final String? errorCode;
  final String? errorMessage;
}

class UserProfile {
  const UserProfile({
    this.email = '',
    required this.fullName,
    required this.goal,
    required this.experienceLevel,
    required this.sessionsPerWeek,
    required this.profileCompleted,
    this.heightCm,
    this.weightKg,
    this.age,
    this.gender,
    this.bmi,
    this.targetKcal,
    this.targetProteinG,
    this.aiTurnsRemaining = 10,
    this.linkedBankName,
    this.linkedBankLast4,
    this.linkedBankDisplay,
    this.autoRenew = false,
    this.daysRemaining,
    this.isExpiringSoon = false,
    this.membershipExpiresAtIso,
    this.medicalDisclaimerAccepted = false,
    this.privacyConsentAccepted = false,
    this.homeGymName,
  });

  final String email;
  final String fullName;
  final String goal;
  final String experienceLevel;
  final int sessionsPerWeek;
  final bool profileCompleted;
  final int? heightCm;
  final double? weightKg;
  final int? age;
  final GenderOption? gender;
  final double? bmi;
  final int? targetKcal;
  final int? targetProteinG;
  final int aiTurnsRemaining;
  final String? linkedBankName;
  final String? linkedBankLast4;
  final String? linkedBankDisplay;
  final bool autoRenew;
  final int? daysRemaining;
  final bool isExpiringSoon;
  final String? membershipExpiresAtIso;
  final bool medicalDisclaimerAccepted;
  final bool privacyConsentAccepted;
  final String? homeGymName;

  bool get hasBodyProfile =>
      heightCm != null &&
      weightKg != null &&
      age != null &&
      targetKcal != null;

  UserProfile copyWith({
    String? email,
    String? fullName,
    String? goal,
    String? experienceLevel,
    int? sessionsPerWeek,
    bool? profileCompleted,
    int? heightCm,
    double? weightKg,
    int? age,
    GenderOption? gender,
    double? bmi,
    int? targetKcal,
    int? targetProteinG,
    int? aiTurnsRemaining,
    String? linkedBankName,
    String? linkedBankLast4,
    String? linkedBankDisplay,
    bool? autoRenew,
    int? daysRemaining,
    bool? isExpiringSoon,
    String? membershipExpiresAtIso,
    bool? medicalDisclaimerAccepted,
    bool? privacyConsentAccepted,
    String? homeGymName,
  }) {
    return UserProfile(
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      goal: goal ?? this.goal,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      bmi: bmi ?? this.bmi,
      targetKcal: targetKcal ?? this.targetKcal,
      targetProteinG: targetProteinG ?? this.targetProteinG,
      aiTurnsRemaining: aiTurnsRemaining ?? this.aiTurnsRemaining,
      linkedBankName: linkedBankName ?? this.linkedBankName,
      linkedBankLast4: linkedBankLast4 ?? this.linkedBankLast4,
      linkedBankDisplay: linkedBankDisplay ?? this.linkedBankDisplay,
      autoRenew: autoRenew ?? this.autoRenew,
      daysRemaining: daysRemaining ?? this.daysRemaining,
      isExpiringSoon: isExpiringSoon ?? this.isExpiringSoon,
      membershipExpiresAtIso:
          membershipExpiresAtIso ?? this.membershipExpiresAtIso,
      medicalDisclaimerAccepted:
          medicalDisclaimerAccepted ?? this.medicalDisclaimerAccepted,
      privacyConsentAccepted:
          privacyConsentAccepted ?? this.privacyConsentAccepted,
      homeGymName: homeGymName ?? this.homeGymName,
    );
  }
}

class MembershipStatus {
  const MembershipStatus({
    required this.tier,
    required this.title,
    required this.badgeText,
    required this.description,
    required this.unlockedBenefits,
    this.partnerGymName,
    this.activatedCode,
    this.expiresAtLabel,
  });

  final MembershipTier tier;
  final String title;
  final String badgeText;
  final String description;
  final List<String> unlockedBenefits;
  final String? partnerGymName;
  final String? activatedCode;
  final String? expiresAtLabel;

  bool get isPremium => tier != MembershipTier.freemium;
}

class PlanComparisonRowModel {
  const PlanComparisonRowModel({
    required this.feature,
    required this.freeValue,
    required this.premiumValue,
    required this.freeIncluded,
    required this.premiumIncluded,
  });

  final String feature;
  final String freeValue;
  final String premiumValue;
  final bool freeIncluded;
  final bool premiumIncluded;
}

class B2cPlanOption {
  const B2cPlanOption({
    required this.id,
    this.planCode = 'MONTHLY_79K',
    required this.name,
    required this.priceText,
    required this.periodText,
    required this.highlightNote,
    this.amountVnd = 79000,
    this.durationDays = 30,
  });

  final String id;
  final String planCode;
  final String name;
  final String priceText;
  final String periodText;
  final String highlightNote;
  final int amountVnd;
  final int durationDays;
}

class B2cOrderReceipt {
  const B2cOrderReceipt({
    required this.orderCode,
    required this.planCode,
    required this.amountVnd,
    required this.durationDays,
    required this.paymentProvider,
    required this.status,
    this.expiresAtLabel,
  });

  final String orderCode;
  final String planCode;
  final int amountVnd;
  final int durationDays;
  final String paymentProvider;
  final String status;
  final String? expiresAtLabel;
}

class ExerciseItem {
  const ExerciseItem({
    required this.id,
    required this.exerciseCode,
    required this.orderLabel,
    required this.name,
    this.groupCode = ExerciseGroupCode.leg,
    this.groupName = 'Tập chân',
    this.videoUrl,
    this.isTodayFeatured = false,
    required this.targetMuscles,
    required this.prescription,
    required this.targetReps,
    required this.pointsPerRep,
    required this.guideSummary,
    required this.safetyNote,
    this.isHoldExercise = false,
  });

  final String id;
  final String exerciseCode;
  final String orderLabel;
  final String name;
  final ExerciseGroupCode groupCode;
  final String groupName;
  final String? videoUrl;
  final bool isTodayFeatured;
  final String targetMuscles;
  final String prescription;
  final int targetReps;
  final int pointsPerRep;
  final String guideSummary;
  final String safetyNote;
  final bool isHoldExercise;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseItem &&
          runtimeType == other.runtimeType &&
          exerciseCode == other.exerciseCode;

  @override
  int get hashCode => exerciseCode.hashCode;
}

class FoodItemModel {
  const FoodItemModel({
    required this.id,
    required this.code,
    required this.name,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
  });

  final String id;
  final String code;
  final String name;
  final int kcalPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
}

class MealLogItem {
  const MealLogItem({
    required this.id,
    required this.foodItemId,
    required this.foodNameSnapshot,
    required this.grams,
    required this.kcal,
    required this.proteinG,
    required this.loggedDateKey,
    required this.loggedAtLabel,
  });

  final String id;
  final String foodItemId;
  final String foodNameSnapshot;
  final int grams;
  final int kcal;
  final double proteinG;
  final String loggedDateKey;
  final String loggedAtLabel;
}

class NutritionTodaySummary {
  const NutritionTodaySummary({
    required this.dateKey,
    required this.meals,
    required this.totalKcal,
    required this.totalProteinG,
    required this.isOverTarget,
    required this.overByKcal,
    this.targetKcal,
    this.targetProteinG,
    this.bmi,
  });

  final String dateKey;
  final List<MealLogItem> meals;
  final int totalKcal;
  final double totalProteinG;
  final bool isOverTarget;
  final int overByKcal;
  final int? targetKcal;
  final int? targetProteinG;
  final double? bmi;

  static const NutritionTodaySummary empty = NutritionTodaySummary(
    dateKey: '',
    meals: [],
    totalKcal: 0,
    totalProteinG: 0,
    isOverTarget: false,
    overByKcal: 0,
  );
}

class StartSessionResult {
  const StartSessionResult({
    required this.sessionId,
    required this.isUnlimited,
    required this.aiTurnsRemaining,
  });

  final String sessionId;
  final bool isUnlimited;
  final int aiTurnsRemaining;
}

class AiFeedback {
  const AiFeedback({
    required this.isFormCorrect,
    required this.coachingMessage,
    required this.kneeAngleLabel,
    required this.backAngleLabel,
    required this.accuracyPercent,
  });

  final bool isFormCorrect;
  final String coachingMessage;
  final String kneeAngleLabel;
  final String backAngleLabel;
  final int accuracyPercent;
}

class WorkoutSubmissionResult {
  const WorkoutSubmissionResult({
    required this.syncedToBackend,
    required this.statusMessage,
    required this.exerciseCode,
    required this.repCount,
    required this.accuracyScore,
    required this.postureErrors,
    required this.pointsAwarded,
    required this.rawPoints,
    required this.multiplier,
    required this.capped,
    required this.dailyEarned,
    required this.dailyCap,
    required this.remainingDailyCap,
    required this.streakDays,
    required this.walletBalance,
    required this.payloadByteSize,
  });

  final bool syncedToBackend;
  final String statusMessage;
  final String exerciseCode;
  final int repCount;
  final double accuracyScore;
  final List<String> postureErrors;
  final int pointsAwarded;
  final int rawPoints;
  final int multiplier;
  final bool capped;
  final int dailyEarned;
  final int dailyCap;
  final int remainingDailyCap;
  final int streakDays;
  final int walletBalance;
  final int payloadByteSize;
}

class VoucherItem {
  const VoucherItem({
    required this.id,
    this.code = '',
    required this.brand,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.costPoints,
    this.stock = 100,
    this.discountLabel,
  });

  final String id;
  final String code;
  final String brand;
  final VoucherCategory category;
  final String title;
  final String subtitle;
  final int costPoints;
  final int stock;
  final String? discountLabel;
}

class VoucherPreviewResult {
  const VoucherPreviewResult({
    required this.voucherId,
    required this.partnerName,
    required this.title,
    required this.costFitPoints,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.stock,
    required this.canRedeem,
    required this.missingPoints,
  });

  final String voucherId;
  final String partnerName;
  final String title;
  final int costFitPoints;
  final int balanceBefore;
  final int balanceAfter;
  final int stock;
  final bool canRedeem;
  final int missingPoints;
}

class RedeemedVoucher {
  const RedeemedVoucher({
    required this.id,
    required this.voucher,
    required this.qrCodeValue,
    required this.redeemedAtLabel,
    this.redemptionCode = '',
    this.costFitPoints = 0,
    this.status = 'ISSUED',
  });

  final String id;
  final VoucherItem voucher;
  final String qrCodeValue;
  final String redeemedAtLabel;
  final String redemptionCode;
  final int costFitPoints;
  final String status;

  String get displayCode =>
      redemptionCode.isNotEmpty ? redemptionCode : qrCodeValue;
}

class WalletTransactionItem {
  const WalletTransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.description,
    required this.createdAtLabel,
  });

  final String id;
  final String type;
  final int amount;
  final int balanceBefore;
  final int balanceAfter;
  final String description;
  final String createdAtLabel;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.streakDays,
    required this.aiAccuracy,
    required this.points,
    this.isCurrentUser = false,
  });

  final int rank;
  final String name;
  final int streakDays;
  final int aiAccuracy;
  final int points;
  final bool isCurrentUser;
}

class MealSuggestion {
  const MealSuggestion({
    required this.title,
    required this.calories,
    required this.proteinGrams,
    required this.tag,
  });

  final String title;
  final int calories;
  final int proteinGrams;
  final String tag;
}

class ApiHealthStatus {
  const ApiHealthStatus({
    required this.online,
    required this.dbStatus,
    required this.redisStatus,
  });

  final bool online;
  final String dbStatus;
  final String redisStatus;
}
