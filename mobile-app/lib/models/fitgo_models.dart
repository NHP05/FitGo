enum MembershipTier {
  freemium,
  b2b2cGym,
  b2cPersonal,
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
}

class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.goal,
    required this.experienceLevel,
    required this.sessionsPerWeek,
    required this.profileCompleted,
  });

  final String fullName;
  final String goal;
  final String experienceLevel;
  final int sessionsPerWeek;
  final bool profileCompleted;

  UserProfile copyWith({
    String? fullName,
    String? goal,
    String? experienceLevel,
    int? sessionsPerWeek,
    bool? profileCompleted,
  }) {
    return UserProfile(
      fullName: fullName ?? this.fullName,
      goal: goal ?? this.goal,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      profileCompleted: profileCompleted ?? this.profileCompleted,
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
  });

  final MembershipTier tier;
  final String title;
  final String badgeText;
  final String description;
  final List<String> unlockedBenefits;
  final String? partnerGymName;
  final String? activatedCode;

  bool get isPremium => tier != MembershipTier.freemium;
}

class B2cPlanOption {
  const B2cPlanOption({
    required this.id,
    required this.name,
    required this.priceText,
    required this.periodText,
    required this.highlightNote,
  });

  final String id;
  final String name;
  final String priceText;
  final String periodText;
  final String highlightNote;
}

class ExerciseItem {
  const ExerciseItem({
    required this.id,
    required this.orderLabel,
    required this.name,
    required this.targetMuscles,
    required this.prescription,
    required this.targetReps,
    required this.guideSummary,
  });

  final String id;
  final String orderLabel;
  final String name;
  final String targetMuscles;
  final String prescription;
  final int targetReps;
  final String guideSummary;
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

class VoucherItem {
  const VoucherItem({
    required this.id,
    required this.brand,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.costPoints,
  });

  final String id;
  final String brand;
  final VoucherCategory category;
  final String title;
  final String subtitle;
  final int costPoints;
}

class RedeemedVoucher {
  const RedeemedVoucher({
    required this.id,
    required this.voucher,
    required this.qrCodeValue,
    required this.redeemedAtLabel,
  });

  final String id;
  final VoucherItem voucher;
  final String qrCodeValue;
  final String redeemedAtLabel;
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
