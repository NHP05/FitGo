import {
  ExerciseGroup,
  ExerciseMeasurement,
  ExperienceLevel,
  Gender,
  GymPartnerStatus,
  GymPartnerTier,
  MembershipCodeStatus,
  MembershipTier,
  PrismaClient,
  UserRole,
  VoucherCategory,
  VoucherRedemptionStatus,
  WalletTransactionType,
  WorkoutSessionStatus,
} from '@prisma/client';
import * as bcrypt from 'bcryptjs';

export interface SeedSummary {
  gymPartnerId: string;
  gymPartnerName: string;
  gymsCount: number;
  usersCount: number;
  codesCount: number;
  exercisesCount: number;
  foodsCount: number;
  vouchersCount: number;
  membershipCodesCount: number;
  seededUsers: string[];
}

export interface SeedOptions {
  resetDemoState?: boolean;
}

const DEMO_PASSWORD_PLAIN = 'FitGo@2026';

export async function seedFitGoDatabase(
  prisma: PrismaClient,
  options: SeedOptions = {},
): Promise<SeedSummary> {
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD_PLAIN, 10);
  const now = new Date();
  const daysAgo = (d: number) => new Date(now.getTime() - d * 86400000);
  const daysAhead = (d: number) => new Date(now.getTime() + d * 86400000);

  if (options.resetDemoState) {
    await prisma.$transaction([
      prisma.mealLog.deleteMany(),
      prisma.foodItem.deleteMany(),
      prisma.voucherRedemption.deleteMany(),
      prisma.walletTransaction.deleteMany(),
      prisma.aiLog.deleteMany(),
      prisma.workoutSession.deleteMany(),
      prisma.subscriptionOrder.deleteMany(),
      prisma.membershipCode.deleteMany(),
      prisma.wallet.deleteMany(),
      prisma.gymPartner.deleteMany(),
      prisma.user.deleteMany(),
      prisma.exercise.deleteMany(),
      prisma.voucher.deleteMany(),
    ]);
  }

  // 1. Seed core Partner & Admin & Member users
  const partnerUser = await prisma.user.upsert({
    where: { email: 'partner@fitgymq10.vn' },
    update: {
      fullName: 'Trần Minh Quân (Quản lý FitGym Q.10)',
      role: UserRole.GYM_PARTNER,
      passwordHash,
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      membershipExpiresAt: daysAhead(365),
      aiTurnsRemaining: 10,
      profileCompleted: true,
      medicalDisclaimerAccepted: true,
      privacyConsentAccepted: true,
      privacyConsentAcceptedAt: daysAgo(30),
      isActive: true,
    },
    create: {
      id: 'seed-user-partner',
      email: 'partner@fitgymq10.vn',
      passwordHash,
      fullName: 'Trần Minh Quân (Quản lý FitGym Q.10)',
      role: UserRole.GYM_PARTNER,
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      membershipExpiresAt: daysAhead(365),
      aiTurnsRemaining: 10,
      profileCompleted: true,
      medicalDisclaimerAccepted: true,
      privacyConsentAccepted: true,
      privacyConsentAcceptedAt: daysAgo(30),
      streakDays: 0,
      longestStreak: 0,
    },
  });

  const adminUser = await prisma.user.upsert({
    where: { email: 'admin@fitgo.vn' },
    update: {
      fullName: 'FitGo Operations Admin',
      role: UserRole.ADMIN,
      passwordHash,
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      membershipExpiresAt: daysAhead(365),
      aiTurnsRemaining: 10,
      profileCompleted: true,
      medicalDisclaimerAccepted: true,
      privacyConsentAccepted: true,
      privacyConsentAcceptedAt: daysAgo(30),
      isActive: true,
    },
    create: {
      id: 'seed-user-admin',
      email: 'admin@fitgo.vn',
      passwordHash,
      fullName: 'FitGo Operations Admin',
      role: UserRole.ADMIN,
      membershipTier: MembershipTier.PREMIUM_B2B2C,
      membershipExpiresAt: daysAhead(365),
      aiTurnsRemaining: 10,
      profileCompleted: true,
      medicalDisclaimerAccepted: true,
      privacyConsentAccepted: true,
      privacyConsentAcceptedAt: daysAgo(30),
    },
  });

  // 2. Seed primary Gym Partner: FitGym Q.10
  const fitGymQ10 = await prisma.gymPartner.upsert({
    where: { codePrefix: 'FITGYMQ10' },
    update: {
      name: 'FitGym Q.10',
      district: 'Quận 10, TP.HCM',
      address: '268 Lý Thường Kiệt, Phường 14, Quận 10, TP.HCM',
      partnerTier: GymPartnerTier.PRO,
      memberQuota: 500,
      status: GymPartnerStatus.ACTIVE,
      ownerUserId: partnerUser.id,
    },
    create: {
      id: 'seed-gym-fitgym-q10',
      codePrefix: 'FITGYMQ10',
      name: 'FitGym Q.10',
      district: 'Quận 10, TP.HCM',
      address: '268 Lý Thường Kiệt, Phường 14, Quận 10, TP.HCM',
      partnerTier: GymPartnerTier.PRO,
      memberQuota: 500,
      status: GymPartnerStatus.ACTIVE,
      ownerUserId: partnerUser.id,
    },
  });

  // 3. Seed primary demo member (starts FREE with 10 AI turns, 1,250 FitPoints, privacyConsent=false for first-run modal)
  const demoMember = await prisma.user.upsert({
    where: { email: 'member@fitgo.vn' },
    update: options.resetDemoState
      ? {
          fullName: 'Nguyễn Minh Khôi',
          passwordHash,
          role: UserRole.MEMBER,
          membershipTier: MembershipTier.FREE,
          membershipExpiresAt: null,
          aiTurnsRemaining: 10,
          experienceLevel: ExperienceLevel.BEGINNER,
          fitnessGoal: 'Giảm mỡ',
          sessionsPerWeek: 3,
          heightCm: null,
          weightKg: null,
          age: null,
          gender: null,
          bmi: null,
          targetKcal: null,
          targetProteinG: null,
          linkedBankName: null,
          linkedBankLast4: null,
          autoRenew: false,
          profileCompleted: false,
          medicalDisclaimerAccepted: false,
          privacyConsentAccepted: false,
          privacyConsentAcceptedAt: null,
          streakDays: 6,
          longestStreak: 12,
          lastWorkoutDate: daysAgo(1),
          homeGymId: fitGymQ10.id,
          isActive: true,
        }
      : {
          homeGymId: fitGymQ10.id,
        },
    create: {
      id: 'seed-user-member',
      email: 'member@fitgo.vn',
      passwordHash,
      fullName: 'Nguyễn Minh Khôi',
      role: UserRole.MEMBER,
      membershipTier: MembershipTier.FREE,
      membershipExpiresAt: null,
      aiTurnsRemaining: 10,
      experienceLevel: ExperienceLevel.BEGINNER,
      fitnessGoal: 'Giảm mỡ',
      sessionsPerWeek: 3,
      profileCompleted: false,
      medicalDisclaimerAccepted: false,
      privacyConsentAccepted: false,
      streakDays: 6,
      longestStreak: 12,
      lastWorkoutDate: daysAgo(1),
      homeGymId: fitGymQ10.id,
    },
  });

  // 4. Seed 3 peer members at FitGym Q.10 for realistic Leaderboard & Partner Portal
  const peerConfigs = [
    {
      email: 'anh.nguyen@fitgo.vn',
      fullName: 'Nguyễn Minh Anh',
      tier: MembershipTier.PREMIUM_B2B2C,
      level: ExperienceLevel.INTERMEDIATE,
      goal: 'Tăng cơ',
      streakDays: 14,
      longestStreak: 21,
      balance: 2140,
      heightCm: 175,
      weightKg: 70,
      age: 23,
      gender: Gender.MALE,
      bmi: 22.9,
      targetKcal: 2639,
      targetProteinG: 126,
    },
    {
      email: 'hoang.tran@fitgo.vn',
      fullName: 'Trần Gia Hoàng',
      tier: MembershipTier.PREMIUM_B2B2C,
      level: ExperienceLevel.INTERMEDIATE,
      goal: 'Tập ngực',
      streakDays: 11,
      longestStreak: 15,
      balance: 1890,
      heightCm: 172,
      weightKg: 66,
      age: 21,
      gender: Gender.MALE,
      bmi: 22.3,
      targetKcal: 2441,
      targetProteinG: 119,
    },
    {
      email: 'phat.vo@fitgo.vn',
      fullName: 'Võ Tấn Phát',
      tier: MembershipTier.PREMIUM_B2C,
      level: ExperienceLevel.BEGINNER,
      goal: 'Giữ dáng',
      streakDays: 5,
      longestStreak: 8,
      balance: 1020,
      heightCm: 168,
      weightKg: 63,
      age: 22,
      gender: Gender.MALE,
      bmi: 22.3,
      targetKcal: 2205,
      targetProteinG: 113,
    },
  ];

  const peerUsers: Array<{ id: string; email: string; balance: number }> = [];
  for (const cfg of peerConfigs) {
    const user = await prisma.user.upsert({
      where: { email: cfg.email },
      update: options.resetDemoState
        ? {
            fullName: cfg.fullName,
            passwordHash,
            role: UserRole.MEMBER,
            membershipTier: cfg.tier,
            membershipExpiresAt: daysAhead(120),
            aiTurnsRemaining: 10,
            experienceLevel: cfg.level,
            fitnessGoal: cfg.goal,
            sessionsPerWeek: 4,
            heightCm: cfg.heightCm,
            weightKg: cfg.weightKg,
            age: cfg.age,
            gender: cfg.gender,
            bmi: cfg.bmi,
            targetKcal: cfg.targetKcal,
            targetProteinG: cfg.targetProteinG,
            profileCompleted: true,
            medicalDisclaimerAccepted: true,
            privacyConsentAccepted: true,
            privacyConsentAcceptedAt: daysAgo(15),
            streakDays: cfg.streakDays,
            longestStreak: cfg.longestStreak,
            lastWorkoutDate: daysAgo(1),
            homeGymId: fitGymQ10.id,
            isActive: true,
          }
        : {
            homeGymId: fitGymQ10.id,
          },
      create: {
        email: cfg.email,
        passwordHash,
        fullName: cfg.fullName,
        role: UserRole.MEMBER,
        membershipTier: cfg.tier,
        membershipExpiresAt: daysAhead(120),
        aiTurnsRemaining: 10,
        experienceLevel: cfg.level,
        fitnessGoal: cfg.goal,
        sessionsPerWeek: 4,
        heightCm: cfg.heightCm,
        weightKg: cfg.weightKg,
        age: cfg.age,
        gender: cfg.gender,
        bmi: cfg.bmi,
        targetKcal: cfg.targetKcal,
        targetProteinG: cfg.targetProteinG,
        profileCompleted: true,
        medicalDisclaimerAccepted: true,
        privacyConsentAccepted: true,
        privacyConsentAcceptedAt: daysAgo(15),
        streakDays: cfg.streakDays,
        longestStreak: cfg.longestStreak,
        lastWorkoutDate: daysAgo(1),
        homeGymId: fitGymQ10.id,
      },
    });
    peerUsers.push({ id: user.id, email: user.email, balance: cfg.balance });
  }

  // Ensure wallets exist for all seeded users
  const walletTargets = [
    { userId: demoMember.id, balance: 1250, earned: 1650, spent: 400 },
    { userId: partnerUser.id, balance: 0, earned: 0, spent: 0 },
    { userId: adminUser.id, balance: 0, earned: 0, spent: 0 },
    ...peerUsers.map((p) => ({
      userId: p.id,
      balance: p.balance,
      earned: p.balance + 400,
      spent: 400,
    })),
  ];

  const walletByUserId = new Map<string, string>();
  for (const wt of walletTargets) {
    const wallet = await prisma.wallet.upsert({
      where: { userId: wt.userId },
      update: options.resetDemoState
        ? {
            balanceFitPoints: wt.balance,
            lifetimeEarned: wt.earned,
            lifetimeSpent: wt.spent,
          }
        : {},
      create: {
        userId: wt.userId,
        balanceFitPoints: wt.balance,
        lifetimeEarned: wt.earned,
        lifetimeSpent: wt.spent,
      },
    });
    walletByUserId.set(wt.userId, wallet.id);
  }

  // 5. Seed 12 Exercises across 4 muscle groups (exact match with FitGo.html)
  const exercisesSeed = [
    // LEG — Tập chân
    {
      code: 'SQUAT',
      name: 'Bodyweight Squat',
      groupCode: ExerciseGroup.LEG,
      groupName: 'Tập chân',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: 'assets/videos/squat.mp4',
      isTodayFeatured: true,
      targetMuscles: 'Đùi trước · Cơ mông · Core',
      prescription: '3×12',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary:
        'Đặt chân rộng bằng vai, đẩy hông ra sau, hạ gối đến khi đùi song song sàn và giữ ngực mở thẳng.',
      safetyNote: 'Không để gối đổ vào trong; giữ gót chân bám chắc mặt sàn.',
      sortOrder: 1,
    },
    {
      code: 'LUNGE',
      name: 'Lunges',
      groupCode: ExerciseGroup.LEG,
      groupName: 'Tập chân',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Đùi trước · Cơ mông · Thăng bằng',
      prescription: '3×10',
      targetReps: 10,
      pointsPerRep: 10,
      guideSummary:
        'Bước chân tới trước đủ dài, hạ trọng tâm thẳng đứng sao cho 2 gối tiến gần góc 90°, thân trên thẳng.',
      safetyNote: 'Tránh đẩy gối trước vượt quá mũi chân quá xa hoặc đổ thân về trước.',
      sortOrder: 2,
    },
    {
      code: 'GLUTE_BRIDGE',
      name: 'Glute Bridge',
      groupCode: ExerciseGroup.LEG,
      groupName: 'Tập chân',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Cơ mông · Đùi sau · Thắt lưng',
      prescription: '3×15',
      targetReps: 15,
      pointsPerRep: 8,
      guideSummary:
        'Nằm ngửa co gối, đạp gót chân nâng hông lên thẳng hàng với vai và gối, siết chặt cơ mông ở đỉnh.',
      safetyNote: 'Không ưỡn quá mức thắt lưng; kiểm soát nhịp hạ hông chậm rãi.',
      sortOrder: 3,
    },
    // CHEST — Tập ngực
    {
      code: 'PUSHUP',
      name: 'Push-up',
      groupCode: ExerciseGroup.CHEST,
      groupName: 'Tập ngực',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: true,
      targetMuscles: 'Ngực giữa · Tay sau · Vai trước',
      prescription: '3×10',
      targetReps: 10,
      pointsPerRep: 12,
      guideSummary:
        'Siết core giữ vai–hông–gót thẳng hàng, khép khuỷu tay 45° khi hạ ngực gần sàn rồi đẩy lên dứt khoát.',
      safetyNote: 'Tránh võng thắt lưng hoặc nhô hông quá cao khi đẩy người.',
      sortOrder: 4,
    },
    {
      code: 'INCLINE_PUSHUP',
      name: 'Incline Push-up',
      groupCode: ExerciseGroup.CHEST,
      groupName: 'Tập ngực',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Ngực dưới · Tay sau · Ổn định vai',
      prescription: '3×12',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary:
        'Đặt hai tay lên bục chắc chắn cao hơn mặt sàn, giữ thân người thẳng và hạ ngực về gần mép bục.',
      safetyNote: 'Đảm bảo bục tựa cố định, không trơn trượt trước khi bắt đầu.',
      sortOrder: 5,
    },
    {
      code: 'WIDE_PUSHUP',
      name: 'Wide Push-up',
      groupCode: ExerciseGroup.CHEST,
      groupName: 'Tập ngực',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Ngực ngoài · Vai trước · Core',
      prescription: '3×10',
      targetReps: 10,
      pointsPerRep: 12,
      guideSummary:
        'Đặt tay rộng hơn vai khoảng 1.5 lần, kiểm soát nhịp hạ ngực sâu để kéo giãn cơ ngực rồi đẩy lên.',
      safetyNote: 'Không khóa cứng khuỷu tay khi lên đỉnh; giữ cổ trung lập.',
      sortOrder: 6,
    },
    // SHOULDER — Tập vai
    {
      code: 'PIKE_PUSHUP',
      name: 'Pike Push-up',
      groupCode: ExerciseGroup.SHOULDER,
      groupName: 'Tập vai',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Vai trước · Vai giữa · Tay sau',
      prescription: '3×10',
      targetReps: 10,
      pointsPerRep: 12,
      guideSummary:
        'Đẩy hông cao tạo dáng chữ V ngược, gập khuỷu hạ đỉnh đầu hướng về phía trước hai bàn tay rồi đẩy lên.',
      safetyNote: 'Hạ chậm có kiểm soát, tránh va đầu xuống sàn.',
      sortOrder: 7,
    },
    {
      code: 'SHOULDER_TAP',
      name: 'Shoulder Tap',
      groupCode: ExerciseGroup.SHOULDER,
      groupName: 'Tập vai',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Ổn định vai · Core · Chống xoay hông',
      prescription: '3×16',
      targetReps: 16,
      pointsPerRep: 8,
      guideSummary:
        'Vào tư thế plank cao, luân phiên đưa tay phải chạm vai trái và ngược lại trong khi giữ hông ổn định.',
      safetyNote: 'Mở rộng chân nhẹ để chống lắc hông sang hai bên.',
      sortOrder: 8,
    },
    {
      code: 'ARM_CIRCLES',
      name: 'Arm Circles',
      groupCode: ExerciseGroup.SHOULDER,
      groupName: 'Tập vai',
      measurementType: ExerciseMeasurement.SECONDS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Vai giữa · Sức bền khớp vai',
      prescription: '3×30s',
      targetReps: 30,
      pointsPerRep: 3,
      guideSummary:
        'Đứng thẳng, dang hai tay ngang vai và xoay vòng tròn nhỏ liên tục, giữ bả vai hạ thấp thư giãn.',
      safetyNote: 'Không nhún vai lên gần tai; giữ nhịp thở đều suốt 30 giây.',
      sortOrder: 9,
    },
    // CORE — Tập bụng
    {
      code: 'PLANK',
      name: 'Forearm Plank',
      groupCode: ExerciseGroup.CORE,
      groupName: 'Tập bụng',
      measurementType: ExerciseMeasurement.SECONDS,
      videoUrl: null,
      isTodayFeatured: true,
      targetMuscles: 'Cơ bụng sâu · Cơ lưng dưới · Ổn định lõi',
      prescription: '3×45s',
      targetReps: 45,
      pointsPerRep: 3,
      guideSummary:
        'Chống cẳng tay vuông góc vai, siết cơ bụng và mông giữ vai–hông–gót trên một đường thẳng.',
      safetyNote: 'Dừng ngay khi cảm thấy đau nhói vùng thắt lưng dưới.',
      sortOrder: 10,
    },
    {
      code: 'CRUNCH',
      name: 'Crunch',
      groupCode: ExerciseGroup.CORE,
      groupName: 'Tập bụng',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Cơ bụng trên · Core',
      prescription: '3×15',
      targetReps: 15,
      pointsPerRep: 8,
      guideSummary:
        'Nằm ngửa co gối, đặt nhẹ tay sau đầu, thở ra cuộn vai rời sàn bằng lực cơ bụng rồi hạ chậm.',
      safetyNote: 'Không dùng tay kéo gập cổ; giữ khoảng cách cằm và ngực tự nhiên.',
      sortOrder: 11,
    },
    {
      code: 'LEG_RAISE',
      name: 'Leg Raise',
      groupCode: ExerciseGroup.CORE,
      groupName: 'Tập bụng',
      measurementType: ExerciseMeasurement.REPS,
      videoUrl: null,
      isTodayFeatured: false,
      targetMuscles: 'Cơ bụng dưới · Gập hông',
      prescription: '3×12',
      targetReps: 12,
      pointsPerRep: 10,
      guideSummary:
        'Nằm ngửa duỗi thẳng hai chân, siết bụng ép thắt lưng xuống sàn, nâng hai chân lên 90° rồi hạ chậm.',
      safetyNote: 'Nếu thắt lưng bị hở khỏi sàn, hơi co nhẹ gối hoặc đặt tay dưới mông.',
      sortOrder: 12,
    },
  ];

  const exerciseByCode = new Map<string, string>();
  for (const ex of exercisesSeed) {
    const saved = await prisma.exercise.upsert({
      where: { code: ex.code },
      update: {
        name: ex.name,
        groupCode: ex.groupCode,
        groupName: ex.groupName,
        measurementType: ex.measurementType,
        videoUrl: ex.videoUrl,
        isTodayFeatured: ex.isTodayFeatured,
        targetMuscles: ex.targetMuscles,
        prescription: ex.prescription,
        targetReps: ex.targetReps,
        pointsPerRep: ex.pointsPerRep,
        guideSummary: ex.guideSummary,
        safetyNote: ex.safetyNote,
        sortOrder: ex.sortOrder,
        isActive: true,
      },
      create: ex,
    });
    exerciseByCode.set(saved.code, saved.id);
  }

  // 6. Seed Vietnamese Food Items (8 exact items from FitGo.html + 4 common fitness foods)
  const foodsSeed = [
    {
      code: 'food-com-trang',
      name: 'Cơm trắng',
      kcalPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28.0,
      fatPer100g: 0.3,
    },
    {
      code: 'food-uc-ga',
      name: 'Ức gà',
      kcalPer100g: 165,
      proteinPer100g: 31.0,
      carbsPer100g: 0.0,
      fatPer100g: 3.6,
    },
    {
      code: 'food-trung-ga',
      name: 'Trứng gà',
      kcalPer100g: 155,
      proteinPer100g: 13.0,
      carbsPer100g: 1.1,
      fatPer100g: 11.0,
    },
    {
      code: 'food-pho-bo',
      name: 'Phở bò',
      kcalPer100g: 90,
      proteinPer100g: 5.5,
      carbsPer100g: 12.0,
      fatPer100g: 2.2,
    },
    {
      code: 'food-chuoi',
      name: 'Chuối',
      kcalPer100g: 89,
      proteinPer100g: 1.1,
      carbsPer100g: 22.8,
      fatPer100g: 0.3,
    },
    {
      code: 'food-bong-cai',
      name: 'Bông cải',
      kcalPer100g: 34,
      proteinPer100g: 2.8,
      carbsPer100g: 6.6,
      fatPer100g: 0.4,
    },
    {
      code: 'food-sua-tuoi',
      name: 'Sữa tươi',
      kcalPer100g: 61,
      proteinPer100g: 3.2,
      carbsPer100g: 4.8,
      fatPer100g: 3.3,
    },
    {
      code: 'food-banh-mi',
      name: 'Bánh mì',
      kcalPer100g: 265,
      proteinPer100g: 9.0,
      carbsPer100g: 49.0,
      fatPer100g: 3.2,
    },
    {
      code: 'food-khoai-lang',
      name: 'Khoai lang luộc',
      kcalPer100g: 86,
      proteinPer100g: 1.6,
      carbsPer100g: 20.1,
      fatPer100g: 0.1,
    },
    {
      code: 'food-thit-bo-nac',
      name: 'Thịt bò nạc',
      kcalPer100g: 250,
      proteinPer100g: 26.0,
      carbsPer100g: 0.0,
      fatPer100g: 15.0,
    },
    {
      code: 'food-ca-hoi',
      name: 'Cá hồi áp chảo',
      kcalPer100g: 208,
      proteinPer100g: 20.4,
      carbsPer100g: 0.0,
      fatPer100g: 13.4,
    },
    {
      code: 'food-yen-mach',
      name: 'Yến mạch',
      kcalPer100g: 389,
      proteinPer100g: 16.9,
      carbsPer100g: 66.3,
      fatPer100g: 6.9,
    },
  ];

  for (const food of foodsSeed) {
    await prisma.foodItem.upsert({
      where: { code: food.code },
      update: {
        name: food.name,
        kcalPer100g: food.kcalPer100g,
        proteinPer100g: food.proteinPer100g,
        carbsPer100g: food.carbsPer100g,
        fatPer100g: food.fatPer100g,
        isActive: true,
      },
      create: food,
    });
  }

  // 7. Seed 8 E-Vouchers across all 3 mandatory brand groups
  const vouchersSeed = [
    {
      code: 'v-phuclong',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Phúc Long',
      title: 'Trà Sữa / Trà Đào Size L (Giảm 40.000đ)',
      description: 'Áp dụng tại toàn bộ hệ thống Phúc Long Coffee & Tea toàn quốc',
      costFitPoints: 400,
      stock: 150,
      discountLabel: '-40.000đ',
    },
    {
      code: 'v-jollibee',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Jollibee',
      title: 'Combo Gà Giòn Vui Vẻ / Mì Ý (Giảm 35.000đ)',
      description: 'Ưu đãi đặc quyền dành cho hội viên tập luyện đều đặn trên FitGo',
      costFitPoints: 350,
      stock: 120,
      discountLabel: '-35.000đ',
    },
    {
      code: 'v-lotteria',
      category: VoucherCategory.F_AND_B,
      partnerName: 'Lotteria',
      title: 'E-Voucher Giảm 30.000đ Hóa Đơn Từ 80.000đ',
      description: 'Áp dụng tại cửa hàng Lotteria trên toàn quốc (dùng kèm mã QR)',
      costFitPoints: 300,
      stock: 120,
      discountLabel: '-30.000đ',
    },
    {
      code: 'v-freshbowl',
      category: VoucherCategory.F_AND_B,
      partnerName: 'FreshBowl Healthy',
      title: 'Giảm 50% Bát Salad Ức Gà Quinoa',
      description: 'Thực đơn Eat Clean chuẩn Macro cho bữa trưa sau buổi tập',
      costFitPoints: 250,
      stock: 200,
      discountLabel: '-50%',
    },
    {
      code: 'v-wheystore',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'WheyStore VN',
      title: 'Giảm 100.000đ Whey Protein / Creatine',
      description: 'Áp dụng cho hóa đơn thực phẩm bổ sung từ 500.000đ tại WheyStore',
      costFitPoints: 800,
      stock: 80,
      discountLabel: '-100.000đ',
    },
    {
      code: 'v-coopmart',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'Co.opmart',
      title: 'Phiếu Mua Hàng Siêu Thị 50.000đ',
      description: 'Mua sắm thực phẩm tươi sống (ức gà, trứng, rau xanh) tại Co.opmart',
      costFitPoints: 500,
      stock: 100,
      discountLabel: '50.000đ',
    },
    {
      code: 'v-winmart',
      category: VoucherCategory.NUTRITION_MART,
      partnerName: 'WinMart',
      title: 'Phiếu Mua Hàng Tiện Lợi 30.000đ',
      description: 'Sử dụng trực tiếp tại quầy thu ngân WinMart / WinMart+',
      costFitPoints: 300,
      stock: 150,
      discountLabel: '30.000đ',
    },
    {
      code: 'v-coolmate',
      category: VoucherCategory.APPAREL,
      partnerName: 'Coolmate Active',
      title: 'Giảm 100.000đ Áo / Quần Tập Gym Promax',
      description: 'Chất liệu thể thao thấm hút nhanh cho các buổi tập cường độ cao',
      costFitPoints: 600,
      stock: 90,
      discountLabel: '-100.000đ',
    },
  ];

  const voucherByCode = new Map<string, { id: string; cost: number }>();
  for (const v of vouchersSeed) {
    const saved = await prisma.voucher.upsert({
      where: { code: v.code },
      update: options.resetDemoState
        ? {
            category: v.category,
            partnerName: v.partnerName,
            title: v.title,
            description: v.description,
            costFitPoints: v.costFitPoints,
            stock: v.stock,
            discountLabel: v.discountLabel,
            isActive: true,
          }
        : {
            title: v.title,
            description: v.description,
            discountLabel: v.discountLabel,
            isActive: true,
          },
      create: v,
    });
    voucherByCode.set(saved.code, { id: saved.id, cost: saved.costFitPoints });
  }

  // 8. Seed B2B2C Membership Codes (FITGOGYM26 starts AVAILABLE for clean activation flow)
  const codesSeed = [
    {
      code: 'FITGOGYM26',
      planName: 'Gói Hội Viên 12 Tháng (FitGo Premium B2B2C)',
      durationDays: 365,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Mã kích hoạt ưu tiên cho hội viên mới tại quầy lễ tân FitGym Q.10',
      activatedByUserId: null as string | null,
      activatedAt: null as Date | null,
      expiresAt: daysAhead(365),
    },
    {
      code: 'FITGO-Q10-001',
      planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
      durationDays: 90,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Cấp sẵn cho quầy lễ tân FitGym Q.10',
      activatedByUserId: null,
      activatedAt: null,
      expiresAt: daysAhead(180),
    },
    {
      code: 'FITGO-Q10-002',
      planName: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)',
      durationDays: 90,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.AVAILABLE,
      note: 'Đợt đăng ký học kỳ mới ĐH Bách Khoa',
      activatedByUserId: null,
      activatedAt: null,
      expiresAt: daysAhead(180),
    },
    {
      code: 'FITGO-Q10-891',
      planName: 'Gói Hội Viên 12 Tháng (VIP AI Coach B2B2C)',
      durationDays: 365,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.ACTIVATED,
      note: 'Hội viên Nguyễn Minh Anh đã kích hoạt',
      activatedByUserId: peerUsers[0]?.id ?? null,
      activatedAt: daysAgo(12),
      expiresAt: daysAhead(350),
    },
    {
      code: 'FITGO-Q10-892',
      planName: 'Gói Hội Viên 6 Tháng (FitGo Premium B2B2C)',
      durationDays: 180,
      bonusFitPoints: 100,
      status: MembershipCodeStatus.ACTIVATED,
      note: 'Hội viên Trần Gia Hoàng đã kích hoạt',
      activatedByUserId: peerUsers[1]?.id ?? null,
      activatedAt: daysAgo(8),
      expiresAt: daysAhead(170),
    },
  ];

  for (const c of codesSeed) {
    await prisma.membershipCode.upsert({
      where: { code: c.code },
      update: options.resetDemoState
        ? {
            gymPartnerId: fitGymQ10.id,
            planName: c.planName,
            durationDays: c.durationDays,
            bonusFitPoints: c.bonusFitPoints,
            status: c.status,
            note: c.note,
            activatedByUserId: c.activatedByUserId,
            activatedAt: c.activatedAt,
            expiresAt: c.expiresAt,
          }
        : {},
      create: {
        code: c.code,
        gymPartnerId: fitGymQ10.id,
        planName: c.planName,
        durationDays: c.durationDays,
        bonusFitPoints: c.bonusFitPoints,
        status: c.status,
        note: c.note,
        activatedByUserId: c.activatedByUserId,
        activatedAt: c.activatedAt,
        expiresAt: c.expiresAt,
      },
    });
  }

  // 9. Seed baseline historical workouts, wallet ledger & partner voucher redemptions if empty
  const existingSessions = await prisma.workoutSession.count();
  if (existingSessions === 0) {
    const squatId = exerciseByCode.get('SQUAT')!;
    const pushupId = exerciseByCode.get('PUSHUP')!;
    const plankId = exerciseByCode.get('PLANK')!;

    await prisma.workoutSession.create({
      data: {
        userId: demoMember.id,
        gymPartnerId: fitGymQ10.id,
        title: 'Buổi tập Toàn thân (Lịch mẫu tân thủ)',
        durationSec: 420,
        totalReps: 24,
        fitPointsEarned: 240,
        isSamplePlan: true,
        status: WorkoutSessionStatus.COMPLETED,
        startedAt: daysAgo(1),
        completedAt: daysAgo(1),
        aiLogs: {
          create: [
            {
              userId: demoMember.id,
              exerciseId: squatId,
              exerciseCode: 'SQUAT',
              repCount: 12,
              accuracyScore: 95.5,
              postureErrors: ['HIP_TOO_HIGH_REP_4'],
              avgInferenceMs: 26,
              clientPlatform: 'flutter-web',
            },
            {
              userId: demoMember.id,
              exerciseId: pushupId,
              exerciseCode: 'PUSHUP',
              repCount: 12,
              accuracyScore: 94.0,
              postureErrors: [],
              avgInferenceMs: 28,
              clientPlatform: 'flutter-web',
            },
          ],
        },
      },
    });

    const peerSamples = [
      { userId: peerUsers[0].id, accuracy: 98.2, reps: 36, points: 360 },
      { userId: peerUsers[1].id, accuracy: 96.4, reps: 30, points: 300 },
      { userId: peerUsers[2].id, accuracy: 92.8, reps: 20, points: 200 },
    ];
    for (const ps of peerSamples) {
      await prisma.workoutSession.create({
        data: {
          userId: ps.userId,
          gymPartnerId: fitGymQ10.id,
          title: 'Buổi tập AI Pose Chuẩn Form',
          durationSec: 540,
          totalReps: ps.reps,
          fitPointsEarned: ps.points,
          isSamplePlan: false,
          status: WorkoutSessionStatus.COMPLETED,
          startedAt: daysAgo(1),
          completedAt: daysAgo(1),
          aiLogs: {
            create: [
              {
                userId: ps.userId,
                exerciseId: squatId,
                exerciseCode: 'SQUAT',
                repCount: Math.floor(ps.reps / 2),
                accuracyScore: ps.accuracy,
                postureErrors: [],
                avgInferenceMs: 24,
                clientPlatform: 'flutter-android',
              },
              {
                userId: ps.userId,
                exerciseId: plankId,
                exerciseCode: 'PLANK',
                repCount: 45,
                accuracyScore: ps.accuracy,
                postureErrors: [],
                avgInferenceMs: 22,
                clientPlatform: 'flutter-android',
              },
            ],
          },
        },
      });
    }
  }

  const existingTransactions = await prisma.walletTransaction.count();
  if (existingTransactions === 0) {
    const demoWalletId = walletByUserId.get(demoMember.id)!;
    await prisma.walletTransaction.createMany({
      data: [
        {
          walletId: demoWalletId,
          type: WalletTransactionType.STREAK_BONUS,
          amount: 1010,
          balanceBefore: 0,
          balanceAfter: 1010,
          description: 'Thưởng tích lũy chuỗi kỷ luật tuần trước',
          createdAt: daysAgo(3),
        },
        {
          walletId: demoWalletId,
          type: WalletTransactionType.WORKOUT_REWARD,
          amount: 240,
          balanceBefore: 1010,
          balanceAfter: 1250,
          description: 'Hoàn thành buổi tập AI Pose Squat & Push-up',
          createdAt: daysAgo(1),
        },
      ],
    });
  }

  const existingRedemptions = await prisma.voucherRedemption.count();
  if (existingRedemptions === 0) {
    const phucLong = voucherByCode.get('v-phuclong')!;
    const wheyStore = voucherByCode.get('v-wheystore')!;
    const coolmate = voucherByCode.get('v-coolmate')!;

    await prisma.voucherRedemption.createMany({
      data: [
        {
          redemptionCode: 'FG-PL8821',
          userId: peerUsers[0].id,
          voucherId: phucLong.id,
          gymPartnerId: fitGymQ10.id,
          costFitPoints: phucLong.cost,
          balanceBefore: 2540,
          balanceAfter: 2140,
          qrPayload: 'FITGO|VOUCHER|FG-PL8821|v-phuclong',
          status: VoucherRedemptionStatus.USED,
          redeemedAt: daysAgo(2),
          usedAt: daysAgo(2),
          expiresAt: daysAhead(30),
        },
        {
          redemptionCode: 'FG-WS9910',
          userId: peerUsers[1].id,
          voucherId: wheyStore.id,
          gymPartnerId: fitGymQ10.id,
          costFitPoints: wheyStore.cost,
          balanceBefore: 2690,
          balanceAfter: 1890,
          qrPayload: 'FITGO|VOUCHER|FG-WS9910|v-wheystore',
          status: VoucherRedemptionStatus.ISSUED,
          redeemedAt: daysAgo(1),
          expiresAt: daysAhead(30),
        },
        {
          redemptionCode: 'FG-CM7741',
          userId: peerUsers[2].id,
          voucherId: coolmate.id,
          gymPartnerId: fitGymQ10.id,
          costFitPoints: coolmate.cost,
          balanceBefore: 1620,
          balanceAfter: 1020,
          qrPayload: 'FITGO|VOUCHER|FG-CM7741|v-coolmate',
          status: VoucherRedemptionStatus.ISSUED,
          redeemedAt: daysAgo(1),
          expiresAt: daysAhead(30),
        },
      ],
    });
  }

  const seededUsers = [
    demoMember.email,
    partnerUser.email,
    adminUser.email,
    ...peerUsers.map((p) => p.email),
  ];

  return {
    gymPartnerId: fitGymQ10.id,
    gymPartnerName: fitGymQ10.name,
    gymsCount: 1,
    usersCount: seededUsers.length,
    codesCount: codesSeed.length,
    exercisesCount: exercisesSeed.length,
    foodsCount: foodsSeed.length,
    vouchersCount: vouchersSeed.length,
    membershipCodesCount: codesSeed.length,
    seededUsers,
  };
}
