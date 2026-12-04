enum MembershipTier {
  freemium,
  b2b2cGym,
  b2cPersonal,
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

class ApiActionResult<T> {
  const ApiActionResult({
    required this.success,
    this.data,
    this.statusCode = 0,
    this.errorMessage,
  });

  final bool success;
  final T? data;
  final int statusCode;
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
    this.medicalDisclaimerAccepted = true,
    this.homeGymName,
  });

  final String email;
  final String fullName;
  final String goal;
  final String experienceLevel;
  final int sessionsPerWeek;
  final bool profileCompleted;
  final bool medicalDisclaimerAccepted;
  final String? homeGymName;

  UserProfile copyWith({
    String? email,
    String? fullName,
    String? goal,
    String? experienceLevel,
    int? sessionsPerWeek,
    bool? profileCompleted,
    bool? medicalDisclaimerAccepted,
    String? homeGymName,
  }) {
    return UserProfile(
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      goal: goal ?? this.goal,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      medicalDisclaimerAccepted:
          medicalDisclaimerAccepted ?? this.medicalDisclaimerAccepted,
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
